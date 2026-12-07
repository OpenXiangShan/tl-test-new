#!/usr/bin/env python3
"""Run coverage jobs locally in an initialized EDA environment and merge passing databases."""
import argparse
import configparser
from concurrent.futures import FIRST_COMPLETED, ThreadPoolExecutor, wait
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import sys
import time
import uuid
import xml.etree.ElementTree as ET

PROJECT_ROOT = Path(__file__).resolve().parents[2]
IDENTIFIER = re.compile(r'[A-Za-z0-9][A-Za-z0-9_.-]*\Z')
FAILURE = re.compile(r'Fatal:|Assertion failed|assertion failure|Data mismatch|tl-test-new-FATAL|\bFAILED\b', re.I)
EXCLUSION_WARNING = re.compile(r'Warning-\[(?:UCAPI-EL-|URG-EL|URG-BL)|excl_strict|already covered', re.I)
METRICS = ('Line', 'Cond', 'Toggle')
CHISN_MODES = {
    "nderr_makeunique_once": "TLTEST_CHISN_NDERR_MAKEUNIQUE_ONCE",
    "retry": "TLTEST_CHISN_RETRY",
    "credit_first": "TLTEST_CHISN_CREDIT_FIRST",
    'split_read': 'TLTEST_CHISN_SPLIT_READ',
    'clean_read_uc': 'TLTEST_CHISN_CLEAN_READ_UC',
    'evict_comp_only': 'TLTEST_CHISN_EVICT_COMP_ONLY',
    'id_toggle': 'TLTEST_CHISN_ID_TOGGLE',
}
TERMINATE_GRACE_SECONDS = 10


