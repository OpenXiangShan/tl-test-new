# L2SN 验证参考说明

L2SN 模式将 CoupledL2 下游从 openLLC (L3) 替换为轻量级 CHI SN C++ 模型（`ChiSnCore`），拓扑为：

```text
L1D / Matrix  ──►  CoupledL2  ──►  ChiSnCore (DPI)  ──►  TLSequencer::MemoryAgent
```

该模式用于剥离 L3 干扰、聚焦验证 CoupledL2 本身，直接复用标准套件执行器、`vcs/suites/full.json` 及原有 INI 配置，且通过独立的 `build_vcs/l2sn/` 缓存与 openLLC 模式互不干扰。

---

## 快速开始

以下命令均在项目根目录执行，通过 `run_vcs_remote.sh` 在 `eda01` 上完成编译与仿真（请勿在本地编译，ABI 与 `eda01` 不兼容）。

### 1. 准备环境（首次或更新 RTL / C++ 源码后）

```bash
vcs/scripts/run_vcs_remote.sh vcs-l2sn-setup
```

该目标会自动在 `eda01` 上依次完成：
1. 生成单核单 bank 的 L2SN RTL 到 `dut/XSCache/build/l2sn`；
2. 构建 `libtltest_dpi.so`（含 `MemoryReadByte` / `MemoryWriteByte` 共享内存接口）；
3. 构建 `build_vcs/dpi/libchisn_dpi.so`；
4. 清理旧的 `build_vcs/l2sn` 缓存（不影响 openLLC 缓存）。

> **注意**：不要运行 `vcs-setup`，那是 openLLC 模式的准备入口，会清空整个 `build_vcs/` 且不会生成 L2SN RTL 和 `libchisn_dpi.so`。

### 2. 运行回归

```bash
# 运行 full.json 全部 50 项（含 3 项 L2SN 主动 Snoop 用例，默认 8 路并行）
vcs/scripts/run_vcs_remote.sh vcs-l2sn-coverage-suite

# 调整并行度，或在修改 RTL / testbench / DPI 后强制重编 simv
vcs/scripts/run_vcs_remote.sh vcs-l2sn-coverage-suite L2SN_REBUILD=1 SUITE_JOBS=4
```

### 3. 产物与日志路径

| 内容 | 路径 |
|---|---|
| L2SN RTL | `dut/XSCache/build/l2sn` |
| CHI SN DPI 库 | `build_vcs/dpi/libchisn_dpi.so` |
| L2SN VCS 缓存 | `build_vcs/l2sn/` |
| 套件汇总与覆盖率 | `build_vcs/suites/full/<时间戳>/summary.md`、`coverage/report_merged/dashboard.html` |

---

## `ChiSnCore` 能力与验证边界

### 已支持范围

- **缓存读写**：64B Cache Line 读写及奇偶校验（`dataCheck = oddparity`），同 64B 行写后读（RAW）自动等待更早写事务收齐 DAT 后再取快照。
- **小粒度 MMIO**：支持自然对齐的 1/2/4/8/16/32/64B `ReadNoSnp`、`WriteNoSnpPtl`（含稀疏 BE）；`ReadNoSnp` 返回 `ReadReceipt` 后发射 `CompData`，不要求 `CompAck`。
- **写响应与并发**：支持分离式（`DBIDResp → DAT → Comp`）与合并式（`CompDBIDResp`）写流程、DBID 池背压与回收、以及 `TxnID` 生命周期检查。
- **无数据请求与 `Resp` 状态**：支持 `MakeUnique`（`UC`）、`Evict` / CMO（`I`）；`ReadUnique` 返回 `UC`，`ReadNoSnp` 返回 `I`，其余缓存读返回 `SC`。
- **共享内存后端**：通过 `MemoryReadByte` / `MemoryWriteByte` 直接读写 `TLSequencer::MemoryAgent` port 0，与 CAgent / scoreboard 共享同一份底层内存。
- **主动 Snoop 注入**：支持通过 `+chisnp=<schedule>`（或套件中的 `chisnp` 字段）按模型周期定向注入 8 种非 Fwd/Stash/Query 的 `RXSNP` 请求，自动校验 `SnpResp` / `SnpRespData`（含奇偶校验与脏行写回 `MemoryAgent`）。

### 已知边界

- **Snoop 注入范围**：仅支持非 Fwd/Stash/Query 的定向调度注入，不模拟完整多核目录协议；涉及跨核 DCT/Fwd 或真实 L3 交互的场景仍需使用 openLLC 模式。
- **不走 AXI 通道**：INI 中的 AXI 读写延迟不控制 SN 响应时序；如需调整 SN 响应延迟，可通过环境变量 `TLTEST_CHISN_LATENCY` 设置。
- **固定拓扑**：[vcs_tb_l2sn.sv](../tb/vcs_tb_l2sn.sv) 固定对接单核、单 bank 的 `TestTopMatrixL2SN`，Matrix prefetch 默认关闭。
- **Trace 统计说明**：现有 Trace summary 的 `R/W/E` 计数不含 MMIO 请求，纯 MMIO 用例显示 `0/0/0` 属正常现象，其正确性由 `MMIOAgent` 与 fence drain 校验保证。
