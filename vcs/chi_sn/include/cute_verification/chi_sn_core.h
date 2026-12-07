#pragma once

#include <array>
#include <cstdint>
#include <deque>
#include <functional>
#include <map>
#include <string>
#include <vector>

namespace cute {
namespace verification {

// CHI opcodes used on the L2 downstream (SN-facing) link.
// Values mirror XSAICache xscache/chi/Opcode.scala (Issue Eb encodings).
// The SN side classifies requests into read-like (CompData back) and
// write-like (DBIDResp -> data -> Comp) groups; cacheable variants such as
// ReadNotSharedDirty/WriteBack* behave identically from the SN's viewpoint.
enum ChiReqOpcode : uint32_t {
  kChiReadShared = 0x01,
  kChiReadClean = 0x02,
  kChiReadOnce = 0x03,
  kChiReadNoSnp = 0x04,
  kChiPcrdReturn = 0x05,
  kChiReadUnique = 0x07,
  kChiCleanShared = 0x08,
  kChiCleanInvalid = 0x09,
  kChiMakeInvalid = 0x0A,
  kChiMakeUnique = 0x0C,
  kChiEvict = 0x0D,
  kChiReadNotSharedDirty = 0x26,
  kChiWriteEvictFull = 0x15,
  kChiWriteCleanFull = 0x17,
  kChiWriteUniquePtl = 0x18,
  kChiWriteUniqueFull = 0x19,
  kChiWriteBackPtl = 0x1A,
  kChiWriteBackFull = 0x1B,
  kChiWriteNoSnpPtl = 0x1C,
  kChiWriteNoSnpFull = 0x1D,
  kChiWriteEvictOrEvict = 0x42,
};

enum ChiRspOpcode : uint32_t {
  kChiSnpResp = 0x1,
  kChiCompAck = 0x2,
  kChiRetryAck = 0x3,
  kChiPCrdGrant = 0x7,
  kChiComp = 0x4,
  kChiCompDbidResp = 0x5,
  kChiDbidResp = 0x6,
  kChiReadReceipt = 0x8,
  kChiSnpRespFwded = 0x9,
  kChiRespSepData = 0xB,
};

enum ChiDatOpcode : uint32_t {
  kChiSnpRespData = 0x1,
  kChiCopyBackWrData = 0x2,
  kChiCompData = 0x4,
  kChiSnpRespDataPtl = 0x5,
  kChiSnpRespDataFwded = 0x6,
  kChiDataSepResp = 0xB,
};

// RXSNP opcodes the SN model may inject (values mirror Opcode.scala).
// Non-Fwd and Fwd (DCT) variants are supported; Stash/Query are not issued.
enum ChiSnpOpcode : uint32_t {
  kChiSnpShared = 0x01,
  kChiSnpClean = 0x02,
  kChiSnpOnce = 0x03,
  kChiSnpNotSharedDirty = 0x04,
  kChiSnpUnique = 0x07,
  kChiSnpCleanShared = 0x08,
  kChiSnpCleanInvalid = 0x09,
  kChiSnpMakeInvalid = 0x0A,
  kChiSnpSharedFwd = 0x11,
  kChiSnpCleanFwd = 0x12,
  kChiSnpOnceFwd = 0x13,
  kChiSnpNotSharedDirtyFwd = 0x14,
  kChiSnpPreferUniqueFwd = 0x16,
  kChiSnpUniqueFwd = 0x17,
};

// CHI coherence response states (xscache.chi.CHICohStates).
enum ChiResp : uint32_t {
  kChiRespI = 0x0,
  kChiRespSC = 0x1,
  kChiRespUC = 0x2,
};

// DAT flit geometry for this DUT: 256-bit data flits carrying a 64-byte
// cache line as two beats (dataID 0 = first 32B, dataID 1 = second 32B).
constexpr size_t kChiDataBytes = 32;
constexpr size_t kChiLineBytes = 64;

// Snoop txnIDs are allocated from the upper half of the 12-bit space;
// allocate_snoop_txn skips any in-flight REQ/snoop txnID (including MMIO
// requests in 0x800+).
constexpr uint32_t kSnpTxnBase = 0x800;
constexpr uint32_t kSnpTxnCount = 0x800;

struct ChiReq {
  uint32_t opcode = 0;
  uint32_t txn_id = 0;
  bool allow_retry = true;
  uint32_t pcrd_type = 0;
  uint32_t size = 0;  // log2(bytes transferred)
  uint64_t addr = 0;
};

// Encoding from xscache/chi/Message.scala.
constexpr uint32_t kChiNDERR = 3;

struct ChiRsp {
  uint32_t resp_err = 0;
  uint32_t opcode = 0;
  uint32_t txn_id = 0;
  uint32_t db_id = 0;
  uint32_t src_id = 0;
  uint32_t pcrd_type = 0;
  uint32_t resp = kChiRespI;  // CHIRSP resp field (coherent state + PassDirty, 3 bits)
  bool trace_tag = false;
};

struct ChiDat {
  uint32_t opcode = 0;
  uint32_t txn_id = 0;
  uint32_t src_id = 0;
  uint32_t home_nid = 0;
  uint32_t db_id = 0;
  uint32_t data_id = 0;  // 0/1: which 32B half of the 64B line
  uint32_t be = 0;       // byte enable, bit i covers data[i]
  uint32_t data_check = 0;  // odd parity per byte, bit i covers data[i]
  uint32_t resp = kChiRespI;  // CHIDAT resp field (CompData / SnpRespData)
  bool trace_tag = false;
  std::array<uint8_t, kChiDataBytes> data{};
};

// RXSNP flit. addr is the full line address; the wire carries addr >> 3
// (coupledL2 RXSNP rebuilds it with Cat(snp.addr, 0.U(3.W))).
struct ChiSnp {
  uint32_t opcode = 0;
  uint32_t txn_id = 0;
  uint64_t addr = 0;
  uint32_t src_id = 0;
  uint32_t fwd_nid = 0;
  uint32_t fwd_txn_id = 0;
  bool ret_to_src = false;
  bool trace_tag = false;
};

// Cycle-driven functional model of the CHI Subordinate Node (the memory
// side) for the NoSnoop subset the CUTE L2 issues downstream. Pure logic:
// no Verilator dependency, so it can be unit-tested standalone and later
// bound to DUT ports by a thin signal-mapping layer.
//
// Per-cycle usage:
//   observe:  on_req_fire() / on_dat_fire() / on_rsp_fire() on TX handshakes
//   drive:    rsp_out()/dat_out() (+valid) to the RX channels,
//             rsp_out_consume()/dat_out_consume() on RX handshakes
//   then:     tick()
class ChiSnCore {
 public:
  explicit ChiSnCore(uint64_t response_latency = 4);

