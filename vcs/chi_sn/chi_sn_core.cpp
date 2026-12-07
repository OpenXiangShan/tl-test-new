#include "cute_verification/chi_sn_core.h"

#include <algorithm>
#include <iomanip>
#include <sstream>
#include <utility>

namespace cute {
namespace verification {

namespace {

constexpr uint64_t kDbidPoolSize = 8;
// txnIDs with delivered CompData kept for CompAck matching. Generous versus
// the 8-entry DBID pool; a requester that stalls simply stops acking and the
// deque rotates its old tail out.
constexpr size_t kCompackTrackLimit = 64;

// Completed-snoop audit records kept for the summary / DPI getters.
constexpr size_t kSnoopHistoryLimit = 64;

uint64_t line_base(uint64_t address) { return address & ~(kChiLineBytes - 1); }

bool is_read_opcode(uint32_t opcode) {
  switch (opcode) {
    case kChiReadShared:
    case kChiReadClean:
    case kChiReadOnce:
    case kChiReadNoSnp:
    case kChiReadUnique:
    case kChiReadNotSharedDirty:
      return true;
    default:
      return false;
  }
}

bool is_write_opcode(uint32_t opcode) {
  switch (opcode) {
    case kChiWriteEvictFull:
    case kChiWriteCleanFull:
    case kChiWriteUniquePtl:
    case kChiWriteUniqueFull:
    case kChiWriteBackPtl:
    case kChiWriteBackFull:
    case kChiWriteNoSnpPtl:
    case kChiWriteNoSnpFull:
    case kChiWriteEvictOrEvict:
      return true;
    default:
      return false;
  }
}

// Dataless requests: permission / CMO operations and Evict complete with a
// plain Comp on rx_rsp, without data or a DBID.
bool is_grant_opcode(uint32_t opcode) {
  switch (opcode) {
    case kChiEvict:
    case kChiMakeUnique:
    case kChiCleanShared:
    case kChiCleanInvalid:
    case kChiMakeInvalid:
      return true;
    default:
      return false;
  }
}

// Write-back class requests are answered with one merged CompDBIDResp per
// the MSHR response table (Release -> WriteBackFull -> CompDBID); the
// no-snoop/unique class uses DBIDResp followed by Comp after the data.
bool is_writeback_opcode(uint32_t opcode) {
  switch (opcode) {
    case kChiWriteEvictFull:
    case kChiWriteCleanFull:
    case kChiWriteBackPtl:
    case kChiWriteBackFull:
    case kChiWriteEvictOrEvict:
      return true;
    default:
      return false;
  }
}

uint32_t read_resp(uint32_t opcode) {
  if (opcode == kChiReadNoSnp) return kChiRespI;
  if (opcode == kChiReadUnique) return kChiRespUC;
  return kChiRespSC;
}

bool is_snp_dat_opcode(uint32_t opcode) {
  switch (opcode) {
    case kChiSnpRespData:
    case kChiSnpRespDataPtl:
    case kChiSnpRespDataFwded:
      return true;
    default:
      return false;
  }
}

bool is_fwd_snp_opcode(uint32_t opcode) {
  switch (opcode) {
    case kChiSnpSharedFwd:
    case kChiSnpCleanFwd:
    case kChiSnpOnceFwd:
    case kChiSnpNotSharedDirtyFwd:
    case kChiSnpPreferUniqueFwd:
    case kChiSnpUniqueFwd:
      return true;
    default:
      return false;
  }
}

bool is_injectable_snp_opcode(uint32_t opcode) {
  switch (opcode) {
    case kChiSnpShared:
    case kChiSnpClean:
    case kChiSnpOnce:
    case kChiSnpNotSharedDirty:
    case kChiSnpUnique:
    case kChiSnpCleanShared:
    case kChiSnpCleanInvalid:
    case kChiSnpMakeInvalid:
    case kChiSnpSharedFwd:
    case kChiSnpCleanFwd:
    case kChiSnpOnceFwd:
    case kChiSnpNotSharedDirtyFwd:
    case kChiSnpPreferUniqueFwd:
    case kChiSnpUniqueFwd:
      return true;
    default:
      return false;
  }
}

}  // namespace

ChiSnCore::ChiSnCore(uint64_t response_latency)
    : response_latency_(response_latency) {
  for (uint32_t id = 0; id < kDbidPoolSize; ++id) free_dbids_.push_back(id);
}

void ChiSnCore::set_memory_backend(
    std::function<uint8_t(uint64_t)> read_byte,
    std::function<void(uint64_t, uint8_t)> write_byte) {
  if (static_cast<bool>(read_byte) != static_cast<bool>(write_byte)) {
    read_byte_ = nullptr;
    write_byte_ = nullptr;
    fail("CHI SN: memory backend must provide both read and write callbacks");
    return;
  }
  read_byte_ = std::move(read_byte);
  write_byte_ = std::move(write_byte);
}

void ChiSnCore::set_invalidate_callback(
    std::function<void(uint64_t)> on_invalidate) {
  on_invalidate_ = std::move(on_invalidate);
}

void ChiSnCore::load(uint64_t address, const std::vector<uint8_t>& bytes) {
  for (size_t i = 0; i < bytes.size(); ++i) {
    const uint64_t addr = address + i;
    if (write_byte_) write_byte_(addr, bytes[i]);
    else memory_[line_base(addr)][addr % kChiLineBytes] = bytes[i];
  }
}

std::vector<uint8_t> ChiSnCore::read(uint64_t address, size_t size) const {
  std::vector<uint8_t> bytes(size, 0);
  for (size_t i = 0; i < size; ++i) {
    const uint64_t addr = address + i;
    if (read_byte_) {
      bytes[i] = read_byte_(addr);
      continue;
    }
    const auto it = memory_.find(line_base(addr));
    if (it != memory_.end()) bytes[i] = it->second[addr % kChiLineBytes];
  }
  return bytes;
}

void ChiSnCore::on_req_fire(const ChiReq& req) {
  if (req.size > 6) {
    std::ostringstream message;
    message << "CHI SN: unsupported size " << req.size
            << " (only up to 64B lines are modelled)";
    fail(message.str());
    return;
  }
  const uint32_t bytes = 1u << req.size;
  if (req.opcode == kChiPcrdReturn) {
    if (retry_enabled_) {
      if (req.pcrd_type != 3 || credits_ == 0) {
        fail("CHI SN: PCrdReturn without matching credit");
        return;
      }
      --credits_;
    }
    // Credit return carries no response requirement.
    return;
  }
  // Split writes retain the request TxnID until Comp is consumed. Merged
  // writes can release it at CompDBIDResp, while DAT remains keyed by DBID.
  for (const auto& read : reads_) {
    if (read.txn_id == req.txn_id) {
      std::ostringstream message;
      message << "CHI SN: txnID " << req.txn_id
              << " reused while read still outstanding (addr 0x" << std::hex
              << read.addr << ")";
      fail(message.str());
      return;
    }
  }
  for (const auto& write : writes_) {
    if (write.comp_delivered) continue;
    if (write.req_txn_id == req.txn_id) {
      std::ostringstream message;
      message << "CHI SN: txnID " << req.txn_id
              << " reused while write completion undelivered (addr 0x" << std::hex
              << write.addr << std::dec << ")";
      fail(message.str());
      return;
    }
  }
  for (const auto& grant : grants_) {
    if (grant.txn_id == req.txn_id) {
      std::ostringstream message;
      message << "CHI SN: txnID " << req.txn_id
              << " reused while grant still outstanding";
      fail(message.str());
      return;
    }
  }
  if (retry_enabled_) {
    auto pending = retries_.find(req.txn_id);
    if (pending != retries_.end()) {
      const ChiReq& original = pending->second.req;
      if (req.allow_retry || !pending->second.ack_delivered || credits_ == 0 ||
          req.pcrd_type != pending->second.pcrd_type ||
          req.addr != original.addr ||
          req.size != original.size || req.opcode != original.opcode) {
        fail("CHI SN: invalid retry reissue (identity, allowRetry or credit)");
        return;
      }
      --credits_;
      retries_.erase(pending);
      ++retry_reissues_;
    } else if (req.allow_retry) {
      const uint32_t retry_src_id =
          id_toggle_ ? next_toggle_nid(id_toggle_seq_) : 1u;
      const uint32_t retry_pcrd_type =
          id_toggle_ ? static_cast<uint32_t>((id_toggle_seq_ & 3u) * 5u) : 3u;
      if (id_toggle_) ++id_toggle_seq_;
      PendingRetry pending;
      pending.req = req;
      pending.pcrd_type = retry_pcrd_type;
      retries_[req.txn_id] = pending;
      RetryEvent ack, credit;
      ack.rsp.opcode = kChiRetryAck;
      ack.rsp.txn_id = req.txn_id;
      ack.rsp.src_id = retry_src_id;
      ack.rsp.pcrd_type = retry_pcrd_type;
      credit.rsp.opcode = kChiPCrdGrant;
      // Credits are pooled by (srcID, pCrdType), never by TxnID.
      credit.rsp.src_id = retry_src_id;
      credit.rsp.pcrd_type = retry_pcrd_type;
      ack.due = cycle_ + (credit_first_ ? 128 : 1);
      credit.due = cycle_ + (credit_first_ ? 1 : 128);
      retry_events_.push_back(ack);
      retry_events_.push_back(credit);
      return;
    } else {
      fail("CHI SN: non-retryable request without prior RetryAck");
      return;
    }
  }
  const bool evict_only = evict_comp_only_ && req.opcode == kChiWriteEvictOrEvict;
  if (is_grant_opcode(req.opcode) || evict_only) {
    PendingGrant grant;
    grant.txn_id = req.txn_id;
    grant.addr = req.addr;
    grant.resp = req.opcode == kChiMakeUnique ? kChiRespUC : kChiRespI;
    grant.compack_expected = req.opcode == kChiMakeUnique || evict_only;
    if (nderr_makeunique_once_ && req.opcode == kChiMakeUnique) {
      grant.resp_err = kChiNDERR;
      grant.resp = kChiRespI;
      nderr_makeunique_once_ = false;
    }
    if (evict_only) ++evict_comp_only_count_;
    grant.ready_cycle = cycle_ + response_latency_;
    grant.fired_cycle = cycle_;
    grants_.push_back(grant);
    ++accepted_writes_;  // counted as state-changing (non-read) traffic
    return;
  }
  if (is_read_opcode(req.opcode)) {
    if (req.addr % bytes != 0) {
      fail("CHI SN: misaligned read address");
      return;
    }
    PendingRead job;
    job.txn_id = req.txn_id;
    job.addr = req.addr;
    job.no_snoop = req.opcode == kChiReadNoSnp;
    job.resp = read_resp(req.opcode);
    // These clean cacheable reads permit a unique-clean response. Do not
    // change ReadOnce, ReadNoSnp or the already-unique ReadUnique.
    if (clean_read_unique_ && (req.opcode == kChiReadShared ||
        req.opcode == kChiReadClean || req.opcode == kChiReadNotSharedDirty)) {
      job.resp = kChiRespUC;
      ++unique_clean_reads_;
    }
    job.split = split_read_response_ && !job.no_snoop;
    if (job.split) ++split_reads_;
    job.bytes = bytes;
    job.receipt_sent = !job.no_snoop;
    job.receipt_delivered = !job.no_snoop;
    job.total_beats = (bytes + kChiDataBytes - 1) / kChiDataBytes;
    job.beats_left = job.total_beats;
    job.ready_cycle = cycle_ + response_latency_;
    job.fired_cycle = cycle_;
    reads_.push_back(job);
    ++accepted_reads_;
    return;
  }
  if (is_write_opcode(req.opcode)) {
    // A full DBID pool defers the grant instead of failing the case: a real
    // SN withholds DBIDResp until a DBID recycles, back-pressuring the
    // requester. The grant loop below retries the allocation.
    uint32_t db_id = 0;
    const bool dbid_assigned = allocate_dbid(&db_id);
    PendingWrite job;
    job.req_txn_id = req.txn_id;
    job.db_id = db_id;
    job.dbid_assigned = dbid_assigned;
    job.addr = req.addr;
    job.beats_expected = (bytes + kChiDataBytes - 1) / kChiDataBytes;
    job.partial = req.opcode == kChiWriteNoSnpPtl ||
                  req.opcode == kChiWriteUniquePtl ||
                  req.opcode == kChiWriteBackPtl;
    job.merged = compdbid_merged_ || is_writeback_opcode(req.opcode);
    job.ready_cycle = cycle_ + response_latency_;
    job.fired_cycle = cycle_;
    writes_.push_back(job);
    ++accepted_writes_;
    return;
  }
  std::ostringstream message;
  message << "CHI SN: unexpected REQ opcode 0x" << std::hex << req.opcode;
  fail(message.str());
}

void ChiSnCore::on_dat_fire(const ChiDat& dat) {
  // DCT forwarded data (CompData on TXDAT) from a Snp*Fwd hit carries the
  // snoop's fwdTxnID in txn_id. Handle it before SnpRespData and write beats.
  if (dat.opcode == kChiCompData) {
    PendingSnoop* snoop = find_dct_snoop(dat.txn_id);
    if (snoop == nullptr) {
      std::ostringstream message;
      message << "CHI SN: DCT CompData beat for txnID 0x" << std::hex
              << dat.txn_id << std::dec << " without an outstanding Fwd snoop";
      fail(message.str());
      return;
    }
    if (dat.data_id >= 2) {
      std::ostringstream message;
      message << "CHI SN: DCT CompData dataID " << dat.data_id
              << " outside the modelled 64B line";
      fail(message.str());
      return;
    }
    if (snoop->dct_beats_mask & (1u << dat.data_id)) {
      std::ostringstream message;
      message << "CHI SN: duplicate DCT CompData dataID " << dat.data_id
              << " for fwdTxnID 0x" << std::hex << dat.txn_id << std::dec;
      fail(message.str());
      return;
    }
    if (snoop->dct_beats_received > 0 && dat.data_id <= snoop->dct_last_data_id) {
      std::ostringstream message;
      message << "CHI SN: DCT CompData dataID " << dat.data_id << " after "
              << snoop->dct_last_data_id << " (beats out of order, fwdTxnID 0x"
              << std::hex << dat.txn_id << std::dec << ")";
      fail(message.str());
      return;
    }
    for (size_t i = 0; i < kChiDataBytes; ++i) {
      const bool bit_set = ((dat.data_check >> i) & 1u) != 0;
      const bool want_set = (__builtin_popcount(dat.data[i]) & 1) == 0;
      if (bit_set != want_set) {
        std::ostringstream message;
        message << "CHI SN: DCT CompData dataCheck parity wrong on byte " << i
                << " (dataID " << dat.data_id << ", fwdTxnID 0x" << std::hex
                << dat.txn_id << std::dec << ")";
        fail(message.str());
        return;
      }
    }
    snoop->dct_beats_mask |= 1u << dat.data_id;
    snoop->dct_last_data_id = dat.data_id;
    std::copy(dat.data.begin(), dat.data.end(),
              snoop->dct_line.begin() + dat.data_id * kChiDataBytes);
    if (++snoop->dct_beats_received >= 2) {
      snoop->expect_dct = true;
      snoop->dct_complete = true;
      ++dct_forwards_;
      // When SnpUniqueFwd passes dirty ownership via DCT CompData (PassDirty bit 2)
      // without SnpRespDataFwded, persist the dirty line so MemoryAgent stays coherent.
      if (((dat.resp & 0x4u) != 0) && !snoop->returned_data) {
        for (size_t i = 0; i < kChiLineBytes; ++i) {
          if (write_byte_) write_byte_(snoop->addr + i, snoop->dct_line[i]);
          else memory_[snoop->addr][i] = snoop->dct_line[i];
        }
      }
      try_finish_snoop(snoop);
    }
    ++dat_tx_fire_count_;
    return;
  }

  // Snoop response data is keyed by the snoop's txnID (the L2 sends
  // dbID=0 and the terminal SnpResp was never sent on RSP); classify by
  // opcode before the write-beat dbID matching below.
  if (is_snp_dat_opcode(dat.opcode)) {
    PendingSnoop* snoop = find_snoop(dat.txn_id);
    if (snoop == nullptr) {
      std::ostringstream message;
      message << "CHI SN: SnpRespData beat for txnID " << dat.txn_id
              << " without an outstanding snoop";
      fail(message.str());
      return;
    }
    if (dat.data_id >= 2) {
      std::ostringstream message;
      message << "CHI SN: snoop DAT dataID " << dat.data_id
              << " outside the modelled 64B line";
      fail(message.str());
      return;
    }
    if (snoop->beats_mask & (1u << dat.data_id)) {
      std::ostringstream message;
      message << "CHI SN: duplicate snoop DAT dataID " << dat.data_id
              << " for txnID " << dat.txn_id;
      fail(message.str());
      return;
    }
    if (snoop->beats_received > 0 && dat.data_id <= snoop->last_data_id) {
      std::ostringstream message;
      message << "CHI SN: snoop DAT dataID " << dat.data_id << " after "
              << snoop->last_data_id << " (beats out of order, txnID "
              << dat.txn_id << ")";
      fail(message.str());
      return;
    }
    for (size_t i = 0; i < kChiDataBytes; ++i) {
      const bool bit_set = ((dat.data_check >> i) & 1u) != 0;
      const bool want_set = (__builtin_popcount(dat.data[i]) & 1) == 0;
      if (bit_set != want_set) {
        std::ostringstream message;
        message << "CHI SN: snoop DAT dataCheck parity wrong on byte " << i
                << " (dataID " << dat.data_id << ", txnID " << dat.txn_id
                << ")";
        fail(message.str());
        return;
      }
    }
    snoop->beats_mask |= 1u << dat.data_id;
    snoop->last_data_id = dat.data_id;
    std::copy(dat.data.begin(), dat.data.end(),
              snoop->line.begin() + dat.data_id * kChiDataBytes);
    if (++snoop->beats_received >= 2) {
      // The snoopee held the newest copy: its beats win over whatever the
      // SN memory had (matches "RN had the dirty line" semantics).
      for (size_t i = 0; i < kChiLineBytes; ++i) {
        if (write_byte_) write_byte_(snoop->addr + i, snoop->line[i]);
        else memory_[snoop->addr][i] = snoop->line[i];
      }
      snoop->resp_complete = true;
      snoop->returned_data = true;
      snoop->resp_value = dat.resp;
      if (dat.opcode == kChiSnpRespDataFwded) {
        snoop->expect_dct = true;
      }
      try_finish_snoop(snoop);
    }
    ++dat_tx_fire_count_;  // a returned snoop beat is a completion
    return;
  }

  // After the DBIDResp the DUT carries the granted dbID in txnID; match
  // pending writes on that key. Data arriving before the grant is tolerated
  // as long as the dbID matches.
  PendingWrite* job = nullptr;
  for (auto& write : writes_) {
    // Merged grants set comp_sent before the data arrives, so match any
    // not-yet-complete write on its dbID. Unassigned writes (grant deferred
    // on an empty pool) have no valid dbID to match yet.
    if (write.dbid_assigned && write.db_id == dat.txn_id &&
        write.beats_received < write.beats_expected) {
      job = &write;
      break;
    }
  }
  if (job == nullptr) {
    std::ostringstream message;
    message << "CHI SN: DAT beat with unknown/retired txnID " << dat.txn_id;
    fail(message.str());
    return;
  }
  if (dat.data_id >= 2) {
    std::ostringstream message;
    message << "CHI SN: DAT dataID " << dat.data_id
            << " outside the modelled 64B line";
    fail(message.str());
    return;
  }
  // Beats of one write must arrive exactly once each and in ascending
  // dataID order (the L2 TXDAT emits them streamed in line order).
  if (job->beats_mask & (1u << dat.data_id)) {
    std::ostringstream message;
    message << "CHI SN: duplicate DAT dataID " << dat.data_id
            << " for dbID " << dat.txn_id;
    fail(message.str());
    return;
  }
  if (job->beats_received > 0 && dat.data_id <= job->last_data_id) {
    std::ostringstream message;
    message << "CHI SN: DAT dataID " << dat.data_id << " after "
            << job->last_data_id << " (beats out of order, dbID "
            << dat.txn_id << ")";
    fail(message.str());
    return;
  }
  // L2Param dataCheck = "oddparity": check bit i complements byte i so the
  // data+check pair has odd weight -- TXDAT generates it, RXDAT expects it.
  for (size_t i = 0; i < kChiDataBytes; ++i) {
    const bool bit_set = ((dat.data_check >> i) & 1u) != 0;
    const bool want_set = (__builtin_popcount(dat.data[i]) & 1) == 0;
    if (bit_set != want_set) {
      std::ostringstream message;
      message << "CHI SN: DAT dataCheck parity wrong on byte " << i
              << " (dataID " << dat.data_id << ", dbID " << dat.txn_id
              << ", data 0x" << std::hex << static_cast<uint32_t>(dat.data[i])
              << ", check bit " << std::dec << bit_set << ")";
      fail(message.str());
      return;
    }
  }
  job->beats_mask |= 1u << dat.data_id;
  job->last_data_id = dat.data_id;
  const uint64_t beat_addr = line_base(job->addr) + dat.data_id * kChiDataBytes;
  // A snoop can take ownership of the dirty data before the DBID grant.
  // The remaining CopyBackWrData then carries I: consume its beats, but
  // do not overwrite the data already returned by the snoop. Non-copyback
  // writes also use Resp=I and must still update memory.
  const bool invalid_copyback = dat.opcode == kChiCopyBackWrData && dat.resp == kChiRespI;
  for (size_t i = 0; i < kChiDataBytes; ++i) {
    if (invalid_copyback) continue;
    if (job->partial && ((dat.be >> i) & 1u) == 0) continue;
    if (write_byte_) write_byte_(beat_addr + i, dat.data[i]);
    else memory_[line_base(beat_addr)][beat_addr % kChiLineBytes + i] = dat.data[i];
  }
  if (++job->beats_received >= job->beats_expected) job->data_complete = true;
  ++dat_tx_fire_count_;  // watchdog: an accepted write beat is a completion
}

bool ChiSnCore::txn_id_in_use(uint32_t txn_id) const {
  if (retries_.count(txn_id)) return true;
  for (const auto& read : reads_) {
    if (read.txn_id == txn_id) return true;
  }
  for (const auto& write : writes_) {
    if (!write.comp_delivered && write.req_txn_id == txn_id) return true;
  }
  for (const auto& grant : grants_) {
    if (grant.txn_id == txn_id) return true;
  }
  for (const auto& snoop : snoops_) {
    if (snoop.txn_id == txn_id) return true;
  }
  return false;
}

bool ChiSnCore::allocate_snoop_txn(uint32_t* txn_id) {
  for (uint32_t offset = 0; offset < kSnpTxnCount; ++offset) {
    uint32_t candidate = kSnpTxnBase + ((next_snoop_txn_ - kSnpTxnBase + offset) % kSnpTxnCount);
    if (id_toggle_) {
      static const uint32_t kSnpToggleMasks[4] = {0x010u, 0xFF0u, 0xAA0u, 0x550u};
      candidate = kSnpToggleMasks[(id_toggle_seq_ + offset) & 3u] | (candidate & 0xFu);
    }
    if (!txn_id_in_use(candidate)) {
      next_snoop_txn_ = kSnpTxnBase + ((next_snoop_txn_ - kSnpTxnBase + offset + 1) % kSnpTxnCount);
      if (id_toggle_) ++id_toggle_seq_;
      *txn_id = candidate;
      return true;
    }
  }
  return false;
}

ChiSnCore::PendingSnoop* ChiSnCore::find_snoop(uint32_t txn_id) {
  for (auto& snoop : snoops_) {
    if (snoop.txn_id == txn_id) return &snoop;
  }
  return nullptr;
}

ChiSnCore::PendingSnoop* ChiSnCore::find_dct_snoop(uint32_t fwd_txn_id) {
  for (auto& snoop : snoops_) {
    if (snoop.is_fwd && snoop.fwd_txn_id == fwd_txn_id && !snoop.dct_complete) {
      return &snoop;
    }
  }
  return nullptr;
}

uint32_t ChiSnCore::allocate_fwd_txn() {
  for (uint32_t offset = 0; offset < 0x1000; ++offset) {
    uint32_t candidate = (next_fwd_txn_ + offset) & 0xFFFu;
    if (id_toggle_) {
      static const uint32_t kToggleMasks[4] = {0x000u, 0xFF0u, 0xAA0u, 0x550u};
      candidate = kToggleMasks[(id_toggle_seq_ + offset) & 3u] | (candidate & 0xFu);
    }
    if (find_dct_snoop(candidate) == nullptr) {
      next_fwd_txn_ = (next_fwd_txn_ + offset + 1) & 0xFFFu;
      return candidate;
    }
  }
  return next_fwd_txn_++ & 0xFFFu;
}

void ChiSnCore::try_finish_snoop(PendingSnoop* snoop) {
  if (!snoop->resp_complete) return;
  if (snoop->expect_dct && !snoop->dct_complete) return;
  const uint32_t done_txn = snoop->txn_id;
  complete_snoop(snoop, snoop->returned_data, snoop->resp_value);
  for (auto it = snoops_.begin(); it != snoops_.end(); ++it) {
    if (it->txn_id == done_txn) {
      snoops_.erase(it);
      break;
    }
  }
}

uint32_t ChiSnCore::next_toggle_nid(uint64_t seq) const {
  if (!id_toggle_) return 1u;
  static const uint32_t kNidPatterns[4] = {0x001u, 0x7FFu, 0x555u, 0x2AAu};
  return kNidPatterns[seq & 3u];
}

uint32_t ChiSnCore::next_toggle_id12(uint64_t seq) const {
  if (!id_toggle_) return 0u;
  static const uint32_t kIdPatterns[4] = {0x000u, 0xFFFu, 0xAAAu, 0x555u};
  return kIdPatterns[seq & 3u];
}

void ChiSnCore::complete_snoop(PendingSnoop* snoop, bool returned_data,
                               uint32_t resp_value) {
  if (snoop->opcode == kChiSnpMakeInvalid && !returned_data && on_invalidate_) {
    on_invalidate_(snoop->addr);
  }
  SnoopRecord record;
  record.txn_id = snoop->txn_id;
  record.opcode = snoop->opcode;
  record.addr = snoop->addr;
  record.ret_to_src = snoop->ret_to_src;
  record.returned_data = returned_data;
  record.resp_value = resp_value;
  record.data = snoop->line;
  snoop_history_.push_back(record);
  if (snoop_history_.size() > kSnoopHistoryLimit) snoop_history_.pop_front();
  ++snoops_completed_;
}

bool ChiSnCore::issue_snoop(uint64_t addr, uint32_t opcode, bool ret_to_src) {
  if (!is_injectable_snp_opcode(opcode)) {
    std::ostringstream message;
    message << "CHI SN: snoop opcode 0x" << std::hex << opcode
            << " is not injectable (Fwd/Stash/Query or unknown)";
    fail(message.str());
    return false;
  }
  uint32_t txn_id = 0;
  if (!allocate_snoop_txn(&txn_id)) {
    fail("CHI SN: snoop txnID pool exhausted");
    return false;
  }
  PendingSnoop snoop;
  snoop.txn_id = txn_id;
  snoop.opcode = opcode;
  snoop.addr = line_base(addr);
  snoop.ret_to_src = ret_to_src;
  snoop.is_fwd = is_fwd_snp_opcode(opcode);
  if (snoop.is_fwd) {
    snoop.fwd_nid = id_toggle_ ? next_toggle_nid(id_toggle_seq_ + 1) : 0x2u;
    snoop.fwd_txn_id = allocate_fwd_txn();
  }
  snoop.fired_cycle = cycle_;
  snoops_.push_back(snoop);
  ++snoops_issued_;
  // Present immediately when the SNP slot is free so the flit is on the
  // wires the same negedge the DPI layer issued it.
  present_next_flits();
  return true;
}

void ChiSnCore::on_rsp_fire(const ChiRsp& rsp) {
  if (rsp.opcode == kChiSnpResp || rsp.opcode == kChiSnpRespFwded) {
    PendingSnoop* snoop = find_snoop(rsp.txn_id);
    if (snoop == nullptr) {
      std::ostringstream message;
      message << "CHI SN: SnpResp for txnID " << rsp.txn_id
              << " without an outstanding snoop";
      fail(message.str());
      return;
    }
    if (snoop->beats_received > 0) {
      std::ostringstream message;
      message << "CHI SN: SnpResp after SnpRespData beats for snoop txnID "
              << rsp.txn_id;
      fail(message.str());
      return;
    }
    snoop->resp_complete = true;
    snoop->returned_data = false;
    snoop->resp_value = rsp.resp;
    if (rsp.opcode == kChiSnpRespFwded) {
      snoop->expect_dct = true;
    }
    try_finish_snoop(snoop);
    return;
  }
  if (rsp.opcode != kChiCompAck) return;
  ++compack_count_;
  // CompAck must reference a read whose CompData was fully delivered, and
  // each delivered line may be acked exactly once. The L2 TXRSP hardwires
  // TxnID=0 on CompAck (a NoSnoop-subordinate simplification), so a zero
  // id cannot be key-matched: fall back to a volume bound instead.
  if (rsp.txn_id == 0 || id_toggle_) {
    if (compack_count_ > delivered_lines_) {
      std::ostringstream message;
      message << "CHI SN: " << compack_count_
              << " CompAcks exceed the " << delivered_lines_
              << " delivered CompData line(s)";
      fail(message.str());
    }
    return;
  }
  for (auto it = compack_pending_.begin(); it != compack_pending_.end(); ++it) {
    if (*it == rsp.txn_id) {
      compack_pending_.erase(it);
      return;
    }
  }
  std::ostringstream message;
  message << "CHI SN: CompAck for txnID " << rsp.txn_id
          << " without a fully delivered CompData line (duplicate, unknown "
             "or stale ack)";
  fail(message.str());
}

void ChiSnCore::rsp_out_consume() {
  if (rsp_out_.valid) {
    ++rsp_consumed_count_;
    if (rsp_out_.bits.opcode == kChiRetryAck) {
      retries_.at(rsp_out_.bits.txn_id).ack_delivered = true;
      ++retry_acks_;
    }
    if (rsp_out_.bits.opcode == kChiPCrdGrant) {
      ++credits_;
      ++credit_grants_;
    }
    if (rsp_out_.bits.opcode == kChiRespSepData) {
      for (auto& read : reads_) {
        if (read.txn_id == rsp_out_.bits.txn_id) read.response_delivered = true;
      }
    }
    if (rsp_out_.bits.opcode == kChiComp && !grants_.empty() &&
        grants_.front().txn_id == rsp_out_.bits.txn_id) {
      if (grants_.front().compack_expected) ++delivered_lines_;
      grants_.pop_front();
    }
    if (rsp_out_.bits.opcode == kChiReadReceipt) {
      for (auto& read : reads_) {
        if (read.txn_id == rsp_out_.bits.txn_id) read.receipt_delivered = true;
      }
    }
    if (rsp_out_.bits.opcode == kChiDbidResp ||
        rsp_out_.bits.opcode == kChiCompDbidResp ||
        rsp_out_.bits.opcode == kChiComp) {
      for (auto& write : writes_) {
        if (write.dbid_assigned && !write.comp_delivered &&
            write.db_id == rsp_out_.bits.db_id &&
            write.req_txn_id == rsp_out_.bits.txn_id) {
          if (rsp_out_.bits.opcode != kChiComp) write.dbid_delivered = true;
          if (rsp_out_.bits.opcode != kChiDbidResp) write.comp_delivered = true;
          break;
        }
      }
    }
  }
  rsp_out_.valid = false;
}

void ChiSnCore::dat_out_consume() {
  if (dat_out_.valid) {
    ++dat_consumed_count_;
    // Keep the request live through the final handshake, including stalls.
    PendingRead& job = reads_.front();
    if (--job.beats_left == 0) {
      if (!job.no_snoop) {
        compack_pending_.push_back(job.txn_id);
        if (compack_pending_.size() > kCompackTrackLimit) compack_pending_.pop_front();
        ++delivered_lines_;
      }
      reads_.pop_front();
    }
  }
  dat_out_.valid = false;
}

void ChiSnCore::snp_out_consume() { snp_out_.valid = false; }

void ChiSnCore::tick() {
  ++cycle_;
  present_next_flits();
}

bool ChiSnCore::allocate_dbid(uint32_t* db_id) {
  if (free_dbids_.empty()) return false;
  uint32_t slot = free_dbids_.front();
  free_dbids_.erase(free_dbids_.begin());
  if (id_toggle_) {
    static const uint32_t kUpperMasks[4] = {0x000u, 0xFF8u, 0xAA8u, 0x550u};
    *db_id = kUpperMasks[(id_toggle_seq_++) & 3u] | (slot & 0x7u);
  } else {
    *db_id = slot;
  }
  return true;
}

void ChiSnCore::release_dbid(uint32_t db_id) { free_dbids_.push_back(db_id & 0x7u); }

void ChiSnCore::present_next_flits() {
  // Recycle completed writes first so freed DBIDs can be allocated this cycle.
  // Keep DBIDs until both the response handshakes and all DAT beats finish.
  for (auto it = writes_.begin(); it != writes_.end();) {
    if (it->dbid_delivered && it->comp_delivered &&
        it->beats_received >= it->beats_expected) {
      release_dbid(it->db_id);
      it = writes_.erase(it);
    } else {
      ++it;
    }
  }

  if (!rsp_out_.valid) {
    for (auto it = retry_events_.begin(); it != retry_events_.end(); ++it) {
      if (it->due > cycle_) continue;
      rsp_out_ = {true, it->rsp};
      retry_events_.erase(it);
      break;
    }
  }

  // One RSP and one DAT flit may be presented per cycle. Write-side grants
  // (DBIDResp / CompDBIDResp), write completions (Comp) and permission
  // grants (Comp) take the RSP slot; read data takes the DAT slot.
  if (!rsp_out_.valid) {
    for (auto& write : writes_) {
      if (write.comp_sent) continue;
      if (!write.dbid_sent) {
        if (write.ready_cycle > cycle_) continue;
        if (!write.dbid_assigned) {
          // Grant deferred on an empty pool: retry once a DBID recycles.
          uint32_t db_id = 0;
          if (!allocate_dbid(&db_id)) continue;
          write.db_id = db_id;
          write.dbid_assigned = true;
        }
        ChiRsp rsp;
        rsp.txn_id = write.req_txn_id;
        rsp.db_id = write.db_id;
        if (id_toggle_) {
          const uint64_t seq = id_toggle_seq_++;
          rsp.src_id = next_toggle_nid(seq);
          rsp.trace_tag = (seq & 1u) != 0;
        }
        if (write.merged) {
          rsp.opcode = kChiCompDbidResp;
          write.comp_sent = true;  // the merged flit is also the completion
        } else {
          rsp.opcode = kChiDbidResp;
        }
        write.dbid_sent = true;
        rsp_out_ = {true, rsp};
        break;
      }
      if (!write.merged && write.data_complete) {
        ChiRsp rsp;
        rsp.txn_id = write.req_txn_id;
        rsp.db_id = write.db_id;
        if (id_toggle_) {
          const uint64_t seq = id_toggle_seq_++;
          rsp.src_id = next_toggle_nid(seq);
          rsp.trace_tag = (seq & 1u) != 0;
        }
        rsp.opcode = kChiComp;
        write.comp_sent = true;
        rsp_out_ = {true, rsp};
        break;
      }
    }
    if (!rsp_out_.valid) {
      for (auto& read : reads_) {
        if (read.receipt_sent) continue;
        ChiRsp rsp;
        rsp.opcode = kChiReadReceipt;
        rsp.txn_id = read.txn_id;
        if (id_toggle_) {
          const uint64_t seq = id_toggle_seq_++;
          rsp.src_id = next_toggle_nid(seq);
          rsp.trace_tag = (seq & 1u) != 0;
        }
        rsp_out_ = {true, rsp};
        read.receipt_sent = true;
        break;
      }
    }
    if (!rsp_out_.valid) {
      for (auto& read : reads_) {
        if (!read.split || read.response_sent || read.ready_cycle > cycle_) continue;
        ChiRsp rsp;
        rsp.opcode = kChiRespSepData;
        rsp.txn_id = read.txn_id;
        rsp.resp = read.resp;
        if (id_toggle_) {
          const uint64_t seq = id_toggle_seq_++;
          rsp.src_id = next_toggle_nid(seq);
          rsp.db_id = next_toggle_id12(seq);
          rsp.trace_tag = (seq & 1u) != 0;
        }
        rsp_out_ = {true, rsp};
        read.response_sent = true;
        break;
      }
    }
    if (!rsp_out_.valid && !grants_.empty() &&
        grants_.front().ready_cycle <= cycle_) {
      ChiRsp rsp;
      rsp.txn_id = grants_.front().txn_id;
      rsp.opcode = kChiComp;
      rsp.resp = grants_.front().resp;
      rsp.resp_err = grants_.front().resp_err;
      if (id_toggle_) {
        const uint64_t seq = id_toggle_seq_++;
        rsp.src_id = next_toggle_nid(seq);
        rsp.db_id = next_toggle_id12(seq);
        rsp.trace_tag = (seq & 1u) != 0;
      }
      rsp_out_ = {true, rsp};
    }
  }

  if (!dat_out_.valid && !reads_.empty()) {
    PendingRead& job = reads_.front();
    if (job.ready_cycle <= cycle_ && job.receipt_delivered &&
        (!job.split || job.response_delivered)) {
      const uint32_t beat_index = job.total_beats - job.beats_left;
      bool raw_blocked = false;
      if (beat_index == 0) {
        // CompDBIDResp may complete before write DAT arrives. Do not let a
        // later same-line read snapshot memory until the older write lands.
        for (const auto& write : writes_) {
          if (write.fired_cycle <= job.fired_cycle &&
              line_base(write.addr) == line_base(job.addr) && !write.data_complete) {
            raw_blocked = true;
            break;
          }
        }
        if (!raw_blocked) {
          const std::vector<uint8_t> bytes = read(job.addr, job.bytes);
          std::copy(bytes.begin(), bytes.end(),
                    job.line.begin() + job.addr % kChiLineBytes);
        }
      }
      if (!raw_blocked) {
        ChiDat dat;
        dat.opcode = job.split ? kChiDataSepResp : kChiCompData;
        dat.txn_id = job.txn_id;
        dat.resp = job.resp;
        if (id_toggle_) {
          const uint64_t seq = id_toggle_seq_++;
          dat.src_id = next_toggle_nid(seq);
          dat.home_nid = next_toggle_nid(seq + 1);
          dat.db_id = next_toggle_id12(seq);
          dat.trace_tag = (seq & 1u) != 0;
        }
        dat.data_id = (job.addr % kChiLineBytes) / kChiDataBytes + beat_index;
        const size_t offset = dat.data_id * kChiDataBytes;
        std::copy(job.line.begin() + offset,
                  job.line.begin() + offset + kChiDataBytes, dat.data.begin());
        dat_out_ = {true, dat};
      }
    }
  }

  // Injected snoops take the SNP slot strictly FIFO: the snoopee's ordering
  // obligations are trivial with one outstanding flit at a time, and the
  // L2-side RXSNP queue is only 2 deep anyway. An entry stays in the deque
  // until its response arrives, so only unsent heads are presented.
  if (!snp_out_.valid) {
    for (auto& snoop : snoops_) {
      if (snoop.sent) continue;
      ChiSnp snp;
      snp.opcode = snoop.opcode;
      snp.txn_id = snoop.txn_id;
      snp.addr = snoop.addr;
      if (id_toggle_) {
        const uint64_t seq = id_toggle_seq_++;
        snp.src_id = next_toggle_nid(seq);
        snp.trace_tag = (seq & 1u) != 0;
      } else {
        snp.src_id = 1;  // arbitrary non-zero SN node id, echoed in SnpResp.srcID
      }
      snp.fwd_nid = snoop.fwd_nid;
      snp.fwd_txn_id = snoop.fwd_txn_id;
      snp.ret_to_src = snoop.ret_to_src;
      snp_out_ = {true, snp};
      snoop.sent = true;
      break;
    }
  }
}

std::string ChiSnCore::snoop_summary() const {
  std::ostringstream out;
  out << "snoops issued=" << snoops_issued_
      << " completed=" << snoops_completed_
      << " outstanding=" << (snoops_issued_ - snoops_completed_);
  for (const auto& snoop : snoops_) {
    out << "; pending snoop txn 0x" << std::hex << snoop.txn_id << std::dec
        << " op=0x" << std::hex << snoop.opcode << std::dec << " addr 0x"
        << std::hex << snoop.addr << std::dec;
    if (snoop.beats_received > 0) {
      out << " (" << snoop.beats_received << "/2 data beats)";
    }
  }
  // Newest records last; cap the dump so a stress run stays readable.
  // Directed traces stay well under 64 records, so show them all.
  size_t shown = 0;
  for (const auto& record : snoop_history_) {
    if (shown++ >= 64) {
      out << "; (+ " << (snoop_history_.size() - 64) << " more records)";
      break;
    }
    out << "; snoop txn 0x" << std::hex << record.txn_id << std::dec
        << " op=0x" << std::hex << record.opcode << std::dec << " addr 0x"
        << std::hex << record.addr << std::dec << " -> "
        << (record.returned_data ? "SnpRespData" : "SnpResp")
        << " resp=0x" << std::hex << record.resp_value << std::dec;
    if (record.returned_data) {
      out << " data[0..7]=";
      for (size_t i = 0; i < 8 && i < record.data.size(); ++i) {
        out << std::hex << std::setw(2) << std::setfill('0')
            << static_cast<uint32_t>(record.data[i]) << std::dec;
      }
    }
  }
  return out.str();
}

std::string ChiSnCore::outstanding_summary() const {
  std::ostringstream out;
  out << "SN outstanding: " << reads_.size() << " read(s), "
      << writes_.size() << " write(s), " << grants_.size() << " grant(s), "
      << snoops_.size() << " snoop(s), "
      << (compack_pending_.size() >= kCompackTrackLimit ? ">= " : "")
      << compack_pending_.size() << " unacked CompData line(s)";
  if (rsp_out_.valid || dat_out_.valid || snp_out_.valid) {
    out << "; presented and waiting DUT ready:";
    if (rsp_out_.valid) {
      out << " RSP op=0x" << std::hex << rsp_out_.bits.opcode << " txn "
          << rsp_out_.bits.txn_id << std::dec;
    }
    if (dat_out_.valid) {
      out << " CompData txn " << dat_out_.bits.txn_id << " dataID "
          << dat_out_.bits.data_id;
    }
    if (snp_out_.valid) {
      out << " SNP op=0x" << std::hex << snp_out_.bits.opcode << " txn "
          << snp_out_.bits.txn_id << std::dec;
    }
  }
  // Oldest entries first: the first stuck transaction is usually the story.
  struct Entry {
    uint64_t age;
    std::string line;
  };
  std::vector<Entry> entries;
  for (const auto& read : reads_) {
    std::ostringstream line;
    line << "read txn " << read.txn_id << " addr 0x" << std::hex
         << read.addr << std::dec;
    if (!read.receipt_delivered) {
      line << " waiting ReadReceipt";
    } else {
      line << " waiting CompData (" << read.beats_left
           << "/" << read.total_beats << " beats left)";
    }
    entries.push_back({cycle_ - read.fired_cycle, line.str()});
  }
  for (const auto& write : writes_) {
    std::ostringstream line;
    line << "write txn " << write.req_txn_id;
    if (write.dbid_assigned) line << " (dbID " << write.db_id << ")";
    line << " addr 0x" << std::hex << write.addr << std::dec;
    if (!write.dbid_assigned) {
      line << " waiting DBID (pool empty)";
    } else if (!write.dbid_sent) {
      line << " waiting DBIDResp grant";
    } else if (write.beats_received < write.beats_expected) {
      line << " waiting DAT beats (" << write.beats_received << "/"
           << write.beats_expected;
      if (!write.comp_sent) line << ", then Comp";
      line << ")";
    } else if (!write.comp_sent) {
      line << " waiting Comp";
    } else {
      line << " waiting Comp consume";
    }
    entries.push_back({cycle_ - write.fired_cycle, line.str()});
  }
  for (const auto& grant : grants_) {
    std::ostringstream line;
    line << "grant txn " << grant.txn_id << " addr 0x" << std::hex
         << grant.addr << std::dec << " waiting Comp";
    entries.push_back({cycle_ - grant.fired_cycle, line.str()});
  }
  for (const auto& snoop : snoops_) {
    std::ostringstream line;
    line << "snoop txn 0x" << std::hex << snoop.txn_id << std::dec
         << " op=0x" << std::hex << snoop.opcode << std::dec << " addr 0x"
         << std::hex << snoop.addr << std::dec << " waiting "
         << (snoop.beats_received > 0 ? "remaining data beat(s)"
                                      : "SnpResp/SnpRespData");
    entries.push_back({cycle_ - snoop.fired_cycle, line.str()});
  }
  std::stable_sort(entries.begin(), entries.end(),
                   [](const Entry& a, const Entry& b) { return a.age > b.age; });
  const size_t shown = entries.size() < 4 ? entries.size() : 4;
  for (size_t i = 0; i < shown; ++i) {
    out << "; [" << entries[i].age << " cycles] " << entries[i].line;
  }
  if (entries.size() > shown) out << "; (+ " << (entries.size() - shown) << " more)";
  return out.str();
}

void ChiSnCore::fail(const std::string& message) {
  if (error_.empty()) error_ = message;
}

}  // namespace verification
}  // namespace cute
