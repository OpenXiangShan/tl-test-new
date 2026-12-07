# L2SN VCS 覆盖率 Exclusion (`.el`) 说明与 RTL 证明依据

本文档说明 [vcs/config/exclusions/](../config/exclusions/) 下的 Synopsys VCS/URG Exclusion 清单、每条规则对应的 **RTL 不可达证明依据**，以及保证其在 **RTL 微小修改后仍可通用/安全复用** 的机制。

---

## 1. 文件清单与分层设计

为便于不同签核口径按需组合，排除项按性质拆分为三个独立 `.el` 文件和一个 `-elfilelist` 总清单：

| 文件 | 适用范围 | 说明 |
|---|---|---|
| [l2sn_structural.el](../config/exclusions/l2sn_structural.el) | Line + Cond | **严格结构不可达**：由 RTL 逻辑/数学不变量保证，与编译配置无关，任何配置均可安全加载。 |
| [l2sn_config_disabled.el](../config/exclusions/l2sn_config_disabled.el) | Line + Cond | **编译期关闭特性**：仅对应 `TestTopMatrixL2SN` 当前未开启的特性（ECC=off、L2Flush=off、仅 `PrefetchReceiver`）；开启对应特性时直接不加载即可。 |
| [l2sn_toggle.el](../config/exclusions/l2sn_toggle.el) | Toggle | **非功能/常量/未连接位**：64-bit 性能计数器高位、硬件常量端口、协议恒 0 字段及当前配置未连接侧带（纯信号名级，无行号）。 |
| [l2sn_exclusions.list](../config/exclusions/l2sn_exclusions.list) | 汇总清单 | 供 `urg -elfilelist` 一次性加载全部三层（路径相对仓库根目录）。 |

配套工具：
- [gen_coverage_exclusions.py](../scripts/gen_coverage_exclusions.py)：语义化 Waiver 解析与 `.el` 生成脚本。

---

## 2. 如何保证 RTL 微小修改后仍能通用？

在 Synopsys VCS/URG (`Q-2020.03-SP2`) 中，普通导出的 `.el` 文件会在 RTL 改动后因模块 `CHECKSUM`、行号和 Block/Condition ID 偏移而失效。本清单采用**三层抗漂移机制**：

1. **省略脆弱的 `CHECKSUM:` 头，启用 URG 签名匹配**
   - 经 `eda01` 上 `urg Q-2020.03-SP2` 实测验证：省略 `CHECKSUM:` 后，URG 会按对象级签名（`Block` 语句签名、`Condition` 表达式签名、`Toggle` 信号声明签名）自动匹配。
   - **效果**：在模块其他位置增删代码导致行号、模块校验和、甚至 Block/Condition ID 整体偏移时，只要被排除语句/表达式自身未改名，`.el` 文件**无需修改即可继续生效**；`l2sn_toggle.el` 与 `MODULE:` 级规则天然免疫任何行号变动。
2. **强制搭配 `urg -excl_strict` 作为安全护栏**
   - 加载 `.el` 时始终加 `-excl_strict`。一旦 RTL 修改让原本不可达的分支变成可达且被测试覆盖，URG 会立即报警并拒绝排除，杜绝“静默误屏蔽”。
3. **语义规则自动刷新（应对 firtool 匿名线重命名）**
   - 若 Chisel 改动导致 `firtool` 重命名匿名中间信号（如 `_GEN_48`、`_w_beatSel_T_60`、`w_15`），无需手工编辑 `.el`，只需对新 VDB 运行一次 [gen_coverage_exclusions.py](../scripts/gen_coverage_exclusions.py)，即可按语义规则（模块名 + 信号名模式 + 证明约束）在数秒内重新生成并校验全部 `.el` 文件。

---

## 3. 逐项 RTL 证明依据

### 3.1 结构不可达（`l2sn_structural.el`）