  // Optional external backing; standalone tests use the sparse memory below.
  void set_memory_backend(std::function<uint8_t(uint64_t)> read_byte,
                          std::function<void(uint64_t, uint8_t)> write_byte);
  // Optional callback invoked when SnpMakeInvalid discards a cached line
  // without writeback, so an external scoreboard can fall back to memory.
  void set_invalidate_callback(std::function<void(uint64_t)> on_invalidate);

  // Backdoor memory access used for memory_init and memory_expect.
  void load(uint64_t address, const std::vector<uint8_t>& bytes);
  std::vector<uint8_t> read(uint64_t address, size_t size) const;

  // TX side (DUT -> SN).
  void on_req_fire(const ChiReq& req);
  void on_dat_fire(const ChiDat& dat);
  void on_rsp_fire(const ChiRsp& rsp);

  // RX side (SN -> DUT): present output flits.
  bool rsp_out_valid() const { return rsp_out_.valid; }
  const ChiRsp& rsp_out() const { return rsp_out_.bits; }
  bool dat_out_valid() const { return dat_out_.valid; }
  const ChiDat& dat_out() const { return dat_out_.bits; }
  void rsp_out_consume();
  void dat_out_consume();

  // Active snoop injection (SN -> DUT on RXSNP). opcode must be one of the
  // ChiSnpOpcode values above; the snoop is queued and presented on the SNP
  // slot as soon as it is free. txnIDs are allocated from a dedicated high
  // range so they never collide with the requester's own REQ txnIDs.
  bool issue_snoop(uint64_t addr, uint32_t opcode, bool ret_to_src);
  bool snp_out_valid() const { return snp_out_.valid; }
  const ChiSnp& snp_out() const { return snp_out_.bits; }
  void snp_out_consume();
  uint64_t cycle() const { return cycle_; }

