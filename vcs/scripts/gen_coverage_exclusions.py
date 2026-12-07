#!/usr/bin/env python3
"""Generate RTL-resilient Synopsys VCS/URG (.el) exclusion files from semantic waiver rules.

Design principles for resilience across minor Chisel/FIRRTL RTL edits:
1. Omit brittle module-level CHECKSUM headers so URG matches by object signature
   (Block/Condition signature or Toggle signal declaration) even when unrelated
   edits shift line numbers, block IDs, or module checksums.
2. Express every waiver semantically (module/instance scope + RTL signal/expression
   predicate + RTL proof annotation) rather than hardcoding Verilog line numbers
   or firtool anonymous wire indices (_GEN_*, _w_beatSel_T_*).
3. Split exclusions into three auditable layers:
   - l2sn_structural.el      : mathematically/structurally unreachable RTL
   - l2sn_config_disabled.el : features disabled at TestTopMatrixL2SN elaboration
   - l2sn_toggle.el          : non-functional / constant / tied-0 Toggle bits
4. Intersect with live uncovered items so `urg -excl_strict` passes with zero
   illegal-exclusion warnings and never masks real covered logic.

Usage:
  # 1. Dump full exclusion templates from a merged VDB on eda01:
  #    urg -full64 -dir merged.vdb -metric line+cond+tgl -dump full_exclusions line+cond+tgl
  # 2. Resolve semantic rules against the dump + merged HTML report:
  #    python3 vcs/scripts/gen_coverage_exclusions.py \\
  #      --dump-dir <urg_dump_dir> \\
  #      --report-dir <report_merged_dir> \\
  #      --out-dir vcs/config/exclusions
"""

import argparse
import os
import re
import sys
from collections import defaultdict
from pathlib import Path


def strip_tags(html: str) -> str:
    return (
        re.sub(r"<[^>]+>", "", html)
        .replace("&lt;", "<")
        .replace("&gt;", ">")
        .replace("&amp;", "&")
        .replace("&nbsp;", " ")
    )


def parse_dump_entries(path: Path):
    """Parse URG fullexclude*.{line,cond,tgl} into {scope: [(line_no, entry_str), ...]}."""
    sections = defaultdict(list)
    cur_scope = None
    cur_line = None
    with open(path, encoding="utf-8", errors="replace") as f:
        for raw in f:
            line = raw.strip()
            if line.startswith("// "):
                line = line[3:].strip()
            elif line.startswith("//"):
                line = line[2:].strip()
            if not line or line.startswith("====") or line.startswith("CHECKSUM:"):
                continue
            if line.startswith("MODULE:") or line.startswith("INSTANCE:"):
                cur_scope = line
                cur_line = None
            elif line.startswith("ANNOTATION:"):
                m = re.search(r"LineNumber:\s*(\d+)", line)
                if m:
                    cur_line = int(m.group(1))
            elif cur_scope and (
                line.startswith("Block ")
                or line.startswith("Condition ")
                or line.startswith("Toggle ")
            ):
                sections[cur_scope].append((cur_line, line))
    return sections