| 规则 ID | 作用范围 | 排除量 | RTL 源码证明依据 |
|---|---|---|---|
| **S1** | `MODULE: Arbiter3_CHIREQ` (`toTXREQ_arb`)、`MODULE: Arbiter3_TaskBundle` (`toTXRSP_arb`) | 48 Cond（26 + 22） | `TXREQ.scala:75` 硬连 `io.pipeReq.ready := true.B`、`TXRSP.scala:79` 硬连 `io.pipeRsp.ready := true.B`；`MainPipe.scala:685-686, 808-812` 中 `txreq_s3`/`txrsp_s3` 无 `data_unready` 阻塞，必在 S3 当拍 fire，故 `chnl_valid_s4` 对 `isTXREQ`/`isTXRSP` 恒 0，仲裁器输入 `io_in_1`(S4) 与 `io_in_0`(S5) 永不为 valid。 |
| **S2** | `MODULE: MSHR` | 27 Line × 16 = 432 Inst-Line | `MSHR.scala:79, 1072-1090, 1116-1140, 1291-1297, 1397-1444` 中多个独立 `when` 块更新 `dirResult.meta.state`，被 FIRRTL 展开为嵌套 `if-else` 笛卡尔积；其中 `nestedwb_match`/`nestedwb_hit_match`/`sinkC`（要求 `req_valid=1`）与 `io_alloc_valid`（仅分配空闲 MSHR，`req_valid=0`）互斥，`nestedwb_match`（要求 `w_replResp=1`）和 `nestedwb_hit_match`（要求 `hit=1`）与 `io_replResp_valid`（仅在 `w_replResp=0, hit=0` 时返回）互斥。 |
| **S3** | `MODULE: MSHR` | 1 Cond × 16 = 16 Inst-Cond | `MSHR.scala:1165-1199` / `RXDAT.scala:34`：CoupledL2 作为 RN-F 在 RXDAT 通道仅接收 `CompData` 或 `DataSepResp`；当 `rxdat.valid && !CompData` 时 `DataSepResp` 恒为真，第三分支不可达。 |
| **S4** | `MODULE: MSHR` | 2 Cond × 16 = 32 Inst-Cond | `MSHR.scala:745-754, 836-844`：TileLink `Grow` 参数合法值仅有 `0(NtoB)`、`1(NtoT)`、`2(BtoT)`；过滤 `1` 与 `2` 后 `param == 3'b0` 恒为真，`MuxLookup` 默认分支不可达（含 `req_param` 与 `merge_task_param` 两处）。 |
| **S5** | `MODULE: MSHR` | 1 Cond × 16 = 16 Inst-Cond | `MSHR.scala:542-550, 1116-1140`：`CBOClean` 发射 `mp_release` 前必先等待 L1 `ProbeAck(toB)`（或嵌套 `Release(TtoN)`），`SinkC` 处理逻辑已先将 `dirResult.meta.state` 从 `TRUNK(2)` 转为 `TIP(3)`，故 `mp_release` 中 `meta.state === TRUNK` 为防御性死分支。 |
| **S6** | `INSTANCE: ...mshrCtl.mshrs_15` | 42 Basic Blocks (57 Line) + 152 Cond | `MSHRCtl.scala:110-113, 161-162`：`a_mshrFull = pipeReqCount + mshrCount >= 15` 阻塞 Channel A 入口，且 `mshrSelector` 为低位优先编码器；MainPipe 按序推进，Channel A 在 S1 被放行时必满足 `pipeReqCount + mshrCount <= 14`，到达 S3 分配时至多 14 个 MSHR 有效，数学上 **`mshrs_15` 永远只能分配给 Channel B (Snoop)**，其全部 Channel A 路径不可达。 |
| **S7** | `MSHRCtl`、`CoupledL2`、`refillBuf`、`RequestBuffer` | 8 Line + 4 Cond | 由 S6（`mshrs_15` 仅服务 Snoop）直接推导的下游不可达链：<br>• `MSHRCtl.scala:166-169` / `MSHR.scala:276-281`：Snoop 永不发 `tasks.txreq` 或 `tasks.txrsp` (CompAck)，`w_15`/`w_31` 计数器（4 Line）不可达；<br>• `CoupledL2.scala:636-660`：`mshrPCrdQuerys(31)` 对应 `mshrs_15`，永不触发 TXREQ Retry，`w_33`（2 Line）不可达；<br>• `Slice.scala:191-195`：`refillBuf` 三个写口（`RXDAT`、`SinkC.NewDataNestC`、`MainPipe.PutBuffer`）均仅服务 Channel A，slot 15（2 Line + 3 Cond）不可达；<br>• `RequestBuffer.scala:191-201`：`dupMask_15` 要求 `mshrs_15.isAcqOrPrefetch=1`（1 Cond），不可达。 |
| **S8** | `INSTANCE: ...mshrCtl.mshrs_14` | 1 Basic Block (6 Line) + 5 Cond | `RequestBuffer.scala:180-182`：`pfThrottleByMSHR = RegNext(PopCount(pipeStatusVec ++ mshrInfo) >= 13)` 节流 Hint Prefetch；MainPipe 单入口每拍至多进 1 个请求，仅在 `count=12` 后的 1 拍 `RegNext` 延迟窗口允许 1 个 Prefetch 滑入 `mshrs_13`，无法进入 `mshrs_14`。 |