  void tick();

  // Configuration knobs (kept minimal for the first integration; the JSON
  // transport layer exposes them later).
  void set_response_latency(uint64_t cycles) { response_latency_ = cycles; }
  // true: write grants use one merged CompDBIDResp instead of DBIDResp
  // followed by Comp after the data beats.
  void set_compdbid_merged(bool merged) { compdbid_merged_ = merged; }

  // Optional response variants, sampled when a request is accepted.
  // Split responses apply only to cacheable reads; MMIO keeps CompData.
  void set_split_read_response(bool enabled) { split_read_response_ = enabled; }
  void set_clean_read_unique(bool enabled) { clean_read_unique_ = enabled; }
  void set_evict_comp_only(bool enabled) { evict_comp_only_ = enabled; }
  // Toggle full-width CHI IDs (srcID/homeNID/dbID/txnID/fwdNID/fwdTxnID) and traceTag.
  void set_id_toggle(bool enabled) { id_toggle_ = enabled; }
  uint64_t dct_forwards() const { return dct_forwards_; }
  // Directed fault: reject only the first MakeUnique; subsequent requests are normal.
  void set_nderr_makeunique_once(bool enabled) { nderr_makeunique_once_ = enabled; }
  void set_retry(bool enabled, bool credit_first = false) {
    retry_enabled_ = enabled;
    credit_first_ = credit_first;
  }
  uint64_t retry_acks() const { return retry_acks_; }
  uint64_t credit_grants() const { return credit_grants_; }
  uint64_t retry_reissues() const { return retry_reissues_; }
  bool retry_drained() const { return retries_.empty() && retry_events_.empty() && credits_ == 0; }
  bool retry_complete() const {
    return !retry_enabled_ || (retry_drained() && reads_.empty() && writes_.empty() &&
        grants_.empty() && !rsp_out_.valid && !dat_out_.valid);
  }
  uint64_t split_reads() const { return split_reads_; }
  uint64_t unique_clean_reads() const { return unique_clean_reads_; }
  uint64_t evict_comp_only() const { return evict_comp_only_count_; }

  // Protocol violations observed by the model itself.
  const std::string& error() const { return error_; }

  // Watchdog support: a human-readable snapshot of what the SN is still
  // holding, oldest transaction first. Appended by the runners to
  // completion-timeout messages so a stalled case points at the exact
  // txnID / address / wait-state instead of only a release-mask mismatch.
  // Non-fatal by design: an old transaction is a symptom, not a verdict.
  std::string outstanding_summary() const;

  // Counters (used by self-test assertions and later checkers).
  uint64_t compack_count() const { return compack_count_; }
  uint64_t accepted_reads() const { return accepted_reads_; }
  uint64_t accepted_writes() const { return accepted_writes_; }

  // Active-snoop counters and a per-snoop audit trail (last completions
  // first) so a stimulus script can check SnpResp vs SnpRespData, the
  // resp field encoding (state | PassDirty<<2) and returned data.
  uint64_t snoops_issued() const { return snoops_issued_; }
  uint64_t snoops_completed() const { return snoops_completed_; }
  struct SnoopRecord {
    uint32_t txn_id = 0;
    uint32_t opcode = 0;
    uint64_t addr = 0;
    bool ret_to_src = false;
    bool returned_data = false;  // completed via SnpRespData beats
    uint32_t resp_value = 0;     // resp field of the terminal response
    std::array<uint8_t, kChiLineBytes> data{};
  };
  const std::deque<SnoopRecord>& snoop_history() const {
    return snoop_history_;
  }
  std::string snoop_summary() const;

