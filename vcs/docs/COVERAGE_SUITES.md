# VCS 覆盖率测试套件

套件文件列举每次运行的名称、trace 和 INI。按清单顺序汇总实际配置、背压参数及检查结果，最后合并本次通过项的 VDB。

## 一键运行

在 `tl-test-new` 目录执行：

```bash
vcs/scripts/run_vcs_remote.sh vcs-l2sn-coverage-suite
# openLLC 模式：
vcs/scripts/run_vcs_remote.sh vcs-coverage-suite
```

并行度通过 `--jobs`（缩写 `-j`）设置：

```bash
python3 vcs/scripts/run_coverage_suite.py             # 默认最多 128 项并发
python3 vcs/scripts/run_coverage_suite.py --jobs 4    # 最多 4 项并发
python3 vcs/scripts/run_coverage_suite.py -j 1        # 串行运行
```

该值限制同时执行的任务数量，各任务的仿真和报告阶段都包含在内。

不指定文件时默认读取 `vcs/suites/full.json`。客户端通过 `vcs/scripts/run_vcs_remote.sh` 将整个 suite 放到 eda01 执行。沿用 `vcs/README_REMOTE.md` 中准备好的环境和 DPI 库，复用现有 VCS 编译缓存；首次缺少 simv 时自动编译。

也可以从远端入口发起整套任务：

```bash
vcs/scripts/run_vcs_remote.sh vcs-coverage-suite SUITE=vcs/suites/full.json
```

远端 make 入口通过 `SUITE_JOBS` 设置并行度，默认为 128：

```bash
vcs/scripts/run_vcs_remote.sh vcs-coverage-suite SUITE_JOBS=4
```

L2SN 模式复用同一份 `full.json` 与执行器，只需改用 `vcs-l2sn-coverage-suite`（准备与运行见 [L2SN 验证参考说明](L2SN.md)）。


预检清单、查看每条 trace 的实际背压参数：

```bash
python3 vcs/scripts/run_coverage_suite.py vcs/suites/full.json --dry-run
```

预检会一次性检查所有文件、运行名唯一性、INI 的 TRACE 开关与背压参数，不启动仿真。

## 套件清单

- `vcs/suites/full.json`：统一全集，包含通用 TRACE、FUZZ 以及标记 `l2sn_only` 的 L2SN 专属用例（openLLC 模式自动跳过 `l2sn_only` 项，L2SN 模式运行全部项）。
- `vcs/suites/smoke.json`：短测试，用于快速检查执行器和环境。

日常执行和增补任务统一维护 `full.json`。相同操作序列共用 trace，通过不同 INI 保留延迟、seed 和背压等场景差异；有效输入相同的任务只保留一项。FUZZ 项保留各自的 seed、内存配置和 300000 的 maximum_cycle。全集只依赖仓库中的源输入。

配置可在不同 trace 间复用。例如，`configs/coverage/cache-trace.tltest.ini` 用于缓存与 Matrix 基线，`configs/tltest-mmio.tltest.ini` 用于 MMIO 读写基线。清单中的 `trace` 会覆盖 INI 的默认路径。单独运行时也应显式配对，例如：

```bash
vcs/scripts/run_vcs_remote.sh vcs-coverage-case NAME=mmio-write \
  INI=configs/tltest-mmio.tltest.ini TRACE_FILE=traces/mmio-write.ops
```

JSON 格式示例，所有 trace/INI 相对路径均以项目根目录为基准：

```json
{
  "version": 1,
  "name": "grant-check",
  "defaults": {
    "timeout_seconds": 300,
    "run_args": ["+vcd_start=0", "+vcd_stop=0"]
  },
  "jobs": [
    {
      "name": "hit-normal",
      "trace": "traces/directed3-hit-grant-observe.ops",
      "ini": "configs/directed3-base.tltest.ini"
    },
    {
      "name": "hit-stalled",
      "trace": "traces/directed3-hit-grant-observe.ops",
      "ini": "configs/directed3-d-backpressure.tltest.ini",
      "timeout_seconds": 600,
      "run_args": ["+vcd_start=0", "+vcd_stop=20000"]
    }
  ]
}
```

`name` 是运行标识。同一 trace 可以出现多次，只要运行名不同。每项可以覆盖默认的超时和 plusargs；`run_args` 按整组替换，不与默认参数拼接。

`mode` 默认是 `trace`。TRACE 项的 INI 必须启用 `[tltest.fuzzer] trace.enable = 1` 并包含 `trace.filepath`。执行器将清单中的 trace 绝对路径写入本次 INI 副本，原始输入保持原样。

FUZZ 项显式填写 `"mode": "fuzz"`，只指定 INI，不填写 trace；INI 中 trace.enable 必须关闭或省略。例如：

```json
{
  "name": "random-seed-1000",
  "mode": "fuzz",
  "ini": "configs/coverage/random-seed-1000.tltest.ini"
}
```