def load_uncovered_from_report(report_dir: Path):
    """Extract exact uncovered lines, condition vectors, and toggle slices from URG HTML."""
    mod_files = {}
    with open(report_dir / "modlist.html", encoding="utf-8", errors="replace") as f:
        for m in re.finditer(r'href="(mod\d+\.html)"[^>]*>([^<]+)</a>', f.read()):
            mod_files[m.group(2).strip()] = m.group(1)

    # Module-level uncovered line numbers: {modname: set(line_no)}
    mod_uncov_lines = {}
    # Module-level uncovered cond vectors: {modname: set((line_no, expr_norm, vec_str))}
    mod_uncov_conds = {}
    # Module-level uncovered toggle slices: {modname: [(sig_with_slice, miss_0to1, miss_1to0), ...]}
    mod_uncov_toggles = {}

    for modname, fn in mod_files.items():
        with open(report_dir / fn, encoding="utf-8", errors="replace") as f:
            s = f.read()

        # Lines
        lidx = s.find("Line Coverage for Module")
        cidx = s.find("Cond Coverage for Module")
        tidx = s.find("Toggle Coverage for Module")
        inst_cut = s.find("Coverage for Instance")
        if lidx >= 0:
            lend = min(x for x in (cidx, tidx, inst_cut, len(s)) if x > lidx)
            ul = set()
            for ln in s[lidx:lend].splitlines():
                if "0/1" in ln and "==>" in ln:
                    tok = strip_tags(ln).strip().split()
                    if tok and tok[0].isdigit():
                        ul.add(int(tok[0]))
            mod_uncov_lines[modname] = ul

        # Conds
        if cidx >= 0:
            cend = min(x for x in (tidx, inst_cut, len(s)) if x > cidx)
            uc = set()
            for b in re.split(r'<pre class="code">', s[cidx:cend])[1:]:
                if 'class="uRed"' not in b:
                    continue
                m_pre = re.match(r"(.*?)</pre>", b, re.S)
                if not m_pre:
                    continue
                pre = strip_tags(m_pre.group(1))
                lm = re.search(r"LINE\s+(\d+)", pre)
                lno = int(lm.group(1)) if lm else 0
                em = re.search(r"(?:SUB-)?EXPRESSION\s*(.*?)(?:\n\s*-|\Z)", pre, re.S)
                expr_txt = re.sub(r"\s+", " ", em.group(1)).strip() if em else ""
                expr_txt = re.sub(r"^Number\s+Term\s+\d+\s+", "", expr_txt)
                for tr in re.finditer(r'<tr class="uRed">(.*?)</tr>', b, re.S):
                    vals = [
                        strip_tags(x).strip()
                        for x in re.findall(r"<td[^>]*>(.*?)</td>", tr.group(1), re.S)
                    ]
                    if len(vals) >= 2:
                        vec = "".join(vals[:-1])
                        uc.add((lno, vec, expr_txt))
            mod_uncov_conds[modname] = uc

        # Toggles (module-level section only)
        if tidx >= 0:
            tend = inst_cut if (inst_cut > tidx) else len(s)
            ut = []
            for tr in re.finditer(
                r"<tr>\s*<td>([^<]+)</td>\s*<td[^>]*>(Yes|No)</td>\s*<td[^>]*>(Yes|No)</td>\s*<td[^>]*>(Yes|No)</td>",
                s[tidx:tend],
            ):
                sig, both, f10, f01 = tr.group(1), tr.group(2), tr.group(3), tr.group(4)
                if both == "Yes":
                    continue
                ut.append((sig.strip(), f01 == "No", f10 == "No"))
            mod_uncov_toggles[modname] = ut

    # Instance-level uncovered lines & conds for mshrs_14, mshrs_15, refillBuf
    inst_uncov_lines = {}
    inst_uncov_conds = {}

    def parse_instance_chunk(inst_key: str, chunk: str):
        cstart = chunk.find("Cond Coverage for Instance")
        tstart = chunk.find("Toggle Coverage for Instance")
        lsec = chunk[:cstart] if cstart >= 0 else (chunk[:tstart] if tstart >= 0 else chunk)
        csec = chunk[cstart:tstart] if (cstart >= 0 and tstart >= 0) else ""
        ul = set()
        for ln in lsec.splitlines():
            if "0/1" in ln and "==>" in ln:
                tok = strip_tags(ln).strip().split()
                if tok and tok[0].isdigit():
                    ul.add(int(tok[0]))
        inst_uncov_lines[inst_key] = ul

        uc = set()
        for b in re.split(r'<pre class="code">', csec)[1:]:
            if 'class="uRed"' not in b:
                continue
            m_pre = re.match(r"(.*?)</pre>", b, re.S)
            if not m_pre:
                continue
            pre = strip_tags(m_pre.group(1))
            lm = re.search(r"LINE\s+(\d+)", pre)
            lno = int(lm.group(1)) if lm else 0
            # Extract expression text for precise disambiguation when multiple conds share a line
            em = re.search(r"(?:SUB-)?EXPRESSION\s*(.*?)(?:\n\s*-|\Z)", pre, re.S)
            expr_txt = re.sub(r"\s+", " ", em.group(1)).strip() if em else ""
            expr_txt = re.sub(r"^Number\s+Term\s+\d+\s+", "", expr_txt)
            for tr in re.finditer(r'<tr class="uRed">(.*?)</tr>', b, re.S):
                vals = [
                    strip_tags(x).strip()
                    for x in re.findall(r"<td[^>]*>(.*?)</td>", tr.group(1), re.S)
                ]
                if len(vals) >= 2:
                    vec = "".join(vals[:-1])
                    uc.add((lno, vec, expr_txt))
        inst_uncov_conds[inst_key] = uc

    for fn in sorted(os.listdir(report_dir)):
        if not re.match(r"^mod\d+_\d+\.html$", fn) and fn != mod_files.get("MSHRBuffer"):
            continue
        with open(report_dir / fn, encoding="utf-8", errors="replace") as f:
            s = f.read()
        starts = [m.start() for m in re.finditer(r"Line Coverage for Instance\s*:", s)]
        for i, st in enumerate(starts):
            en = starts[i + 1] if i + 1 < len(starts) else len(s)
            chunk = s[st:en]
            hm = re.search(r"tltest_vcs_tb\.[A-Za-z0-9_.$]+", chunk[:350])
            if hm:
                parse_instance_chunk(hm.group(0), chunk)

    return mod_uncov_lines, mod_uncov_conds, mod_uncov_toggles, inst_uncov_lines, inst_uncov_conds


def cond_vector_info(entry: str):
    """Return (cond_expr, vec_str) if entry is a specific Condition vector, else (None, None)."""
    m = re.match(r'^Condition\s+\d+\s+"[^"]+"\s+"(.*)"\s+\(\d+\s+"([01\-]+)"\)$', entry)
    if not m:
        return None, None
    return m.group(1), m.group(2)


def norm_expr(s: str) -> str:
    return re.sub(r"[\s()]+", "", s)


def cond_matches_uncov(lno, vec, expr, uncov_set) -> bool:
    """Exact match of a dump Condition entry against URG HTML uncovered (lno, vec, expr_txt)."""
    enorm = norm_expr(expr.rsplit(" ", 2)[0])
    for ulno, uvec, uexpr in uncov_set:
        if ulno == lno and uvec == vec and norm_expr(uexpr) == enorm:
            return True
    return False