### 3.2 编译期关闭特性（`l2sn_config_disabled.el`）

| 规则 ID | 作用范围 | 排除量 | RTL 配置依据 |
|---|---|---|---|
| **C1** | `MODULE: MSHR` | 1 Cond × 16 = 16 Inst-Cond | `TestTopMatrixL2SN.scala:352` / `L2Param.scala:142` 默认 `enableTagECC = false`，`tagErr` 恒 0。 |
| **C2** | `MODULE: Directory` | 1 Cond | `TestTopMatrixL2SN.scala:352` / `L2Param.scala:120` 默认 `enableL2Flush = false`，`req_s3_cmoAll` 恒 0。 |
| **C3** | `MODULE: MSHR`、`Queue1_PrefetchResp`、`Queue10_GrantBuffer_Anon` | 4 Line + 88 Cond | `TestTopMatrixL2SN.scala:356-357` 仅实例化 `PrefetchReceiver`（未实例化 BOP/PBOP/TP/NL/MatrixPrefetcher），且 `Prefetcher.scala:344-349` 断言限制 `PrefetchReceiver` 仅允许 `SMS(0x0a)/Stream(0x0b)/Stride(0x0c)/Berti(0x0e)`：<br>• `MSHR` 中其余 5 种 `req_reqSource`（`0x08/0x09/0x0d/0x0f/0x16`）不可达（5×16 = 80 Cond）；<br>• `Prefetcher.scala:130` 仅 BOP/PBOP 置位 `needAck -> fromL2pft`，且 `PrefetchReceiver.scala:46` 硬连 `io.resp.ready := true.B`，故 `Queue1_PrefetchResp`（1 Line）与 `GrantBuffer.pftRespQueue`（3 Line + 8 Cond）不可达。 |

### 3.3 Toggle 排除（`l2sn_toggle.el`，纯信号名级）

| 规则 ID | 范围 | 证明依据 |
|---|---|---|
| **T1** | 64-bit 性能计数器、周期定时器与 `TopDownMonitor` 计数寄存器高位（599 signal slices） | `MSHR.{timer,acquire_ts,release_ts,validCnt}`、`MSHRCtl.{w_*,timers_*,hpm_timers_*}`、`CoupledL2.{w_*,grantCnt}`、`TopDownMonitor` 等 64-bit 计数器在有限仿真周期内高位物理不可翻转。 |
| **T2** | 硬件/拓扑常量与协议恒 0 字段（368 signal slices） | `MSHR.io_id` 与 `MMIOBridgeEntry.io_id`（实例编号常量）、64B 行对齐 `addr[5:0]`/`off[5:0]`、单 SAM (`AddressSet.everything -> 33`) 固定 `tgtID`、16 MSHR 窄位宽 `txreq_bits_txnID[11:4]`/`mshrId[7:4]`/`snpHitReleaseIdx[7:4]`、TileLink Channel B `data[255:3]`（Probe 无数据负载）、CHI RXDAT `be[31:0]`（读数据无 BE）。 |
| **T3** | 当前配置未连接或编译期关闭的侧带信号（1902 signal slices） | `TestTopMatrixL2SN` 绑 0 的 `vaddr`/`pc`/`tlb_req`、未启用 `MatrixPrefetch` 的 `matrixPrefetchTag`、非 Matrix 通道（`SinkC`/`RXSNP`/`SourceB`/`mshrs_15`）的 `ameIndex`、L2SN 绑 0 的 CHI 侧带（`qos`/`mpam`/`poison`/`tagOp`/`tu`/`rsvdc`/`cBusy`/`lpIDWithPadding`/`snoopMe`/`doNotGoToSD`/`ns`/`order`/`memAttr` 固定位）、以及关闭的 ECC/L2Flush/BOP 队列信号。 |

---

## 4. 实测效果（基线：`20261207T082419Z-7daee701`，113/113 passed）