套件 INI 的每个 section 和各 section 内的 key 必须唯一，重复定义会在预检时报告文件名和行号并退出。

## 输出与覆盖率范围

默认每次创建一个新目录：

```text
build_vcs/suites/<套件名>/<UTC时间>-<唯一标识>/
  suite.json                         # 展开后的任务、输入文件 SHA256
  summary.json                       # 结构化结果、实际背压设置、覆盖率
  summary.md                         # 各项结果和合并覆盖率表
  launch/<运行名>.log                # 后端启动、仿真与 URG 输出
  launch/merge.log
  run/vcs_run_<运行名>/
    tltest.ini                       # 实际使用的配置
    simv.log
  coverage/vdb/<运行名>.vdb
  coverage/reports/<运行名>/          # 各项精简文本摘要与 session.xml（设 TLTEST_VCS_CASE_REPORT_MODE=full 可输出完整 HTML）
  coverage/quarantine/               # 失败或无效项的 VDB
  coverage/merged.vdb                # 启用排除时缓存的合并 VDB
  coverage/report_merged/            # 本套件通过项的原始合并报告
  coverage/report_merged_excluded/   # 启用 TLTEST_VCS_EXCLUSIONS 时的排除后合并报告
```

`vcs-l2sn-coverage-suite` 默认启用 `L2SN_EXCLUSIONS=vcs/config/exclusions/l2sn_exclusions.list`（导出为 `TLTEST_VCS_EXCLUSIONS`），在保留原始 `report_merged` 及原有分母/并集校验的基础上，自动以 `-excl_strict` 生成 `report_merged_excluded` 并在 `summary.md`/`summary.json` 中双口径展示（详见 [EXCLUSIONS.md](EXCLUSIONS.md)）。可通过 `L2SN_EXCLUSIONS=` 关闭或替换为自定义 `.el`/`.list` 文件；`vcs-coverage-suite`（openLLC 模式）不受影响。

可以指定新输出目录：

```bash
python3 vcs/scripts/run_coverage_suite.py vcs/suites/full.json \
  --output build_vcs/suites/my-full-run
```

已有目录会被拒绝覆盖。执行中逐项原子更新汇总文件，保存已完成项的信息。套件输出与原有 `build_vcs/coverage/vdb`、历史报告和原运行日志隔离；编译缓存仍复用 `build_vcs/coverage/simv`。

**合并覆盖率包含本次套件通过的所有任务。** 全集包含基线、定向测试和背压回归，执行时从源输入重新仿真并合并，不依赖历史 VDB。汇总同时给出各项及合并后的 Line、Condition、Toggle 已覆盖数、总数与百分比。

## 完成检查与失败处理

每项必须满足：

- 后端正常退出、仿真达到 `tl-test subsystem FINISHED`，没有 Fatal/断言失败/数据不匹配。
- TRACE 项的读、写、逐出实际收发计数相等，pending_entries 为 0。FUZZ 项按现有 fuzzer 的 FINISHED 验收（到达 maximum_cycle 后结束，不能把它表述为所有在途事务已排空）。
- 输入 trace（TRACE 项）、有效 INI、SHA256 与清单对应；覆盖率报告包含全部三个指标，统计分母一致。

失败项会记录原因、隔离 VDB，并继续后续任务。模拟器超时在 EDA 主机上生效，先 TERM、10 秒后仍未退出则强制结束；外层另留 180 秒用于 启动、编译和报告生成。每个本机 launcher 使用独立进程组；外层超时时先向该组发送 TERM，最多等待 10 秒，再 KILL 残留进程。即使 launcher 先退出，也会清理其进程组内的后代，完成后才释放该任务的并发名额。

合并只使用通过项，检查输入集合及覆盖率分母，并确认合并后的已覆盖数满足集合并集的上下界。汇总记录 simulator、DPI 库、TB 和 coverage hierarchy 的 SHA256，检查套件期间这些构建输入没有变化。

全部任务和合并通过时退出 0；存在失败任务或合并失败时退出 1；清单/路径等预检错误退出 2。没有通过项时跳过合并。

所有任务开始前先执行一次 `coverage-prepare`，复用或构建共享 simv/template 缓存；缓存准备使用文件锁，完成后才启动并行任务。每个任务使用独立的 INI、仿真日志、VDB 和报告目录，URG 也使用独立临时 launcher。汇总由主线程统一原子写入，等全部任务结束后才进行最终合并。

修改 RTL/TB 后，首次执行可设置 `TLTEST_VCS_REBUILD=1`；强制重编只发生在准备阶段，各 worker 禁止强制重编。准备失败时不启动任何仿真，保留 `launch/prepare.log` 并将套件标记失败。修改 C++ agent 后需先重建 DPI 库，和原有单项命令一致。