def is_mshr_channel_a_line(sig: str) -> bool:
    """Semantic predicate: Block in MSHR belonging strictly to Channel-A-only functionality."""
    ch_a_tokens = (
        "io_replResp_bits_",
        "io_resps_rxrsp_bits_",
        "io_resps_rxdat_bits_",
        "state_s_acquire",
        "cmo_cbo",
        "req_released_",
        "retryTimes",
        "backoffTimer",
        "pcrdtype",
        "mp_grant_task_merge_task_",
        "io_aMergeTask_bits_",
        "tgtid_rcompack",
        "txnid_rcompack",
        "tgtid_wcompack",
        "txnid_wcompack",
        "srcid_retryack",
        "acquire_ts",
        "release_ts",
        "dirResult_meta_state",
        "io_resps_sinkC_valid",
        "io_alloc_valid",
    )
    if any(t in sig for t in ch_a_tokens):
        return True
    # FIRRTL-generated temp condition guards inside the nestedwb/dirResult_meta_state block
    if re.search(r"\b_GEN_\d+\b", sig) and 'if (' in sig:
        return True
    return False


def is_mshr_channel_a_cond(expr: str) -> bool:
    """Semantic predicate: Condition in MSHR belonging strictly to Channel-A-only functionality."""
    ch_a_tokens = (
        "mp_grant_valid",
        "mp_release",
        "release_valid1",
        "release_valid2",
        "(dirResult_meta_state[1] ? 3'b1 : 3'h2)",
        "mp_cbwrdata",
        "mp_cmometaw",
        "cmo_cbo",
        "req_cbo",
        "req_putfull",
        "req_get",
        "req_prefetch",
        "req_promoteT",
        "req_needT",
        "req_aliasTask",
        "req_param",
        "req_reqSource",
        "merge_task",
        "mergeA",
        "aMergeTask",
        "io_aMergeTask",
        "gotT",
        "gotDirty",
        "gotGrantData",
        "gotRetryAck",
        "gotPCrdGrant",
        "wcompack",
        "rcompack",
        "rxrsp",
        "rxdat",
        "replResp",
        "retryTimes",
        "backoffTimer",
        "pcrdtype",
        "beatCnt",
        "isEvict",
        "isWriteEvict",
        "isWriteBack",
        "isWriteClean",
        "state_s_acquire",
        "state_s_release",
        "state_s_refill",
        "state_s_cmoresp",
        "state_w_grant",
        "state_w_releaseack",
        "state_w_replResp",
        "txreq",
        "txrsp",
        "nestedwb",
        "req_channel[0]",
        "denied",
        "corrupt",
        "isKeyword",
        "fromL2pft",
        "ameIndex",
        "ameChannel",
        "matrixTask",
        "matrixPrefetchTag",
        "_io_tasks_mainpipe_bits_T_2",
        "_GEN_",
    )
    return any(t in expr for t in ch_a_tokens)


