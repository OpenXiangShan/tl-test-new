# VCS trace 仿真（远程）

在其他主机通过 ssh 驱动 eda01，所有命令统一走 `vcs/scripts/run_vcs_remote.sh <make 目标>`。

## 前提

`ssh eda01` 免密可用，且两边共用同一份仓库（NFS）。主机名可用 `TLTEST_EDA_HOST` 覆盖。

## 两种仿真模式速查

| 模式 | 拓扑 | 首次准备 | 运行全量 47 项套件 |
|---|---|---|---|
| **openLLC**（默认） | `L1D/Matrix → CoupledL2 → openLLC → AXI` | `vcs/scripts/run_vcs_remote.sh vcs-setup` | `vcs/scripts/run_vcs_remote.sh vcs-coverage-suite` |
| **L2SN** | `L1D/Matrix → CoupledL2 → ChiSnCore` | `vcs/scripts/run_vcs_remote.sh vcs-l2sn-setup` | `vcs/scripts/run_vcs_remote.sh vcs-l2sn-coverage-suite` |

## 首次准备（openLLC 模式，只做一次）

```bash
vcs/scripts/run_vcs_remote.sh vcs-setup
```

在 eda01 上生成 RTL、`main/build/tltest.ini` 和 DPI 库，并清掉旧的 `build_vcs`。

## 跑 trace

```bash
vcs/scripts/run_vcs_remote.sh vcs-run
```

输出同时打印到终端并写入 `run/vcs_run/simv.log`。成功标志：`tl-test subsystem FINISHED`。

## 覆盖率

```bash
vcs/scripts/run_vcs_remote.sh vcs-coverage TRACE=matrix-trace-64sets
vcs/scripts/run_vcs_remote.sh vcs-coverage-merge
```

报告在 `build_vcs/coverage/reports/`。

## 说明

- 任何 make 目标都可这样跑：`vcs/scripts/run_vcs_remote.sh <目标> [VAR=value ...]`
- `TLTEST_*` 变量自动转发；退出码原样返回
- 不要在本地编译，产物 ABI 与 eda01 不兼容
- 换 trace 见 [README.md](README.md)（它的「环境」一节只在 eda01 本机需要）

## 批量执行 trace / INI 清单

```bash
python3 vcs/scripts/run_coverage_suite.py vcs/suites/full.json
# 或者通过远端 make 入口启动整个套件：
vcs/scripts/run_vcs_remote.sh vcs-coverage-suite SUITE=vcs/suites/full.json
```

每项显式选择自己的 trace 和 INI；日志、背压参数、失败原因和覆盖率汇总保存在独立的
`build_vcs/suites/` 目录。详见 [测试套件说明](docs/COVERAGE_SUITES.md)。

套件默认 8 路并行。Python 入口使用 `--jobs N` / `-j N`；远端 make 入口使用：

```bash
vcs/scripts/run_vcs_remote.sh vcs-coverage-suite SUITE_JOBS=4
```

## L2SN 回归

L2SN 模式将 CoupledL2 下游从 openLLC (L3) 替换为轻量级 CHI SN C++ 模型（`ChiSnCore`，拓扑为 `L1D/Matrix → CoupledL2 → ChiSnCore`），用于剥离 L3 干扰、聚焦验证 CoupledL2 本身，同时复用 `full.json` 套件和同一套内存校验。

首次运行（或更新 XSCache / `main/` / `vcs/chi_sn/` 后），先准备 L2SN 环境：

```bash
vcs/scripts/run_vcs_remote.sh vcs-l2sn-setup
```

然后运行全量回归：

```bash
vcs/scripts/run_vcs_remote.sh vcs-l2sn-coverage-suite
```

默认读取 `vcs/suites/full.json`，并行度仍可通过 `SUITE_JOBS=4` 调整。修改了 L2SN RTL 或
testbench 后，可用 `L2SN_REBUILD=1` 强制重编 simv：

```bash
vcs/scripts/run_vcs_remote.sh vcs-l2sn-coverage-suite L2SN_REBUILD=1 SUITE_JOBS=4
```

详细构建与验证边界见 [L2SN 验证参考说明](docs/L2SN.md)。
