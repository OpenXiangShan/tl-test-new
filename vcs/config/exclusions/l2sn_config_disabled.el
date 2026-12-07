//======================================================================
// L2SN Config-Disabled Feature Coverage Exclusions (Line + Cond)
// Features disabled at TestTopMatrixL2SN elaboration (ECC=off, L2Flush=off, PrefetchReceiver-only).
//
// Resilience note: CHECKSUM headers are intentionally omitted so URG
// matches entries by signature across minor RTL edits. Always load with
// `urg -excl_strict` so covered objects can never be masked.
// Refresh after major Chisel/firtool refactors via:
//   python3 vcs/scripts/gen_coverage_exclusions.py ...
//======================================================================

MODULE: MSHR
ANNOTATION: "C1 [Config-Disabled]: TestTopMatrixL2SN.scala:352 / L2Param.scala:142 compiles with enableTagECC=false; tagErr is tied to 0."
Condition 24 "1369658545" "(tagErr ? 3'b0 : ((((_fwdCacheState_T | _fwdCacheState_T_1) | _fwdCacheState_T_3)) ? 3'b1 : ({1'b0, (_fwdPassDirty_T | _fwdPassDirty_T_1), 1'b0}))) 1 -1" (2 "1")
ANNOTATION: "C3 [Config-Disabled]: TestTopMatrixL2SN.scala:356-357 instantiates PrefetchReceiver only (no BOP/PBOP/TP/NL/MatrixPrefetcher); Prefetcher.scala:344-349 asserts PrefetchReceiver pfSource in {SMS(0x0a), Stream(0x0b), Stride(0x0c), Berti(0x0e)}."
Condition 111 "1545269310" "((req_reqSource == 5'h08) ? 4'h2 : ((req_reqSource == 5'h09) ? 4'h3 : ((req_reqSource == 5'h0a) ? 4'b1 : ((req_reqSource == 5'h0d) ? 4'h6 : ((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0))))))))) 1 -1" (2 "1")
Condition 112 "2836430173" "((req_reqSource == 5'h09) ? 4'h3 : ((req_reqSource == 5'h0a) ? 4'b1 : ((req_reqSource == 5'h0d) ? 4'h6 : ((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0)))))))) 1 -1" (2 "1")
Condition 114 "1621467293" "((req_reqSource == 5'h0d) ? 4'h6 : ((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0)))))) 1 -1" (2 "1")
Condition 118 "3171101208" "((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0)) 1 -1" (2 "1")
Condition 119 "3744086363" "((req_reqSource == 5'h16) ? 4'h9 : 4'b0) 1 -1" (2 "1")

MODULE: Directory
ANNOTATION: "C2 [Config-Disabled]: TestTopMatrixL2SN.scala:352 / L2Param.scala:120 compiles with enableL2Flush=false; req_s3_cmoAll is tied to 0."
Condition 3 "96902883" "(req_s3_cmoAll ? cmoWayOH_s3 : (hit_s3 ? ({hitVec_7, hitVec_6, hitVec_5, hitVec_4, hitVec_3, hitVec_2, hitVec_1, hitVec_0}) : finalReplOH)) 1 -1" (2 "1")

MODULE: Queue1_PrefetchResp
ANNOTATION: "C3 [Config-Disabled]: PrefetchResp pipeline is only enqueued when fromL2pft=req.needAck (BOP/PBOP only; Prefetcher.scala:130). Not reachable with PrefetchReceiver-only config."
Block 4 "135559023" "maybe_full <= do_enq;"

MODULE: Queue10_GrantBuffer_Anon
ANNOTATION: "C3 [Config-Disabled]: GrantBuffer.scala:275-290 pftRespQueue (flow=true) requires BOP/PBOP HintAck (needAck=true) AND resp.ready backpressure (PrefetchReceiver.scala:46 ties io.resp.ready:=true.B)."
Block 4 "2874028478" "enq_ptr_value <= ((enq_ptr_value == 4'h9) ? 4'b0 : (enq_ptr_value + 4'b1));"
Block 7 "1046105873" "deq_ptr_value <= ((deq_ptr_value == 4'h9) ? 4'b0 : (deq_ptr_value + 4'b1));"
Block 10 "3092959116" "maybe_full <= do_enq;"
Condition 1 "4139093036" "((enq_ptr_value == 4'h9) ? 4'b0 : ((enq_ptr_value + 4'b1))) 1 -1" (1 "0")
Condition 1 "4139093036" "((enq_ptr_value == 4'h9) ? 4'b0 : ((enq_ptr_value + 4'b1))) 1 -1" (2 "1")
Condition 2 "3358849068" "((deq_ptr_value == 4'h9) ? 4'b0 : ((deq_ptr_value + 4'b1))) 1 -1" (1 "0")
Condition 2 "3358849068" "((deq_ptr_value == 4'h9) ? 4'b0 : ((deq_ptr_value + 4'b1))) 1 -1" (2 "1")
Condition 3 "654865341" "(ptr_match ? (maybe_full ? 4'ha : 4'b0) : ((deq_ptr_value > enq_ptr_value) ? ((_ptr_diff_T - 4'h6)) : _ptr_diff_T)) 1 -1" (1 "0")
Condition 4 "4250409884" "(maybe_full ? 4'ha : 4'b0) 1 -1" (2 "1")
Condition 5 "3050130769" "((deq_ptr_value > enq_ptr_value) ? ((_ptr_diff_T - 4'h6)) : _ptr_diff_T) 1 -1" (1 "0")
Condition 5 "3050130769" "((deq_ptr_value > enq_ptr_value) ? ((_ptr_diff_T - 4'h6)) : _ptr_diff_T) 1 -1" (2 "1")