# Semantic Toggle allowlist: (rule_id, category, annotation, predicate(modname, base_sig, slice_str))
TOGGLE_RULES = [
    (
        "T1_perf_timers",
        "64-bit performance counters, cycle timers, and TopDownMonitor counters (high bits unreachable in simulation duration)",
        lambda mod, sig, sl: (
            mod == "TopDownMonitor"
            or re.match(r"^w_\d+$", sig) is not None
            or re.match(r"^timers_\d+$", sig) is not None
            or re.match(r"^hpm_timers_\d+$", sig) is not None
            or sig in ("timer", "acquire_ts", "release_ts", "validCnt", "grantCnt")
            or any(
                k in sig.lower()
                for k in (
                    "perf",
                    "_timer",
                    "acquire_period",
                    "release_period",
                    "backofftimer",
                )
            )
        ),
    ),
    (
        "T2_hw_constants_and_protocol_zero",
        "Hardware/topology constants and protocol-defined zero fields (constant io_id, 64B-aligned addr[5:0]/off[5:0], single-SAM tgtID, narrow MSHR/entry IDs, TL-B data[255:3], CHI RXDAT be[31:0])",
        lambda mod, sig, sl: (
            sig == "io_id"
            or (sig.endswith("_off") or sig == "req_off")
            or (
                any(k in sig for k in ("_addr", "bits_addr"))
                and sl in ("[5:0]", "[4:0]", "[3:0]", "[2:0]", "[1:0]", "[0]")
            )
            or (
                ("tgtID" in sig or "tgtid" in sig)
                and any(k in sig for k in ("txreq", "tx_req", "tx_dat", "txdat"))
            )
            or (
                mod == "MSHR"
                and sig
                in (
                    "io_tasks_txreq_bits_txnID",
                    "io_tasks_txreq_bits_txnID_0",
                    "io_tasks_mainpipe_bits_mshrId",
                    "req_snpHitReleaseIdx",
                    "io_tasks_mainpipe_bits_snpHitReleaseIdx",
                    "io_alloc_bits_task_snpHitReleaseIdx",
                )
            )
            or (
                mod.startswith("MMIOBridgeEntry")
                and sig in ("io_chi_tx_req_bits_txnID", "io_id")
            )
            or (
                mod in ("SourceB", "Slice", "MSHRCtl", "CoupledL2")
                and (
                    sig.endswith("_b_bits_data")
                    or sig == "io_sourceB_bits_data"
                    or sig == "io_toSourceB_bits_data"
                )
            )
            or (
                mod in ("RXDAT", "Queue1_CHIDAT", "Pipeline_4")
                and sig.endswith("_bits_be")
            )
        ),
    ),
    (
        "T3_unused_sidebands_and_disabled_features",
        "Unused/tied-0 CHI/TL sideband fields and compile-time disabled feature signals in TestTopMatrixL2SN (vaddr/pc/tlb_req, matrixPrefetchTag, non-Matrix ameIndex, unused CHI QoS/MPAM/Poison/TagOp/TU/Rsvdc/CBusy/Stash/MemAttr, disabled ECC/L2Flush/BOP)",
        lambda mod, sig, sl: (
            any(
                k in sig.lower()
                for k in (
                    "vaddr",
                    "_bits_pc",
                    "_pc",
                    "tlb_req",
                    "matrixprefetchtag",
                    "cmoall",
                    "l2flush",
                    "tagerr",
                    "dataerr",
                    "qos",
                    "mpam",
                    "poison",
                    "tagop",
                    "rsvdc",
                    "lpid",
                    "cbusy",
                    "stash",
                    "returnnid",
                    "returntxnid",
                    "snoopme",
                    "donotgotosd",
                    "snpattr",
                    "memattr",
                    "_bits_ns",
                    "_bits_order",
                    "_bits_tu",
                    "_bits_tag",
                    "datasource",
                    "needhint",
                    "iskeyword",
                    "froml2pft",
                    "prefetchresp",
                    "pftresp",
                )
            )
            and "req_tag" not in sig.lower()
            and "metatag" not in sig.lower()
            and "dirresult_tag" not in sig.lower()
            and not sig.endswith("_tag")
            and "bits_tag" not in sig.lower()
            or (
                "ameindex" in sig.lower()
                and mod in ("SinkC", "RXSNP", "TwoLevelRRArbiter_1", "FastArbiter_4", "SourceB")
            )
            or (
                mod == "TwoLevelRRArbiter_7"
                and "io_in_15_bits_ameIndex" in sig
            )
            or (mod in ("Queue10_GrantBuffer_Anon", "Queue1_PrefetchResp"))
        ),
    ),
]


def format_el_header(title: str, description: str) -> str:
    return (
        "//======================================================================\n"
        f"// {title}\n"
        f"// {description}\n"
        "//\n"
        "// Resilience note: CHECKSUM headers are intentionally omitted so URG\n"
        "// matches entries by signature across minor RTL edits. Always load with\n"
        "// `urg -excl_strict` so covered objects can never be masked.\n"
        "// Refresh after major Chisel/firtool refactors via:\n"
        "//   python3 vcs/scripts/gen_coverage_exclusions.py ...\n"
        "//======================================================================\n\n"
    )


def write_grouped_el(path: Path, title: str, desc: str, grouped_entries):
    """grouped_entries: list of (scope, annotation, [entry_line, ...])"""
    out = [format_el_header(title, desc)]
    by_scope = defaultdict(list)
    for scope, ann, entries in grouped_entries:
        if entries:
            by_scope[scope].append((ann, entries))
    for scope, blocks in by_scope.items():
        out.append(f"{scope}\n")
        for ann, entries in blocks:
            out.append(f'ANNOTATION: "{ann}"\n')
            for e in entries:
                out.append(f"{e}\n")
        out.append("\n")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("".join(out), encoding="utf-8")