  // Completion-class counters for the progress watchdog: rx rsp/dat flits
  // actually taken by the DUT and accepted TXDAT write beats.  Request-side
  // counters (accepted_reads/writes) are deliberately excluded -- issuing
  // requests is churn, not completion (see watchdog.h).
  uint64_t rsp_consumed_count() const { return rsp_consumed_count_; }
  uint64_t dat_consumed_count() const { return dat_consumed_count_; }
  uint64_t dat_tx_fire_count() const { return dat_tx_fire_count_; }
  uint64_t milestone_stamp() const {
    return compack_count_ + rsp_consumed_count_ + dat_consumed_count_
        + dat_tx_fire_count_;
  }

 private:
  bool nderr_makeunique_once_ = false;
  template <typename T>
  struct Flit {
    // The two-arg constructor keeps `= {valid, bits}` assignments legal under
    // the remote VCS host's C++11 gcc 4.8, where NSDMIs make this a
    // non-aggregate; a brace NSDMI on the dependent type trips the same
    // compiler, so the default constructor value-initializes instead.
    Flit() : valid(false), bits() {}
    Flit(bool is_valid, const T& flit_bits) : valid(is_valid), bits(flit_bits) {}

    bool valid;
    T bits;
  };

  struct PendingRead {
    uint32_t txn_id = 0;
    uint64_t addr = 0;
    bool receipt_sent = true;   // ReadNoSnp also needs a ReadReceipt
    bool receipt_delivered = true;
    bool no_snoop = false;
    bool split = false;
    bool response_sent = false;
    bool response_delivered = false;
    uint32_t resp = kChiRespI;
    uint32_t bytes = 0;
    uint32_t total_beats = 0;     // beats in the response
    uint32_t beats_left = 0;      // remaining DAT beat handshakes
    std::array<uint8_t, kChiLineBytes> line{};
    uint64_t ready_cycle = 0;
    uint64_t fired_cycle = 0;     // REQ handshake cycle, for age reporting
  };

  struct PendingWrite {
    uint32_t req_txn_id = 0;   // txnID the request arrived with
    uint32_t db_id = 0;        // granted in DBIDResp; DAT beats carry it
    uint64_t addr = 0;
    uint32_t beats_expected = 0;
    uint32_t beats_received = 0;
    uint32_t beats_mask = 0;   // dataID bits already seen (dup detection)
    uint32_t last_data_id = 0; // beats must arrive in ascending dataID order
    bool partial = false;      // WriteNoSnpPtl honours the DAT be field
    bool merged = false;       // grant uses CompDBIDResp (write-back class)
    bool dbid_assigned = false;   // a DBID was taken from the pool
    bool dbid_sent = false;
    bool dbid_delivered = false;  // grant flit consumed by the requester
    bool data_complete = false;
    bool comp_sent = false;
    bool comp_delivered = false;
    uint64_t ready_cycle = 0;  // earliest cycle the DBIDResp may be sent
    uint64_t fired_cycle = 0;
  };

  // Dataless requests (MakeUnique, CleanShared, Evict, ...) need a plain
  // Comp on rx_rsp: no data beats and no DBID grant.
  struct PendingGrant {
    uint32_t resp_err = 0;
    uint32_t txn_id = 0;
    uint64_t addr = 0;
    uint64_t ready_cycle = 0;
    uint64_t fired_cycle = 0;
    uint32_t resp = kChiRespI;
    bool compack_expected = false;
  };

  // An injected RXSNP waiting for the snoopee's terminal response. The L2
  // answers either SnpResp(/Fwded) on TXRSP or SnpRespData* beats on TXDAT
  // keyed by the snoop's txnID (dbID is 0 on both, see MainPipe fromB) --
  // whichever arrives first is terminal.
  struct PendingSnoop {
    uint32_t txn_id = 0;
    uint32_t fwd_nid = 0;
    uint32_t fwd_txn_id = 0;
    uint32_t opcode = 0;
    uint64_t addr = 0;
    bool ret_to_src = false;
    bool is_fwd = false;
    bool sent = false;          // RXSNP flit taken by the DUT at least once
    bool resp_complete = false;
    bool expect_dct = false;
    bool dct_complete = false;
    bool returned_data = false;
    uint32_t resp_value = 0;
    uint32_t beats_received = 0;
    uint32_t beats_mask = 0;    // dataID bits already seen
    uint32_t last_data_id = 0;
    std::array<uint8_t, kChiLineBytes> line{};
    uint32_t dct_beats_received = 0;
    uint32_t dct_beats_mask = 0;
    uint32_t dct_last_data_id = 0;
    std::array<uint8_t, kChiLineBytes> dct_line{};
    uint64_t fired_cycle = 0;
  };