在 `eda01` 上通过 `./vcs/scripts/run_vcs_remote.sh vcs-l2sn-coverage-suite`（自动附加 `urg -excl_strict`）实测（**0 条非法排除警告，0 条 Checksum 警告**）：

| 加载方案 | Line (Instance) | Cond (Instance) | Toggle (Instance) | Line / Cond (Module) |
|---|---:|---:|---:|---:|
| 无排除基线 | 95.53% (10838/11345) | 95.72% (8454/8832) | 74.76% (407266/544750) | 99.14% / 98.07% |
| 仅 `l2sn_structural.el` | **99.96%** | **98.77%** | 74.76% | 99.91% / 99.57% |
| `structural + config_disabled` | **100.00%** (10838/10838) | **100.00%** (8454/8454) | 74.76% | **100.00% / 100.00%** |
| 全部三层（默认 `l2sn_exclusions.list`） | **100.00%** (10838/10838) | **100.00%** (8454/8454) | **83.29%** (407266/488984) | **100.00% / 100.00%** |

---

## 5. 使用与刷新流程

### 5.1 通过套件一键自动生成（默认已接入 `vcs-l2sn-coverage-suite`）

运行 `./vcs/scripts/run_vcs_remote.sh vcs-l2sn-coverage-suite` 时，默认会设置 `L2SN_EXCLUSIONS=vcs/config/exclusions/l2sn_exclusions.list`，在合并阶段自动输出**双口径**报告（不破坏原始分母校验，且不影响 `openLLC` 的 `vcs-coverage-suite`）：
- 原始报告：`coverage/report_merged/dashboard.html`（`summary.json` 的 `coverage` 字段）
- 排除后报告：`coverage/report_merged_excluded/dashboard.html`（`summary.json` 的 `coverage_excluded` 字段，`summary.md` 的 `## Merged coverage (with exclusions)` 节）
- 同时自动启用 `-excl_strict`，并将 `merge.log` 中的任何 exclusion 告警汇总到 `summary.json` / `summary.md`。

按需切换或关闭排除清单：

```bash
# 仅启用 Line/Cond（不含 Toggle）
./vcs/scripts/run_vcs_remote.sh vcs-l2sn-coverage-suite \
  L2SN_EXCLUSIONS="vcs/config/exclusions/l2sn_structural.el vcs/config/exclusions/l2sn_config_disabled.el"

# 关闭排除，只出原始报告
./vcs/scripts/run_vcs_remote.sh vcs-l2sn-coverage-suite L2SN_EXCLUSIONS=
```

### 5.2 手动对单个/已有 VDB 应用 URG 排除（在 `tl-test-new` 根目录运行）

```bash
# 仅加载结构不可达 + 配置关闭项（推荐用于 Line/Cond 签核）
urg -full64 -dir <vdb_dir> -metric line+cond+tgl \
  -elfile vcs/config/exclusions/l2sn_structural.el \
  -elfile vcs/config/exclusions/l2sn_config_disabled.el \
  -excl_strict -report <out_dir>

# 一次性加载全部三层（含 Toggle）
urg -full64 -dir <vdb_dir> -metric line+cond+tgl \
  -elfilelist vcs/config/exclusions/l2sn_exclusions.list \
  -excl_strict -report <out_dir>
```

### 5.3 RTL 改动后的刷新步骤

1. **微小 RTL 修改**：直接按 5.1 加载现有 `.el` 并加 `-excl_strict`。只要无告警且分数符合预期，无需重新生成。
2. **若 Chisel 改动导致 `firtool` 重命名 `_GEN_*`/`w_*` 或新增/删减信号**：
   ```bash
   # 在 eda01 上导出新 VDB 的全量模板
   urg -full64 -dir <merged.vdb> -metric line+cond+tgl \
     -dump full_exclusions line+cond+tgl -report /tmp/el_dump_rpt

   # 重新按语义规则解析并覆盖 vcs/config/exclusions/
   python3 vcs/scripts/gen_coverage_exclusions.py \
     --dump-dir <dump_cwd> \
     --report-dir <suite_dir>/coverage/report_merged \
     --out-dir vcs/config/exclusions

   # 用 -excl_strict 校验 0 告警
   urg -full64 -dir <merged.vdb> -metric line+cond+tgl \
     -elfilelist vcs/config/exclusions/l2sn_exclusions.list \
     -excl_strict -format text -report /tmp/el_verify_rpt
   ```