def main():
    ap = argparse.ArgumentParser(description="Generate semantic VCS/URG .el exclusion files")
    ap.add_argument("--dump-dir", required=True, help="Directory with URG fullexclude*.{line,cond,tgl}")
    ap.add_argument("--report-dir", required=True, help="URG merged HTML report directory")
    ap.add_argument("--out-dir", default="vcs/config/exclusions", help="Output directory for .el files")
    args = ap.parse_args()

    dump_dir = Path(args.dump_dir)
    report_dir = Path(args.report_dir)
    out_dir = Path(args.out_dir)

    mod_lines = parse_dump_entries(dump_dir / "fullexclude_module.line")
    mod_conds = parse_dump_entries(dump_dir / "fullexclude_module.cond")
    mod_tgls = parse_dump_entries(dump_dir / "fullexclude_module.tgl")
    inst_lines = parse_dump_entries(dump_dir / "fullexclude.line")
    inst_conds = parse_dump_entries(dump_dir / "fullexclude.cond")

    (
        mod_uncov_l,
        mod_uncov_c,
        mod_uncov_t,
        inst_uncov_l,
        inst_uncov_c,
    ) = load_uncovered_from_report(report_dir)

    structural = []
    config_disabled = []
    stats = {}

    # ------------------------------------------------------------------
    # S1: Arbiter3_CHIREQ / Arbiter3_TaskBundle (MainPipe toTXREQ/TXRSP)
    # ------------------------------------------------------------------
    for mod in ("Arbiter3_CHIREQ", "Arbiter3_TaskBundle"):
        sc = f"MODULE: {mod}"
        matched = []
        for lno, entry in mod_conds.get(sc, []):
            expr, vec = cond_vector_info(entry)
            if expr and vec == "1" and (
                expr.startswith("(io_in_0_valid ?") or expr.startswith("(io_in_1_valid ?")
            ):
                matched.append(entry)
        stats[f"S1_{mod}_cond"] = len(matched)
        structural.append((
            sc,
            "S1 [Structural]: TXREQ.scala:75 (io.pipeReq.ready:=true.B) and TXRSP.scala:79 (io.pipeRsp.ready:=true.B) guarantee S3 always fires; S4/S5 arbiter inputs io_in_1/io_in_0 are never valid.",
            matched,
        ))

    # ------------------------------------------------------------------
    # S2: MSHR dirResult_meta_state FIRRTL mutual-exclusion cross-product
    # ------------------------------------------------------------------
    mshr_mod_ul = mod_uncov_l.get("MSHR", set())
    s2_lines = []
    for lno, entry in mod_lines.get("MODULE: MSHR", []):
        if lno not in mshr_mod_ul:
            continue
        # Only match blocks inside the dirResult_meta_state FIRRTL update tree
        if any(
            k in entry
            for k in (
                "dirResult_meta_state",
                "if (io_alloc_valid)",
                "if (_GEN_",
            )
        ):
            s2_lines.append(entry)
    stats["S2_MSHR_dirResult_meta_state_line"] = len(s2_lines)
    structural.append((
        "MODULE: MSHR",
        "S2 [Structural]: MSHR.scala:79,1072-1090,1291-1297,1397-1444 FIRRTL cross-product of independent when() blocks updating dirResult.meta.state; nestedwb/sinkC (req_valid=1) is mutually exclusive with io_alloc_valid (req_valid=0) and replResp (w_replResp=0, hit=0).",
        s2_lines,
    ))

    # ------------------------------------------------------------------
    # S3/S4/S5 + C1/C3: MODULE: MSHR uncovered conditions
    # ------------------------------------------------------------------
    mshr_mod_uc = mod_uncov_c.get("MSHR", set())
    s3_rxdat, s4_param, s5_trunk = [], [], []
    c1_tagerr, c3_pfsrc = [], []
    disabled_pfsrc_lits = ("5'h08", "5'h09", "5'h0d", "5'h0f", "5'h16")

    for lno, entry in mod_conds.get("MODULE: MSHR", []):
        expr, vec = cond_vector_info(entry)
        if not expr or not cond_matches_uncov(lno, vec, expr, mshr_mod_uc):
            continue
        if vec == "0" and expr.startswith("(_rxdatErrDataSepRespValid_T ?"):
            s3_rxdat.append(entry)
        elif vec == "0" and (
            expr.startswith("((req_param == 3'b0) ?")
            or expr.startswith("((mp_grant_task_merge_task_param == 3'b0) ?")
        ):
            s4_param.append(entry)
        elif vec == "1" and expr.startswith("(_mp_release_task_mp_release_meta_state_T ? 2'h3 : dirResult_meta_state)"):
            s5_trunk.append(entry)
        elif vec == "1" and expr.startswith("(tagErr ? 3'b0 :"):
            c1_tagerr.append(entry)
        elif vec == "1" and any(
            expr.startswith(f"((req_reqSource == {lit}) ?") for lit in disabled_pfsrc_lits
        ):
            c3_pfsrc.append(entry)

    stats["S3_MSHR_rxdat_opcode_cond"] = len(s3_rxdat)
    stats["S4_MSHR_grow_param_default_cond"] = len(s4_param)
    stats["S5_MSHR_cboclean_trunk_cond"] = len(s5_trunk)
    stats["C1_MSHR_tagErr_cond"] = len(c1_tagerr)
    stats["C3_MSHR_disabled_pfSource_cond"] = len(c3_pfsrc)

    structural.append((
        "MODULE: MSHR",
        "S3 [Structural]: MSHR.scala:1165-1199 / RXDAT.scala:34 RN-F RXDAT only receives CompData or DataSepResp; third opcode branch is unreachable.",
        s3_rxdat,
    ))
    structural.append((
        "MODULE: MSHR",
        "S4 [Structural]: MSHR.scala:745-754,836-844 TileLink Grow param only takes 0(NtoB)/1(NtoT)/2(BtoT); default branch of MuxLookup is unreachable.",
        s4_param,
    ))
    structural.append((
        "MODULE: MSHR",
        "S5 [Structural]: MSHR.scala:542-550,1116-1140 CBOClean probes L1 toB and transitions dirResult.meta.state TRUNK->TIP on ProbeAck before mp_release fires.",
        s5_trunk,
    ))
    config_disabled.append((
        "MODULE: MSHR",
        "C1 [Config-Disabled]: TestTopMatrixL2SN.scala:352 / L2Param.scala:142 compiles with enableTagECC=false; tagErr is tied to 0.",
        c1_tagerr,
    ))
    config_disabled.append((
        "MODULE: MSHR",
        "C3 [Config-Disabled]: TestTopMatrixL2SN.scala:356-357 instantiates PrefetchReceiver only (no BOP/PBOP/TP/NL/MatrixPrefetcher); Prefetcher.scala:344-349 asserts PrefetchReceiver pfSource in {SMS(0x0a), Stream(0x0b), Stride(0x0c), Berti(0x0e)}.",
        c3_pfsrc,
    ))

    # ------------------------------------------------------------------
    # S6: mshrs_15 Channel-A paths unreachable (reserved for Channel B)
    # ------------------------------------------------------------------
    m15_inst = "tltest_vcs_tb.dut.l2_nodes.slices_0.mshrCtl.mshrs_15"
    m15_scope = f"INSTANCE: {m15_inst}"
    m15_only_ul = inst_uncov_l.get(m15_inst, set()) - mshr_mod_ul
    s6_lines = []
    for lno, entry in inst_lines.get(m15_scope, []):
        if lno in m15_only_ul and is_mshr_channel_a_line(entry):
            s6_lines.append(entry)

    # Conds on mshrs_15 excluding module-level uncovered conds already waived in S3/S4/S5/C1/C3
    m15_uc_set = inst_uncov_c.get(m15_inst, set())
    s6_conds = []
    for lno, entry in inst_conds.get(m15_scope, []):
        expr, vec = cond_vector_info(entry)
        if not expr:
            continue
        if cond_matches_uncov(lno, vec, expr, mshr_mod_uc):
            continue
        if cond_matches_uncov(lno, vec, expr, m15_uc_set) and is_mshr_channel_a_cond(expr):
            s6_conds.append(entry)

    stats["S6_mshrs15_chA_line"] = len(s6_lines)
    stats["S6_mshrs15_chA_cond"] = len(s6_conds)
    structural.append((
        m15_scope,
        "S6 [Structural]: MSHRCtl.scala:110-113,161-162 a_mshrFull=(pipeReqCount+mshrCount>=15) with low-index priority mshrSelector guarantees mshrs_15 can ONLY allocate Channel B (Snoop) requests; all Channel A paths in mshrs_15 are unreachable.",
        s6_lines + s6_conds,
    ))

    # ------------------------------------------------------------------
    # S7: Downstream mshrs_15 chains (MSHRCtl, CoupledL2, refillBuf, RequestBuffer)
    # ------------------------------------------------------------------
    # MSHRCtl w_15 (txreq) & w_31 (txrsp)
    mshrctl_ul = mod_uncov_l.get("MSHRCtl", set())
    s7_mshrctl = []
    prev_was_m15_guard = False
    for lno, entry in mod_lines.get("MODULE: MSHRCtl", []):
        if lno not in mshrctl_ul:
            prev_was_m15_guard = False
            continue
        if "_mshrs_15_io_tasks_txreq_valid" in entry or "_mshrs_15_io_tasks_txrsp_valid" in entry:
            s7_mshrctl.append(entry)
            prev_was_m15_guard = True
        elif prev_was_m15_guard and re.search(r"w_\d+\s*<=\s*\(w_\d+\s*\+\s*64'b1\)", entry):
            s7_mshrctl.append(entry)
            prev_was_m15_guard = False
        else:
            prev_was_m15_guard = False
    stats["S7_MSHRCtl_mshr15_perf_line"] = len(s7_mshrctl)
    structural.append((
        "MODULE: MSHRCtl",
        "S7 [Structural]: MSHRCtl.scala:166-169 / MSHR.scala:276-281 mshrs_15 is Snoop-only and never asserts tasks.txreq.valid or tasks.txrsp.valid (CompAck); ArbPerf wait counters for index 15 are unreachable.",
        s7_mshrctl,
    ))

    # CoupledL2 w_33 (mshrPCrdHits_31 = mshrs_15)
    cl2_ul = mod_uncov_l.get("CoupledL2", set())
    s7_cl2 = []
    prev_pcrd31 = False
    for lno, entry in mod_lines.get("MODULE: CoupledL2", []):
        if lno not in cl2_ul:
            prev_pcrd31 = False
            continue
        if "mshrPCrdHits_31" in entry:
            s7_cl2.append(entry)
            prev_pcrd31 = True
        elif prev_pcrd31 and re.search(r"w_\d+\s*<=\s*\(w_\d+\s*\+\s*64'b1\)", entry):
            s7_cl2.append(entry)
            prev_pcrd31 = False
        else:
            prev_pcrd31 = False
    stats["S7_CoupledL2_pcrd31_line"] = len(s7_cl2)
    structural.append((
        "MODULE: CoupledL2",
        "S7 [Structural]: CoupledL2.scala:636-660 mshrPCrdQuerys(31) maps to mshrs_15 (16 MMIO + 16 MSHRs); Snoop-only mshrs_15 never sends TXREQ or queries pCrd.",
        s7_cl2,
    ))

    # refillBuf slot 15 lines & conds
    rb_inst = "tltest_vcs_tb.dut.l2_nodes.slices_0.refillBuf"
    rb_scope = f"INSTANCE: {rb_inst}"
    rb_ul = inst_uncov_l.get(rb_inst, set())
    s7_rb_lines = [
        entry
        for lno, entry in inst_lines.get(rb_scope, [])
        if lno in rb_ul and ("buffer_15_0" in entry or "buffer_15_1" in entry)
    ]
    rb_uc = inst_uncov_c.get(rb_inst, set())
    # Identify the slot-15 write select wire names dynamically from the uncovered conds on refillBuf
    s7_rb_conds = []
    for lno, entry in inst_conds.get(rb_scope, []):
        expr, vec = cond_vector_info(entry)
        if not expr or vec != "1":
            continue
        if cond_matches_uncov(lno, vec, expr, rb_uc) and (
            "io_w_0_bits_beatMask" in expr
            or "io_w_0_bits_data_data" in expr
            or "io_w_1_bits_data_data" in expr
        ):
            s7_rb_conds.append(entry)
    stats["S7_refillBuf_slot15_line"] = len(s7_rb_lines)
    stats["S7_refillBuf_slot15_cond"] = len(s7_rb_conds)
    structural.append((
        rb_scope,
        "S7 [Structural]: Slice.scala:191-195 all three refillBuf writers (RXDAT, SinkC.NewDataNestC, MainPipe.PutBuffer) target Channel-A MSHRs only; slot 15 (mshrs_15) is never written.",
        s7_rb_lines + s7_rb_conds,
    ))

    # RequestBuffer dupMask_15
    s7_reqbuf = []
    for lno, entry in mod_conds.get("MODULE: RequestBuffer", []):
        expr, vec = cond_vector_info(entry)
        if expr and vec == "1" and expr.startswith("(dupMask_15 ?"):
            s7_reqbuf.append(entry)
    stats["S7_RequestBuffer_dupMask15_cond"] = len(s7_reqbuf)
    structural.append((
        "MODULE: RequestBuffer",
        "S7 [Structural]: RequestBuffer.scala:191-201 dupMask_15 requires mshrs_15.isAcqOrPrefetch, which is permanently 0 for Snoop-only mshrs_15.",
        s7_reqbuf,
    ))

    # ------------------------------------------------------------------
    # S8: mshrs_14 Prefetch / aMergeTask throttled
    # ------------------------------------------------------------------
    m14_inst = "tltest_vcs_tb.dut.l2_nodes.slices_0.mshrCtl.mshrs_14"
    m14_scope = f"INSTANCE: {m14_inst}"
    m14_ul = inst_uncov_l.get(m14_inst, set()) - mshr_mod_ul
    s8_lines = [
        entry
        for lno, entry in inst_lines.get(m14_scope, [])
        if lno in m14_ul and "mp_grant_task_merge_task_" in entry
    ]
    m14_uc = inst_uncov_c.get(m14_inst, set())
    s8_conds = []
    for lno, entry in inst_conds.get(m14_scope, []):
        expr, vec = cond_vector_info(entry)
        if not expr:
            continue
        if cond_matches_uncov(lno, vec, expr, m14_uc) and (
            (vec == "1" and any(expr.startswith(f"((req_reqSource == {lit}) ?") for lit in ("5'h0a", "5'h0b", "5'h0c", "5'h0e")))
            or (vec == "0" and "mp_grant_task_merge_task_opcode" in expr)
        ):
            s8_conds.append(entry)
    stats["S8_mshrs14_prefetch_line"] = len(s8_lines)
    stats["S8_mshrs14_prefetch_cond"] = len(s8_conds)
    structural.append((
        m14_scope,
        "S8 [Structural]: RequestBuffer.scala:180-182 pfThrottleByMSHR=RegNext(count>=13) blocks Hint prefetches; with 1-req/cycle pipe entrance at most 1 prefetch can enter mshrs_13 during the 1-cycle RegNext window, never mshrs_14.",
        s8_lines + s8_conds,
    ))

    # ------------------------------------------------------------------
    # C2: Directory req_s3_cmoAll (enableL2Flush=false)
    # ------------------------------------------------------------------
    c2_dir = []
    for lno, entry in mod_conds.get("MODULE: Directory", []):
        expr, vec = cond_vector_info(entry)
        if expr and vec == "1" and expr.startswith("(req_s3_cmoAll ?"):
            c2_dir.append(entry)
    stats["C2_Directory_cmoAll_cond"] = len(c2_dir)
    config_disabled.append((
        "MODULE: Directory",
        "C2 [Config-Disabled]: TestTopMatrixL2SN.scala:352 / L2Param.scala:120 compiles with enableL2Flush=false; req_s3_cmoAll is tied to 0.",
        c2_dir,
    ))

    # ------------------------------------------------------------------
    # C3 (continued): Queue1_PrefetchResp & Queue10_GrantBuffer_Anon (pftRespQueue)
    # ------------------------------------------------------------------
    c3_q1 = [
        entry
        for lno, entry in mod_lines.get("MODULE: Queue1_PrefetchResp", [])
        if lno in mod_uncov_l.get("Queue1_PrefetchResp", set()) and "maybe_full" in entry
    ]
    stats["C3_Queue1_PrefetchResp_line"] = len(c3_q1)
    config_disabled.append((
        "MODULE: Queue1_PrefetchResp",
        "C3 [Config-Disabled]: PrefetchResp pipeline is only enqueued when fromL2pft=req.needAck (BOP/PBOP only; Prefetcher.scala:130). Not reachable with PrefetchReceiver-only config.",
        c3_q1,
    ))

    c3_pft_l = [
        entry
        for lno, entry in mod_lines.get("MODULE: Queue10_GrantBuffer_Anon", [])
        if lno in mod_uncov_l.get("Queue10_GrantBuffer_Anon", set())
        and any(k in entry for k in ("enq_ptr_value", "deq_ptr_value", "maybe_full"))
    ]
    c3_pft_c = []
    pft_uc = mod_uncov_c.get("Queue10_GrantBuffer_Anon", set())
    for lno, entry in mod_conds.get("MODULE: Queue10_GrantBuffer_Anon", []):
        expr, vec = cond_vector_info(entry)
        if expr and cond_matches_uncov(lno, vec, expr, pft_uc):
            c3_pft_c.append(entry)
    stats["C3_pftRespQueue_line"] = len(c3_pft_l)
    stats["C3_pftRespQueue_cond"] = len(c3_pft_c)
    config_disabled.append((
        "MODULE: Queue10_GrantBuffer_Anon",
        "C3 [Config-Disabled]: GrantBuffer.scala:275-290 pftRespQueue (flow=true) requires BOP/PBOP HintAck (needAck=true) AND resp.ready backpressure (PrefetchReceiver.scala:46 ties io.resp.ready:=true.B).",
        c3_pft_l + c3_pft_c,
    ))

    # ------------------------------------------------------------------
    # Toggle exclusions (l2sn_toggle.el) — pure signal-name rules, 0 line numbers
    # ------------------------------------------------------------------
    toggle_groups = []
    tgl_rule_counts = defaultdict(int)
    for modname in sorted(mod_uncov_t.keys()):
        sc = f"MODULE: {modname}"
        # Map base signal name -> exact declaration string from fullexclude_module.tgl
        decl_map = {}
        for _, entry in mod_tgls.get(sc, []):
            m = re.match(r'^Toggle\s+(\S+)\s+"([^"]+)"$', entry)
            if m:
                decl_map[m.group(1)] = m.group(2)

        by_rule = defaultdict(list)
        for sig_full, miss01, miss10 in mod_uncov_t[modname]:
            sm = re.match(r"^([^\[\s]+)(\[[^\]]+\])?$", sig_full)
            if not sm:
                continue
            base_sig = sm.group(1)
            sl = sm.group(2) or ""
            decl = decl_map.get(base_sig)
            if not decl:
                continue
            for rule_id, rule_desc, pred in TOGGLE_RULES:
                if pred(modname, base_sig, sl):
                    if miss01 and miss10:
                        line = f'Toggle {base_sig} {sl} "{decl}"' if sl else f'Toggle {base_sig} "{decl}"'
                        by_rule[(rule_id, rule_desc)].append(line)
                    elif miss01:
                        line = f'Toggle 0to1 {base_sig} {sl} "{decl}"' if sl else f'Toggle 0to1 {base_sig} "{decl}"'
                        by_rule[(rule_id, rule_desc)].append(line)
                    elif miss10:
                        line = f'Toggle 1to0 {base_sig} {sl} "{decl}"' if sl else f'Toggle 1to0 {base_sig} "{decl}"'
                        by_rule[(rule_id, rule_desc)].append(line)
                    tgl_rule_counts[rule_id] += 1
                    break
        for (rule_id, rule_desc), entries in sorted(by_rule.items()):
            toggle_groups.append((sc, f"{rule_id}: {rule_desc}", entries))

    # Write all 3 layered .el files + .list manifest
    write_grouped_el(
        out_dir / "l2sn_structural.el",
        "L2SN Structural Unreachable Coverage Exclusions (Line + Cond)",
        "Mathematically/structurally unreachable RTL paths independent of build options.",
        structural,
    )
    write_grouped_el(
        out_dir / "l2sn_config_disabled.el",
        "L2SN Config-Disabled Feature Coverage Exclusions (Line + Cond)",
        "Features disabled at TestTopMatrixL2SN elaboration (ECC=off, L2Flush=off, PrefetchReceiver-only).",
        config_disabled,
    )
    write_grouped_el(
        out_dir / "l2sn_toggle.el",
        "L2SN Audited Toggle Coverage Exclusions",
        "64-bit perf counters/timers, hardware/protocol constants, and tied-0/disabled sidebands.",
        toggle_groups,
    )

    manifest_rel = (
        "vcs/config/exclusions/l2sn_structural.el\n"
        "vcs/config/exclusions/l2sn_config_disabled.el\n"
        "vcs/config/exclusions/l2sn_toggle.el\n"
    )
    (out_dir / "l2sn_exclusions.list").write_text(manifest_rel, encoding="utf-8")

    print("=== Waiver Resolution Summary ===")
    for k, v in stats.items():
        print(f"  {k:40s}: {v}")
    for k, v in sorted(tgl_rule_counts.items()):
        print(f"  {k:40s}: {v} signal slices")
    return 0


if __name__ == "__main__":
    sys.exit(main())