def sha256(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def resolve_exclusions(spec, root=None):
    """Resolve TLTEST_VCS_EXCLUSIONS (.el files or .list manifests) to unique absolute paths."""
    spec = (spec or '').strip()
    if not spec:
        return []
    root = Path(root or PROJECT_ROOT).resolve()
    resolved, seen = [], set()

    def add_el(path_str, source=None):
        target = Path(path_str)
        if not target.is_absolute():
            target = root / target
        target = target.resolve()
        if not target.is_file():
            origin = ' listed in {}'.format(source) if source else ''
            raise ValueError('exclusion file{} not found: {}'.format(origin, target))
        if target not in seen:
            seen.add(target)
            resolved.append(target)

    for token in spec.split():
        target = Path(token)
        if not target.is_absolute():
            target = root / target
        target = target.resolve()
        if not target.is_file():
            raise ValueError('exclusion file not found: ' + str(target))
        if target.suffix == '.el':
            add_el(target)
        else:
            for raw_line in target.read_text().splitlines():
                line = raw_line.strip()
                if not line or line.startswith('#'):
                    continue
                add_el(line, source=target)
    if not resolved:
        raise ValueError('TLTEST_VCS_EXCLUSIONS resolved to no .el files: ' + spec)
    return resolved


def extract_exclusion_warnings(log_text):
    return [line.strip() for line in log_text.splitlines() if EXCLUSION_WARNING.search(line)]


def read_ini(path):
    # Repeated sections merge differently in inicpp.hpp and ConfigParser.
    # Reject duplicates instead of validating a value the simulator may ignore.
    parser = configparser.ConfigParser(interpolation=None, strict=True)
    parser.optionxform = str  # Match the case-sensitive C++ INI keys.
    with Path(path).open() as stream:
        parser.read_file(stream)
    return parser


def backpressure(parser, channel):
    values = {key: int(parser.get('tltest.config', 'cagent.' + channel + '_ready.' + key, fallback='0'), 0)
              for key in ('period', 'low', 'start')}
    if min(values.values()) < 0 or (values['low'] and values['low'] >= values['period']):
        raise ValueError(channel.upper() + '.ready settings require nonnegative values and low < period when enabled')
    return dict(enabled=bool(values['low']), period_ticks=values['period'],
                low_ticks=values['low'], start_ticks=values['start'])


def load_suite(path, root=None):
    """Validate every job before executing or creating any output directory."""
    root = Path(root or PROJECT_ROOT).resolve()
    path = Path(path).resolve()
    data = json.loads(path.read_text())
    if not isinstance(data, dict) or set(data) - {'version', 'name', 'description', 'defaults', 'jobs'}:
        raise ValueError('suite must be an object with version, name, defaults and jobs')
    if type(data.get('version')) is not int or data['version'] != 1:
        raise ValueError('suite version must be 1')
    if not isinstance(data.get('name'), str) or not IDENTIFIER.fullmatch(data['name']):
        raise ValueError('suite name must be a safe identifier')
    defaults = data.get('defaults', {})
    if not isinstance(defaults, dict) or set(defaults) - {'timeout_seconds', 'run_args'}:
        raise ValueError('defaults supports only timeout_seconds and run_args')
    if not isinstance(data.get('jobs'), list) or not data['jobs']:
        raise ValueError('suite jobs must be a nonempty list')
    names, jobs = set(), []
    for entry in data['jobs']:
        if not isinstance(entry, dict) or set(entry) - {'name', 'mode', 'trace', 'ini', 'chisnp', 'l2sn_only', 'chisn', 'chisn_expect', 'chisn_latency_cycles', 'timeout_seconds', 'run_args'}:
            raise ValueError('each job supports name, mode, trace, ini, chisnp, l2sn_only, chisn, chisn_expect, chisn_latency_cycles, timeout_seconds and run_args')
        name = entry.get('name')
        if not isinstance(name, str) or not IDENTIFIER.fullmatch(name) or name in names:
            raise ValueError('job names must be unique safe identifiers: ' + str(name))
        names.add(name)
        mode = entry.get('mode', 'trace')
        if mode not in ('trace', 'fuzz'):
            raise ValueError(name + ': mode must be trace or fuzz')
        if mode == 'fuzz' and 'trace' in entry:
            raise ValueError(name + ': fuzz jobs must not specify trace')
        job = dict(name=name, mode=mode)
        for key in (('trace', 'ini') if mode == 'trace' else ('ini',)):
            if not isinstance(entry.get(key), str) or not entry[key]:
                raise ValueError(name + ': missing ' + key)
            target = (root / entry[key]).resolve()
            if not target.is_file():
                raise ValueError(name + ': file not found: ' + str(target))
            job[key] = str(target)
            job[key + '_sha256'] = sha256(target)
        if 'chisnp' in entry:
            if not isinstance(entry['chisnp'], str) or not entry['chisnp']:
                raise ValueError(name + ': chisnp must be a nonempty path string')
            target = (root / entry['chisnp']).resolve()
            if not target.is_file():
                raise ValueError(name + ': file not found: ' + str(target))
            job['chisnp'] = str(target)
            job['chisnp_sha256'] = sha256(target)
        if 'l2sn_only' in entry:
            if type(entry['l2sn_only']) is not bool:
                raise ValueError(name + ': l2sn_only must be a boolean')
            job['l2sn_only'] = entry['l2sn_only']
        elif 'chisnp' in entry:
            job['l2sn_only'] = True
        if 'chisn' in entry:
            modes = entry['chisn']
            if (not isinstance(modes, dict) or set(modes) - set(CHISN_MODES) or
                    any(type(value) is not bool for value in modes.values())):
                raise ValueError(name + ': chisn requires supported boolean response modes')
            job['chisn'] = modes
            job['l2sn_only'] = True
        if 'chisn_latency_cycles' in entry:
            latency = entry['chisn_latency_cycles']
            if type(latency) is not int or not 0 < latency <= 0x7fffffffffffffff:
                raise ValueError(name + ': chisn_latency_cycles must be a positive signed 64-bit integer')
            job['chisn_latency_cycles'] = latency
            job['l2sn_only'] = True
        if 'chisn_expect' in entry:
            expectations = entry['chisn_expect']
            allowed = {'split_reads', 'unique_clean_reads', 'evict_comp_only', 'retry_acks', 'credit_grants', 'retry_reissues', 'dct_forwards'}
            if (not isinstance(expectations, dict) or not expectations or
                    set(expectations) - allowed or any(
                        not isinstance(rule, dict) or set(rule) != {'at_least'} or
                        type(rule['at_least']) is not int or rule['at_least'] <= 0
                        for rule in expectations.values())):
                raise ValueError(name + ': chisn_expect requires protocol counters with {"at_least": positive integer}')
            job['chisn_expect'] = expectations
            job['l2sn_only'] = True
        job['timeout_seconds'] = entry.get('timeout_seconds', defaults.get('timeout_seconds', 300))
        if type(job['timeout_seconds']) is not int or job['timeout_seconds'] <= 0:
            raise ValueError(name + ': timeout_seconds must be a positive integer')
        job['run_args'] = entry.get('run_args', defaults.get('run_args', ['+vcd_start=0', '+vcd_stop=0']))
        if not isinstance(job['run_args'], list) or any(
                not isinstance(arg, str) or not arg.startswith('+') or any(c.isspace() for c in arg)
                for arg in job['run_args']):
            raise ValueError(name + ': run_args must be a list of individual plusargs without whitespace')
        if any(arg.startswith('+chisn_latency_cycles=') for arg in job['run_args']):
            raise ValueError(name + ': use chisn_latency_cycles instead of a run_args override')
        parser = read_ini(job['ini'])
        trace_enabled = int(parser.get('tltest.fuzzer', 'trace.enable', fallback='0').strip(), 0)
        if mode == 'trace':
            if trace_enabled != 1:
                raise ValueError(name + ': INI must set [tltest.fuzzer] trace.enable = 1')
            if not parser.has_option('tltest.fuzzer', 'trace.filepath'):
                raise ValueError(name + ': INI must include trace.filepath for the backend override')
        elif trace_enabled:
            raise ValueError(name + ': fuzz INI must disable trace.enable')
        job['d_ready_backpressure'] = backpressure(parser, 'd')
        job['b_ready_backpressure'] = backpressure(parser, 'b')
        jobs.append(job)
    return dict(version=1, name=data['name'], description=data.get('description', ''),
                manifest=str(path), manifest_sha256=sha256(path), jobs=jobs)


def read_coverage(report):
    tree = ET.parse(Path(report) / 'session.xml')
    scope = tree.find('.//scope[@type="top"]')
    if scope is None:
        raise ValueError('coverage report has no top scope')
    found = {}
    for metric in scope.findall('metric'):
        if metric.get('name') in METRICS:
            covered, total = map(int, metric.get('value', '').split('/'))
            if not 0 <= covered <= total:
                raise ValueError('invalid coverage counts')
            found[metric.get('name')] = dict(covered=covered, total=total,
                                           percent=100.0 * covered / total if total else None)
    if set(found) != set(METRICS):
        raise ValueError('coverage report must contain Line, Cond and Toggle')
    return found


def run_command(command, env, log_path, timeout):
    with Path(log_path).open('w') as log:
        # Each concurrent launcher owns its session, so cleanup cannot signal
        # another job or the suite coordinator. Its descendants inherit the group.
        with subprocess.Popen(command, cwd=str(PROJECT_ROOT), env=env,
                              stdout=log, stderr=subprocess.STDOUT,
                              start_new_session=True) as process:
            try:
                returncode = process.wait(timeout=timeout)
                return dict(returncode=returncode, timed_out=returncode == 124)
            except subprocess.TimeoutExpired:
                try:
                    os.killpg(process.pid, signal.SIGTERM)
                except ProcessLookupError:
                    pass
                try:
                    process.wait(timeout=TERMINATE_GRACE_SECONDS)
                except subprocess.TimeoutExpired:
                    pass
                finally:
                    # The launcher may exit on TERM while descendants ignore it.
                    # Always clear the remaining group, even after reaping its leader.
                    try:
                        os.killpg(process.pid, signal.SIGKILL)
                    except ProcessLookupError:
                        pass
                    process.wait()
                return dict(returncode=None, timed_out=True)


def command_for(target, **variables):
    prefix = ['make', '-C', str(PROJECT_ROOT)]
    return prefix + [target] + [key + '=' + str(value) for key, value in variables.items()]


def snoop_schedule(path):
    rows = []
    for line in Path(path).read_text().splitlines():
        fields = line.split('#', 1)[0].split()
        if fields:
            if len(fields) != 4:
                raise ValueError('snoop schedule requires cycle/address/opcode/retToSrc')
            rows.append((int(fields[0]), int(fields[1], 16), int(fields[2], 16), int(fields[3])))
    return rows


def check_run(job, run_dir, vdb, report):
    log = run_dir / 'simv.log'
    text = log.read_text(errors='replace')
    errors = [line for line in text.splitlines() if FAILURE.search(line)]
    if errors:
        raise ValueError('simulator failure: ' + errors[0][:300])
    if not re.search(r'\btl-test subsystem FINISHED\b', text):
        raise ValueError('simulator did not reach FINISHED')
    effective = run_dir / 'tltest.ini'
    parser = read_ini(effective)
    original = read_ini(job['ini'])
    completion = {}
    if job['mode'] == 'trace':
        counts = re.findall(r'Trace summary: sent\{R/W/E\}=(\d+)/(\d+)/(\d+), recv\{R/W/E\}=(\d+)/(\d+)/(\d+), pending_entries=(\d+)', text)
        if not counts or counts[-1][:3] != counts[-1][3:6] or int(counts[-1][6]) != 0:
            raise ValueError('trace completion counters are missing or not drained')
        configured = Path(parser.get('tltest.fuzzer', 'trace.filepath'))
        if (run_dir / configured).resolve() != Path(job['trace']):
            raise ValueError('effective INI selected a different trace')
        original.set('tltest.fuzzer', 'trace.filepath', parser.get('tltest.fuzzer', 'trace.filepath'))
        completion = dict(completion_policy='trace_drained', sent_RWE=list(map(int, counts[-1][:3])),
                          received_RWE=list(map(int, counts[-1][3:6])))
    else:
        completion = dict(completion_policy='fuzzer_finished',
                          maximum_cycle=int(parser.get('tltest.config', 'maximum_cycle', fallback='0'), 0))
    if dict(original) != dict(parser):
        raise ValueError('effective INI differs from requested configuration')
    if job.get('chisnp'):
        snp = re.findall(r'\[ChiSnSnp-FINAL\] snoops issued=(\d+) completed=(\d+) outstanding=(\d+)', text)
        if not snp:
            raise ValueError('active snoop summary is missing')
        issued, completed, outstanding = map(int, snp[-1])
        planned = len(snoop_schedule(job['chisnp']))
        if issued != planned or issued <= 0 or issued != completed or outstanding != 0:
            raise ValueError('active snoops did not complete cleanly (planned={}, issued={}, completed={}, outstanding={})'.format(
                planned, issued, completed, outstanding))
        completion['snoops'] = dict(planned=planned, issued=issued, completed=completed, outstanding=outstanding)
    prefetch_final = re.findall(
        r'\[Prefetch-FINAL\] planned=(\d+) sent=(\d+) accepted=(\d+) merges=(\d+) returned=(\d+) mshr_mask=([0-9a-fA-F]+)', text)
    if prefetch_final:
        values = prefetch_final[-1]
        completion['prefetch'] = dict(zip(('planned', 'sent', 'accepted', 'merges', 'returned'), map(int, values[:5])))
        completion['prefetch']['mshr_mask'] = values[5]
    if not vdb.is_dir():
        raise ValueError('coverage database is missing')
    return dict(coverage=read_coverage(report), **completion,
                d_ready_backpressure=backpressure(parser, 'd'), b_ready_backpressure=backpressure(parser, 'b'), effective_ini=str(effective),
                effective_ini_sha256=sha256(effective), simv_log=str(log), simv_log_sha256=sha256(log))


def format_metric(value):
    if not value:
        return '-'
    percentage = '{:.2f}%'.format(value['percent']) if value['percent'] is not None else 'n/a'
    return '{} ({}/{})'.format(percentage, value['covered'], value['total'])


def atomic_write(path, text):
    temporary = path.with_name(path.name + '.tmp')
    temporary.write_text(text)
    temporary.replace(path)


def build_fingerprints(env):
    cache = Path(env.get('TLTEST_VCS_BUILD_DIR', str(PROJECT_ROOT / 'build_vcs')))
    if not cache.is_absolute():
        cache = PROJECT_ROOT / cache
    paths = [cache / 'coverage/simv', PROJECT_ROOT / 'main/build/libtltest_dpi.so',
             Path(env.get('TLTEST_VCS_TB', str(PROJECT_ROOT / 'vcs/tb/vcs_tb.sv'))),
             PROJECT_ROOT / 'vcs/config/coverage.hier']
    if is_l2sn_mode(env):
        paths.append(PROJECT_ROOT / 'vcs/tb/vcs_tb_l2sn.sv')
        paths.extend(Path(p) for p in env.get('TLTEST_VCS_EXTRA_DPI_LIBS', '').split())
    return {str(path): sha256(path) for path in paths if path.is_file()}


def write_summary(output, summary):
    atomic_write(output / 'summary.json', json.dumps(summary, ensure_ascii=False, indent=2) + '\n')
    rows = ['# Coverage suite: ' + summary['suite'], '',
            'Status: **{}**. Only passing jobs in this invocation are merged.'.format(summary['status']), '',
            'Parallel jobs: {}. Preparation: {}.'.format(summary['parallelism'], summary['preparation']['status']), '',
            '| Job | Mode | Status | INI | D.ready period/low/start (ticks) | B.ready period/low/start (ticks) | Line | Condition | Toggle |',
            '|---|---|---|---|---|---|---|---|---|']
    for job in summary['jobs']:
        bp = job['d_ready_backpressure']
        settings = '{}/{}/{}'.format(bp['period_ticks'], bp['low_ticks'], bp['start_ticks']) if bp['enabled'] else 'off'
        bbp = job['b_ready_backpressure']
        bsettings = '{}/{}/{}'.format(bbp['period_ticks'], bbp['low_ticks'], bbp['start_ticks']) if bbp['enabled'] else 'off'
        metrics = job.get('coverage', {})
        rows.append('| {} | {} | {} | {} | {} | {} | {} | {} | {} |'.format(
            job['name'], job['mode'], job['status'], job['ini'], settings, bsettings,
            *(format_metric(metrics.get(key)) for key in METRICS)))
    rows += ['', '## Merged coverage', '']
    for key in METRICS:
        rows.append('- {}: {}'.format(key, format_metric((summary.get('coverage') or {}).get(key))))
    if summary.get('exclusions'):
        rows += ['', '## Merged coverage (with exclusions)', '']
        for key in METRICS:
            rows.append('- {}: {}'.format(key, format_metric((summary.get('coverage_excluded') or {}).get(key))))
        rows += ['', 'Exclusions: `{}` ({} files)'.format(
            summary['exclusions']['spec'], len(summary['exclusions']['files']))]
        warnings = summary['merge'].get('exclusion_warnings') or []
        if warnings:
            rows.append('Exclusion warnings: {}'.format(len(warnings)))
            rows.extend('- {}'.format(warning) for warning in warnings)
    rows += ['', 'Merge: ' + summary['merge']['status'], '',
             'HTML report: `coverage/report_merged/dashboard.html`']
    if summary.get('exclusions'):
        rows.append('Excluded HTML report: `coverage/report_merged_excluded/dashboard.html`')
    rows += ['', '## Failures', '']
    rows.extend('- {}: {}'.format(job['name'], job['error']) for job in summary['jobs'] if job.get('error'))
    if summary['preparation'].get('error'):
        rows.append('- Preparation: ' + summary['preparation']['error'])
    if summary['merge'].get('error'):
        rows.append('- Merge: ' + summary['merge']['error'])
    atomic_write(output / 'summary.md', '\n'.join(rows) + '\n')


def fail_job(job, error, coverage_dir):
    job.update(status='failed', error=str(error))
    vdb = coverage_dir / 'vdb' / (job['name'] + '.vdb')
    if vdb.exists():
        quarantine = coverage_dir / 'quarantine' / vdb.name
        quarantine.parent.mkdir(parents=True, exist_ok=True)
        shutil.move(str(vdb), str(quarantine))
        job['quarantined_vdb'] = str(quarantine)


def is_l2sn_mode(env):
    return Path(env.get('TLTEST_VCS_TB', '')).name == 'vcs_tb_l2sn.sv'


def check_chisn_counts(log, expectations):
    final = [line for line in log.splitlines() if '[ChiSnSnp-FINAL]' in line]
    if not final:
        raise ValueError('missing CHI SN final counters')
    counts = {key: int(value) for key, value in
              re.findall(r'\b(split_reads|unique_clean_reads|evict_comp_only|retry_acks|credit_grants|retry_reissues|dct_forwards|retry_pending)=(\d+)\b', final[-1])}
    if counts.get("retry_pending", 0):
        raise ValueError("CHI SN retry state did not drain")
    for key, rule in expectations.items():
        minimum = rule['at_least']
        if counts.get(key, 0) < minimum:
            raise ValueError('CHI SN {}={} below required {}'.format(key, counts.get(key, 0), minimum))
    return counts


def run_job(spec, base_env, coverage_dir, run_root, output):
    """Workers own only their job files; the coordinator owns all suite summaries."""
    job = dict(spec, status='running', error=None)
    env = base_env.copy()
    # Each L2SN job owns its modes. Ambient flags cannot silently replace
    # the baseline scenarios or leak between parallel coverage jobs.
    if is_l2sn_mode(env):
        modes = {key: job.get('chisn', {}).get(key, False) for key in CHISN_MODES}
        job['chisn'] = modes
        env.update({variable: '1' if modes[key] else '0'
                    for key, variable in CHISN_MODES.items()})
    run_args = list(job['run_args'])
    if 'chisn_latency_cycles' in job:
        run_args.append('+chisn_latency_cycles=' + str(job['chisn_latency_cycles']))
    if job.get('chisnp'):
        run_args.append('+chisnp=' + job['chisnp'])
    env.update(TLTEST_VCS_RUN_ARGS=' '.join(run_args), TLTEST_VCS_TIMEOUT=str(job['timeout_seconds']))
    vdb = coverage_dir / 'vdb' / (job['name'] + '.vdb')
    report = coverage_dir / 'reports' / job['name']
    run_dir = Path(str(run_root) + '_' + job['name'])
    launch_log = output / 'launch' / (job['name'] + '.log')
    if job['mode'] == 'trace':
        command = command_for('vcs-coverage-case', NAME=job['name'], INI=job['ini'], TRACE_FILE=job['trace'])
    else:
        command = command_for('vcs-coverage-fuzz', NAME=job['name'], INI=job['ini'])
    job.update(command=command, launch_log=str(launch_log), vdb=str(vdb), report=str(report))
    start = time.monotonic()
    job['started_at'] = datetime.now(timezone.utc).isoformat()
    try:
        result = run_command(command, env, launch_log, job['timeout_seconds'] + 180)
        if result['returncode'] and 'VCS simulation timed out' in launch_log.read_text(errors='replace'):
            result['timed_out'] = True
        job.update(result)
        if result['timed_out']:
            raise ValueError('test timed out')
        if result['returncode'] != 0:
            raise ValueError('launcher exited with status {}; see {}'.format(result['returncode'], launch_log))
        inputs = ['ini']
        if job['mode'] == 'trace':
            inputs.append('trace')
        if job.get('chisnp'):
            inputs.append('chisnp')
        if any(sha256(job[key]) != job[key + '_sha256'] for key in inputs):
            raise ValueError('trace, INI or chisnp schedule changed during execution')
        job.update(check_run(job, run_dir, vdb, report))
        if job.get('chisn_expect'):
            job['chisn_counts'] = check_chisn_counts(
                launch_log.read_text(errors='replace'), job['chisn_expect'])
        job['build_sha256'] = build_fingerprints(env)
        job['status'] = 'passed'
    except (ValueError, OSError, configparser.Error, ET.ParseError) as exc:
        fail_job(job, exc, coverage_dir)
    job['elapsed_seconds'] = round(time.monotonic() - start, 3)
    job['finished_at'] = datetime.now(timezone.utc).isoformat()
    return job


def run_suite(suite, output, parallelism=128):
    if type(parallelism) is not int or parallelism <= 0:
        raise ValueError('parallelism must be a positive integer')
    base_env = os.environ.copy()
    case_report_mode = base_env.get('TLTEST_VCS_CASE_REPORT_MODE', 'summary').strip() or 'summary'
    if case_report_mode not in ('summary', 'full'):
        raise ValueError("TLTEST_VCS_CASE_REPORT_MODE must be 'summary' or 'full'")
    base_env['TLTEST_VCS_CASE_REPORT_MODE'] = case_report_mode
    exclusion_spec = base_env.get('TLTEST_VCS_EXCLUSIONS', '').strip()
    exclusion_files = resolve_exclusions(exclusion_spec)
    exclusions_info = dict(
        spec=exclusion_spec,
        files=[str(p) for p in exclusion_files],
        sha256={str(p): sha256(p) for p in exclusion_files},
    ) if exclusion_files else None
    output = Path(output).resolve()
    output.mkdir(parents=True, exist_ok=False)
    (output / 'launch').mkdir()
    (output / 'suite.json').write_text(json.dumps(suite, ensure_ascii=False, indent=2) + '\n')
    coverage_dir = output / 'coverage'
    run_root = output / 'run/vcs_run'
    for key in ('TLTEST_VCS_TRACE', 'TLTEST_VCS_INI', 'TLTEST_VCS_RUN_ARGS', 'TLTEST_VCS_TIMEOUT'):
        base_env.pop(key, None)
    base_env.update(TLTEST_VCS_COVERAGE_DIR=str(coverage_dir), TLTEST_VCS_RUN_ROOT=str(run_root))
    active_jobs = suite['jobs'] if is_l2sn_mode(base_env) else [j for j in suite['jobs'] if not j.get('l2sn_only')]
    skipped_l2sn = len(suite['jobs']) - len(active_jobs)
    summary = dict(suite=suite['name'], status='running', output=str(output), parallelism=parallelism,
                   jobs=[dict(spec, status='pending', error=None) for spec in active_jobs],
                   coverage=None, preparation=dict(status='running'), merge=dict(status='pending'))
    if exclusions_info:
        summary['exclusions'] = exclusions_info
        summary['coverage_excluded'] = None
    print('Suite output: ' + str(output), flush=True)
    print('Parallel jobs: {}'.format(parallelism), flush=True)
    if skipped_l2sn:
        print('Skipped {} l2sn_only job(s) in openLLC mode'.format(skipped_l2sn), flush=True)
    write_summary(output, summary)
    # Prepare once before any simulation; workers cannot trigger forced rebuilds.
    prepare_log = output / 'launch/prepare.log'
    try:
        result = run_command(command_for('vcs-coverage-prepare'), base_env, prepare_log, 600)
        if result['timed_out'] or result['returncode'] != 0:
            raise ValueError('coverage cache preparation failed; see ' + str(prepare_log))
        summary['preparation'] = dict(status='passed', log=str(prepare_log), **result)
        summary['build_sha256'] = build_fingerprints(base_env)
    except (ValueError, OSError) as exc:
        summary.update(status='failed', preparation=dict(status='failed', error=str(exc), log=str(prepare_log)),
                       merge=dict(status='skipped', error='coverage cache preparation failed'))
        for job in summary['jobs']:
            job['status'] = 'skipped'
        write_summary(output, summary)
        print(str(exc), flush=True)
        return summary
    base_env['TLTEST_VCS_REBUILD'] = '0'
    totals = None
    with ThreadPoolExecutor(max_workers=parallelism) as pool:
        pending = {}
        next_index = 0

        def submit(index):
            job = summary['jobs'][index]
            job['status'] = 'running'
            print('[{}/{}] {}: running'.format(index + 1, len(active_jobs), job['name']), flush=True)
            future = pool.submit(run_job, active_jobs[index], base_env, coverage_dir, run_root, output)
            pending[future] = index

        while next_index < min(parallelism, len(active_jobs)):
            submit(next_index)
            next_index += 1
        write_summary(output, summary)
        while pending:
            finished, _ = wait(pending, return_when=FIRST_COMPLETED)
            for future in sorted(finished, key=lambda item: pending[item]):
                index = pending.pop(future)
                try:
                    job = future.result()
                except Exception as exc:
                    job = dict(summary['jobs'][index])
                    fail_job(job, 'worker failed: ' + str(exc), coverage_dir)
                if job['status'] == 'passed':
                    try:
                        if job.pop('build_sha256') != summary['build_sha256']:
                            raise ValueError('simulator, DPI library or coverage configuration changed during suite execution')
                        shape = {key: value['total'] for key, value in job['coverage'].items()}
                        if totals is not None and shape != totals:
                            raise ValueError('coverage denominator differs from previous jobs')
                        totals = shape
                    except ValueError as exc:
                        fail_job(job, exc, coverage_dir)
                summary['jobs'][index] = job
                print('  {}: {}{}'.format(job['name'], job['status'], ': ' + job['error'] if job['error'] else ''), flush=True)
                if next_index < len(active_jobs):
                    submit(next_index)
                    next_index += 1
                write_summary(output, summary)
    passing = [job for job in summary['jobs'] if job['status'] == 'passed']
    if passing:
        merge_log = output / 'launch/merge.log'
        try:
            expected = {Path(job['vdb']).resolve() for job in passing}
            actual = {p.resolve() for p in (coverage_dir / 'vdb').glob('*.vdb')}
            if actual != expected:
                raise ValueError('merge input does not match passing suite jobs')
            result = run_command(command_for('vcs-coverage-merge'), base_env, merge_log, 600)
            if result['timed_out'] or result['returncode'] != 0:
                raise ValueError('coverage merge failed; see ' + str(merge_log))
            merged = read_coverage(coverage_dir / 'report_merged')
            if {key: value['total'] for key, value in merged.items()} != totals:
                raise ValueError('merged coverage denominator differs from individual runs')
            for key in METRICS:
                individual = [job['coverage'][key]['covered'] for job in passing]
                if not max(individual) <= merged[key]['covered'] <= min(totals[key], sum(individual)):
                    raise ValueError('merged ' + key + ' coverage is not a valid union of passing runs')
            merge_info = dict(status='passed', inputs=[str(p) for p in sorted(expected)], log=str(merge_log))
            if exclusion_files:
                if any(sha256(p) != exclusions_info['sha256'][str(p)] for p in exclusion_files):
                    raise ValueError('exclusion files changed during suite execution')
                excluded = read_coverage(coverage_dir / 'report_merged_excluded')
                for key in METRICS:
                    if excluded[key]['total'] > merged[key]['total']:
                        raise ValueError('excluded ' + key + ' denominator exceeds raw merged denominator')
                    if excluded[key]['covered'] != merged[key]['covered']:
                        raise ValueError('excluded ' + key + ' covered count differs from raw merged count')
                merge_info['excluded_report'] = str(coverage_dir / 'report_merged_excluded')
                merge_info['exclusion_warnings'] = extract_exclusion_warnings(merge_log.read_text(errors='replace'))
                summary['coverage_excluded'] = excluded
            summary.update(coverage=merged, merge=merge_info)
        except (ValueError, OSError, ET.ParseError) as exc:
            summary['merge'] = dict(status='failed', error=str(exc), log=str(merge_log))
    else:
        summary['merge'] = dict(status='skipped', error='no passing jobs')
    summary['status'] = 'passed' if len(passing) == len(summary['jobs']) and summary['merge']['status'] == 'passed' else 'failed'
    write_summary(output, summary)
    print('Suite {}: {}/{} jobs passed'.format(summary['status'], len(passing), len(summary['jobs'])), flush=True)
    for key in METRICS:
        print('  {}: {}'.format(key, format_metric((summary.get('coverage') or {}).get(key))), flush=True)
    if summary.get('coverage_excluded'):
        print('With exclusions:', flush=True)
        for key in METRICS:
            print('  {}: {}'.format(key, format_metric(summary['coverage_excluded'].get(key))), flush=True)
        warnings = summary['merge'].get('exclusion_warnings') or []
        if warnings:
            print('  Exclusion warnings: {} (see {})'.format(len(warnings), summary['merge']['log']), flush=True)
    print('Summary: ' + str(output / 'summary.md'), flush=True)
    return summary


def positive_int(value):
    try:
        parsed = int(value)
    except ValueError:
        raise argparse.ArgumentTypeError('must be a positive integer')
    if parsed <= 0:
        raise argparse.ArgumentTypeError('must be a positive integer')
    return parsed


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('suite', nargs='?', default=str(PROJECT_ROOT / 'vcs/suites/full.json'),
                        help='JSON suite (default: vcs/suites/full.json); paths are relative to the project root')
    parser.add_argument('-j', '--jobs', type=positive_int, default=128, help='maximum concurrent jobs (default: 128; use 1 for serial)')
    parser.add_argument('--output', type=Path, help='new output directory (must not already exist)')
    parser.add_argument('--dry-run', action='store_true', help='validate and show all trace/INI settings without running')
    args = parser.parse_args(argv)
    try:
        suite = load_suite(args.suite)
        suite['parallelism'] = args.jobs
        exclusion_files = resolve_exclusions(os.environ.get('TLTEST_VCS_EXCLUSIONS', ''))
        if exclusion_files:
            suite['exclusions'] = [str(p) for p in exclusion_files]
        if args.dry_run:
            print(json.dumps(suite, ensure_ascii=False, indent=2))
            return 0
        output = args.output or PROJECT_ROOT / 'build_vcs/suites' / suite['name'] / (
            datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%SZ') + '-' + uuid.uuid4().hex[:8])
        return 0 if run_suite(suite, output, parallelism=args.jobs)['status'] == 'passed' else 1
    except (ValueError, OSError, configparser.Error, ET.ParseError) as exc:
        print('error: ' + str(exc), file=sys.stderr)
        return 2


if __name__ == '__main__':
    sys.exit(main())
