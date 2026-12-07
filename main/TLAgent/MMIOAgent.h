#ifndef TLC_TEST_MMIOAGENT_H
#define TLC_TEST_MMIOAGENT_H

#include <array>
#include <cstdint>
#include <memory>
#include <unordered_map>
#include <unordered_set>

#include "BaseAgent.h"
#include "ULAgent.h"
#include "Bundle.h"
#include "../Utils/Common.h"


namespace tl_agent {

    class InflightMMIO {
    public:
        bool                                dataCheck;  // timely first in-flight
        paddr_t                             address;
        TLOpcodeA                           opcode;
        uint8_t                             size;
        uint8_t                             mask;
        uint64_t                            timeStamp;
        int                                 status;
        shared_tldata_t<DATASIZE_MMIO>      data;

    public:
        InflightMMIO(const TLLocalContext*  ctx,
                     bool                   dataCheck,
                     TLOpcodeA              opcode,
                     int                    status,
                     paddr_t                address,
                     uint8_t                size,
                     uint8_t                mask) noexcept;

        void updateStatus(const TLLocalContext* ctx, int status) noexcept;
    };

    class MMIOGlobalStatus {
    private:
        static constexpr uint64_t kPageShift = 12;
        static constexpr uint64_t kPageSize  = 1ULL << kPageShift;
        static constexpr uint64_t kPageMask  = kPageSize - 1;

        std::unordered_set<paddr_t> inflightAddress;
        // 8B-granule MMIO writes that left the A channel but whose AccessAck
        // has not returned yet (counted, so concurrent writers compose).
        std::unordered_map<paddr_t, int> pendingWrite;
        std::unordered_map<uint64_t, std::unique_ptr<std::array<uint8_t, kPageSize>>> pages;
        const TLLocalConfig*        tlcfg;

        uint8_t& accessByte(uint64_t offset) noexcept;
        uint8_t  readByte(uint64_t offset) const noexcept;

    public:
        uint64_t                    getVerified = 0;
        uint64_t                    getSkipped  = 0;

    public:
        MMIOGlobalStatus(const TLLocalConfig* tlcfg) noexcept;
        ~MMIOGlobalStatus() noexcept;

    public:
        void            setInflight(const TLLocalContext* ctx, paddr_t address);
        void            freeInflight(const TLLocalContext* ctx, paddr_t address);
        bool            isInflight(const TLLocalContext* ctx, paddr_t address) const noexcept;
        bool            isInflightGet(const TLLocalContext* ctx, paddr_t address) const noexcept;
        bool            isInflightPut(const TLLocalContext* ctx, paddr_t address) const noexcept;

        void            incPendingWrite(const TLLocalContext* ctx, paddr_t address);
        void            decPendingWrite(const TLLocalContext* ctx, paddr_t address);
        bool            hasPendingWrite(paddr_t address) const noexcept;

        void            updateData(const TLLocalContext* ctx, paddr_t address, uint8_t size, uint8_t mask, uint8_t* data);
        void            verifyData(const TLLocalContext* ctx, paddr_t address, uint8_t size, uint8_t mask, uint8_t* data) const;
    };

    class MMIOLocalStatus {
    private:
        std::unordered_map<uint64_t, std::shared_ptr<InflightMMIO>> inflight;
    
    public:
        void                            update(const TLLocalContext* ctx, uint64_t source, std::shared_ptr<InflightMMIO> mmio) noexcept;
        std::shared_ptr<InflightMMIO>   query(const TLLocalContext* ctx, uint64_t source) const;
        bool                            contains(const TLLocalContext* ctx, uint64_t source) const noexcept;
        bool                            empty() const noexcept { return inflight.empty(); }
        void                            erase(const TLLocalContext* ctx, uint64_t source);
        void                            clear() noexcept;
    };

    class MMIOAgent : public BaseAgent<DATASIZE_MMIO, DATASIZE_MMIO> {
    private:
        uint64_t* cycles;
        PendingTrans<BundleChannelA<ReqField, EchoField, DATASIZE_MMIO>> pendingA;
        PendingTrans<BundleChannelD<RespField, EchoField, DATASIZE_MMIO>> pendingD;
        MMIOGlobalStatus* globalStatus;
        MMIOLocalStatus* localStatus;

    public:
        MMIOAgent(TLLocalConfig* cfg, MMIOGlobalStatus* globalStatus, int id, unsigned int seed, uint64_t* cycles, unsigned limitSource = NR_SOURCEID_MMIO) noexcept;
        virtual ~MMIOAgent() noexcept;

        uint64_t    cycle() const noexcept override;

        Resp send_a     (std::shared_ptr<BundleChannelA<ReqField, EchoField, DATASIZE_MMIO>>&   a) override;
        void handle_b   (std::shared_ptr<BundleChannelB>&                                       b) override;
        Resp send_c     (std::shared_ptr<BundleChannelC<ReqField, EchoField, DATASIZE_MMIO>>&   c) override;
        void fire_a() override;
        void fire_b() override;
        void fire_c() override;
        void fire_d() override;
        void fire_e() override;
        void handle_channel() override;
        void update_signal() override;
        bool do_get             (paddr_t address, uint8_t size, uint8_t mask);
        bool do_putfulldata     (paddr_t address, shared_tldata_t<DATASIZE_MMIO> data);
        bool do_putpartialdata  (paddr_t address, uint8_t size, uint8_t mask, shared_tldata_t<DATASIZE_MMIO> data);
    
        void timeout_check() override;
        bool mainSys() const noexcept override;

        // True when no MMIO A request or D response is still outstanding.
        bool idle() const noexcept { return !pendingA.is_pending() && localStatus->empty(); }
    };
}

#endif // TLC_TEST_MMIOAGENT_H