  void fail(const std::string& message);
  bool allocate_dbid(uint32_t* db_id);
  void release_dbid(uint32_t db_id);
  bool allocate_snoop_txn(uint32_t* txn_id);
  uint32_t allocate_fwd_txn();
  bool txn_id_in_use(uint32_t txn_id) const;
  PendingSnoop* find_snoop(uint32_t txn_id);
  PendingSnoop* find_dct_snoop(uint32_t fwd_txn_id);
  void try_finish_snoop(PendingSnoop* snoop);
  void complete_snoop(PendingSnoop* snoop, bool returned_data,
                      uint32_t resp_value);
  uint32_t next_toggle_nid(uint64_t seq) const;
  uint32_t next_toggle_id12(uint64_t seq) const;
  void present_next_flits();

  std::function<uint8_t(uint64_t)> read_byte_;
  std::function<void(uint64_t, uint8_t)> write_byte_;
  std::function<void(uint64_t)> on_invalidate_;

  // Sparse 64B-line memory (used when no external backend is attached).
  std::map<uint64_t, std::array<uint8_t, kChiLineBytes>> memory_;

  struct PendingRetry {
    ChiReq req;
    bool ack_delivered = false;
    uint32_t pcrd_type = 3;
  };
  struct RetryEvent {
    ChiRsp rsp;
    uint64_t due = 0;
  };
  std::map<uint32_t, PendingRetry> retries_;
  std::deque<RetryEvent> retry_events_;
  bool retry_enabled_ = false;
  bool credit_first_ = false;
  uint64_t credits_ = 0;
  uint64_t retry_acks_ = 0;
  uint64_t credit_grants_ = 0;
  uint64_t retry_reissues_ = 0;
  std::deque<PendingRead> reads_;
  std::vector<PendingWrite> writes_;
  std::deque<PendingGrant> grants_;
  std::deque<PendingSnoop> snoops_;
  // Ring of completed-snoop audit records, newest at the back.
  std::deque<SnoopRecord> snoop_history_;
  uint32_t next_snoop_txn_ = kSnpTxnBase;
  std::vector<uint32_t> free_dbids_;

  // txnIDs whose CompData has been fully delivered and may still be CompAcked.
  // Bounded so a requester that never acks cannot grow it without limit.
  std::deque<uint32_t> compack_pending_;
  // Total delivered Comp-class responses (CompData lines plus permission
  // grant Comps): the volume bound backing the CompAck check when the
  // requester keys its acks by a hardwired txnID of 0.
  uint64_t delivered_lines_ = 0;

  Flit<ChiRsp> rsp_out_;
  Flit<ChiDat> dat_out_;
  Flit<ChiSnp> snp_out_;

  uint64_t cycle_ = 0;
  uint64_t response_latency_ = 4;
  bool compdbid_merged_ = false;
  bool split_read_response_ = false;
  bool clean_read_unique_ = false;
  bool evict_comp_only_ = false;
  bool id_toggle_ = false;
  uint64_t id_toggle_seq_ = 0;
  uint32_t next_fwd_txn_ = 0x400;
  uint64_t dct_forwards_ = 0;
  uint64_t split_reads_ = 0;
  uint64_t unique_clean_reads_ = 0;
  uint64_t evict_comp_only_count_ = 0;

  uint64_t compack_count_ = 0;
  uint64_t accepted_reads_ = 0;
  uint64_t accepted_writes_ = 0;
  uint64_t rsp_consumed_count_ = 0;
  uint64_t dat_consumed_count_ = 0;
  uint64_t dat_tx_fire_count_ = 0;
  uint64_t snoops_issued_ = 0;
  uint64_t snoops_completed_ = 0;

  std::string error_;
};

}  // namespace verification
}  // namespace cute
