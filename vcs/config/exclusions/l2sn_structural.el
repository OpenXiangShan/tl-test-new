//======================================================================
// L2SN Structural Unreachable Coverage Exclusions (Line + Cond)
// Mathematically/structurally unreachable RTL paths independent of build options.
//
// Resilience note: CHECKSUM headers are intentionally omitted so URG
// matches entries by signature across minor RTL edits. Always load with
// `urg -excl_strict` so covered objects can never be masked.
// Refresh after major Chisel/firtool refactors via:
//   python3 vcs/scripts/gen_coverage_exclusions.py ...
//======================================================================

MODULE: Arbiter3_CHIREQ
ANNOTATION: "S1 [Structural]: TXREQ.scala:75 (io.pipeReq.ready:=true.B) and TXRSP.scala:79 (io.pipeRsp.ready:=true.B) guarantee S3 always fires; S4/S5 arbiter inputs io_in_1/io_in_0 are never valid."
Condition 1 "1489651669" "(io_in_0_valid ? io_in_0_bits_tgtID : (io_in_1_valid ? io_in_1_bits_tgtID : io_in_2_bits_tgtID)) 1 -1" (2 "1")
Condition 2 "2009111943" "(io_in_1_valid ? io_in_1_bits_tgtID : io_in_2_bits_tgtID) 1 -1" (2 "1")
Condition 3 "281244878" "(io_in_0_valid ? io_in_0_bits_srcID : (io_in_1_valid ? io_in_1_bits_srcID : io_in_2_bits_srcID)) 1 -1" (2 "1")
Condition 4 "3689555452" "(io_in_1_valid ? io_in_1_bits_srcID : io_in_2_bits_srcID) 1 -1" (2 "1")
Condition 5 "390170319" "(io_in_0_valid ? io_in_0_bits_txnID : (io_in_1_valid ? io_in_1_bits_txnID : io_in_2_bits_txnID)) 1 -1" (2 "1")
Condition 6 "2802077828" "(io_in_1_valid ? io_in_1_bits_txnID : io_in_2_bits_txnID) 1 -1" (2 "1")
Condition 7 "3700283936" "(io_in_0_valid ? io_in_0_bits_opcode : (io_in_1_valid ? io_in_1_bits_opcode : io_in_2_bits_opcode)) 1 -1" (2 "1")
Condition 8 "1758215717" "(io_in_1_valid ? io_in_1_bits_opcode : io_in_2_bits_opcode) 1 -1" (2 "1")
Condition 9 "3948294893" "(io_in_0_valid ? io_in_0_bits_addr : (io_in_1_valid ? io_in_1_bits_addr : io_in_2_bits_addr)) 1 -1" (2 "1")
Condition 10 "2780309922" "(io_in_1_valid ? io_in_1_bits_addr : io_in_2_bits_addr) 1 -1" (2 "1")
Condition 11 "2620273515" "(io_in_0_valid ? io_in_0_bits_likelyshared : (io_in_1_valid ? io_in_1_bits_likelyshared : io_in_2_bits_likelyshared)) 1 -1" (2 "1")
Condition 12 "2329802177" "(io_in_1_valid ? io_in_1_bits_likelyshared : io_in_2_bits_likelyshared) 1 -1" (2 "1")
Condition 13 "651493474" "(io_in_0_valid ? io_in_0_bits_allowRetry : (io_in_1_valid ? io_in_1_bits_allowRetry : io_in_2_bits_allowRetry)) 1 -1" (2 "1")
Condition 14 "1426097328" "(io_in_1_valid ? io_in_1_bits_allowRetry : io_in_2_bits_allowRetry) 1 -1" (2 "1")
Condition 15 "757390660" "(io_in_0_valid ? io_in_0_bits_pCrdType : (io_in_1_valid ? io_in_1_bits_pCrdType : io_in_2_bits_pCrdType)) 1 -1" (2 "1")
Condition 16 "330917635" "(io_in_1_valid ? io_in_1_bits_pCrdType : io_in_2_bits_pCrdType) 1 -1" (2 "1")
Condition 17 "1296425985" "(io_in_0_valid ? io_in_0_bits_memAttr_allocate : (io_in_1_valid ? io_in_1_bits_memAttr_allocate : io_in_2_bits_memAttr_allocate)) 1 -1" (2 "1")
Condition 18 "438851088" "(io_in_1_valid ? io_in_1_bits_memAttr_allocate : io_in_2_bits_memAttr_allocate) 1 -1" (2 "1")
Condition 19 "3389906242" "(io_in_0_valid ? io_in_0_bits_memAttr_cacheable : (io_in_1_valid ? io_in_1_bits_memAttr_cacheable : io_in_2_bits_memAttr_cacheable)) 1 -1" (2 "1")
Condition 20 "3377706116" "(io_in_1_valid ? io_in_1_bits_memAttr_cacheable : io_in_2_bits_memAttr_cacheable) 1 -1" (2 "1")
Condition 21 "2131210685" "(io_in_0_valid ? io_in_0_bits_memAttr_device : (io_in_1_valid ? io_in_1_bits_memAttr_device : io_in_2_bits_memAttr_device)) 1 -1" (2 "1")
Condition 22 "2464357433" "(io_in_1_valid ? io_in_1_bits_memAttr_device : io_in_2_bits_memAttr_device) 1 -1" (2 "1")
Condition 23 "1005118252" "(io_in_0_valid ? io_in_0_bits_memAttr_ewa : (io_in_1_valid ? io_in_1_bits_memAttr_ewa : io_in_2_bits_memAttr_ewa)) 1 -1" (2 "1")
Condition 24 "4005039571" "(io_in_1_valid ? io_in_1_bits_memAttr_ewa : io_in_2_bits_memAttr_ewa) 1 -1" (2 "1")
Condition 25 "3116896487" "(io_in_0_valid ? io_in_0_bits_expCompAck : (io_in_1_valid ? io_in_1_bits_expCompAck : io_in_2_bits_expCompAck)) 1 -1" (2 "1")
Condition 26 "2402259545" "(io_in_1_valid ? io_in_1_bits_expCompAck : io_in_2_bits_expCompAck) 1 -1" (2 "1")

MODULE: Arbiter3_TaskBundle
ANNOTATION: "S1 [Structural]: TXREQ.scala:75 (io.pipeReq.ready:=true.B) and TXRSP.scala:79 (io.pipeRsp.ready:=true.B) guarantee S3 always fires; S4/S5 arbiter inputs io_in_1/io_in_0 are never valid."
Condition 1 "476895578" "(io_in_0_valid ? io_in_0_bits_txChannel : (io_in_1_valid ? io_in_1_bits_txChannel : io_in_2_bits_txChannel)) 1 -1" (2 "1")
Condition 2 "2907879509" "(io_in_1_valid ? io_in_1_bits_txChannel : io_in_2_bits_txChannel) 1 -1" (2 "1")
Condition 3 "1126073644" "(io_in_0_valid ? io_in_0_bits_denied : (io_in_1_valid ? io_in_1_bits_denied : io_in_2_bits_denied)) 1 -1" (2 "1")
Condition 4 "1669219888" "(io_in_1_valid ? io_in_1_bits_denied : io_in_2_bits_denied) 1 -1" (2 "1")
Condition 5 "1489651669" "(io_in_0_valid ? io_in_0_bits_tgtID : (io_in_1_valid ? io_in_1_bits_tgtID : io_in_2_bits_tgtID)) 1 -1" (2 "1")
Condition 6 "2009111943" "(io_in_1_valid ? io_in_1_bits_tgtID : io_in_2_bits_tgtID) 1 -1" (2 "1")
Condition 7 "281244878" "(io_in_0_valid ? io_in_0_bits_srcID : (io_in_1_valid ? io_in_1_bits_srcID : io_in_2_bits_srcID)) 1 -1" (2 "1")
Condition 8 "3689555452" "(io_in_1_valid ? io_in_1_bits_srcID : io_in_2_bits_srcID) 1 -1" (2 "1")
Condition 9 "390170319" "(io_in_0_valid ? io_in_0_bits_txnID : (io_in_1_valid ? io_in_1_bits_txnID : io_in_2_bits_txnID)) 1 -1" (2 "1")
Condition 10 "2802077828" "(io_in_1_valid ? io_in_1_bits_txnID : io_in_2_bits_txnID) 1 -1" (2 "1")
Condition 11 "3839801560" "(io_in_0_valid ? io_in_0_bits_dbID : (io_in_1_valid ? io_in_1_bits_dbID : io_in_2_bits_dbID)) 1 -1" (2 "1")
Condition 12 "2590755434" "(io_in_1_valid ? io_in_1_bits_dbID : io_in_2_bits_dbID) 1 -1" (2 "1")
Condition 13 "4222873586" "(io_in_0_valid ? io_in_0_bits_chiOpcode : (io_in_1_valid ? io_in_1_bits_chiOpcode : io_in_2_bits_chiOpcode)) 1 -1" (2 "1")
Condition 14 "3428628902" "(io_in_1_valid ? io_in_1_bits_chiOpcode : io_in_2_bits_chiOpcode) 1 -1" (2 "1")
Condition 15 "4154778804" "(io_in_0_valid ? io_in_0_bits_resp : (io_in_1_valid ? io_in_1_bits_resp : io_in_2_bits_resp)) 1 -1" (2 "1")
Condition 16 "947493578" "(io_in_1_valid ? io_in_1_bits_resp : io_in_2_bits_resp) 1 -1" (2 "1")
Condition 17 "534070887" "(io_in_0_valid ? io_in_0_bits_fwdState : (io_in_1_valid ? io_in_1_bits_fwdState : io_in_2_bits_fwdState)) 1 -1" (2 "1")
Condition 18 "1634914398" "(io_in_1_valid ? io_in_1_bits_fwdState : io_in_2_bits_fwdState) 1 -1" (2 "1")
Condition 19 "757390660" "(io_in_0_valid ? io_in_0_bits_pCrdType : (io_in_1_valid ? io_in_1_bits_pCrdType : io_in_2_bits_pCrdType)) 1 -1" (2 "1")
Condition 20 "330917635" "(io_in_1_valid ? io_in_1_bits_pCrdType : io_in_2_bits_pCrdType) 1 -1" (2 "1")
Condition 21 "186605427" "(io_in_0_valid ? io_in_0_bits_traceTag : (io_in_1_valid ? io_in_1_bits_traceTag : io_in_2_bits_traceTag)) 1 -1" (2 "1")
Condition 22 "1620826899" "(io_in_1_valid ? io_in_1_bits_traceTag : io_in_2_bits_traceTag) 1 -1" (2 "1")

MODULE: MSHR
ANNOTATION: "S2 [Structural]: MSHR.scala:79,1072-1090,1291-1297,1397-1444 FIRRTL cross-product of independent when() blocks updating dirResult.meta.state; nestedwb/sinkC (req_valid=1) is mutually exclusive with io_alloc_valid (req_valid=0) and replResp (w_replResp=0, hit=0)."
Block 238 "986369006" "dirResult_meta_state <= io_replResp_bits_meta_state;"
Block 250 "977276613" "dirResult_meta_state <= io_alloc_bits_dirResult_meta_state;"
Block 252 "1133618208" "dirResult_meta_state <= 2'b0;"
Block 255 "465572538" "dirResult_meta_state <= io_alloc_bits_dirResult_meta_state;"
Block 259 "3982267229" "dirResult_meta_state <= io_replResp_bits_meta_state;"
Block 261 "2278406275" "if (_GEN_57)"
Block 262 "347966417" "if (dirResult_meta_state[1])"
Block 263 "538150604" "dirResult_meta_state <= 2'h3;"
Block 265 "479448370" "if (_GEN_55)"
Block 266 "3792922196" "if (dirResult_meta_state[1])"
Block 267 "383374991" "dirResult_meta_state <= 2'h3;"
Block 269 "3511694283" "if (_GEN_48)"
Block 270 "652946781" "if (io_alloc_valid)"
Block 271 "1916692534" "dirResult_meta_state <= io_alloc_bits_dirResult_meta_state;"
Block 273 "200262355" "dirResult_meta_state <= 2'b0;"
Block 276 "2547862250" "dirResult_meta_state <= io_alloc_bits_dirResult_meta_state;"
Block 278 "3993821199" "dirResult_meta_state <= 2'b0;"
Block 285 "499424940" "dirResult_meta_state <= io_replResp_bits_meta_state;"
Block 288 "2327577726" "if (dirResult_meta_state[1])"
Block 289 "1446913028" "dirResult_meta_state <= 2'h3;"
Block 295 "3232203900" "if (_GEN_48)"
Block 296 "2461217184" "if (io_alloc_valid)"
Block 297 "3339090573" "dirResult_meta_state <= io_alloc_bits_dirResult_meta_state;"
Block 299 "3201814632" "dirResult_meta_state <= 2'b0;"
Block 302 "3521721058" "dirResult_meta_state <= io_alloc_bits_dirResult_meta_state;"
Block 318 "3088533614" "dirResult_meta_state <= io_alloc_bits_dirResult_meta_state;"
Block 320 "3251036811" "dirResult_meta_state <= 2'b0;"
ANNOTATION: "S3 [Structural]: MSHR.scala:1165-1199 / RXDAT.scala:34 RN-F RXDAT only receives CompData or DataSepResp; third opcode branch is unreachable."
Condition 11 "3391943182" "(_rxdatErrDataSepRespValid_T ? ((rxdatIsU | rxdatIsU_PD)) : _GEN_41) 1 -1" (1 "0")
ANNOTATION: "S4 [Structural]: MSHR.scala:745-754,836-844 TileLink Grow param only takes 0(NtoB)/1(NtoT)/2(BtoT); default branch of MuxLookup is unreachable."
Condition 73 "1954543756" "((req_param == 3'b0) ? _GEN_1 : req_param) 1 -1" (1 "0")
Condition 136 "3541299289" "((mp_grant_task_merge_task_param == 3'b0) ? _GEN_1 : mp_grant_task_merge_task_param) 1 -1" (1 "0")
ANNOTATION: "S5 [Structural]: MSHR.scala:542-550,1116-1140 CBOClean probes L1 toB and transitions dirResult.meta.state TRUNK->TIP on ProbeAck before mp_release fires."
Condition 94 "4022627916" "(_mp_release_task_mp_release_meta_state_T ? 2'h3 : dirResult_meta_state) 1 -1" (2 "1")

INSTANCE: tltest_vcs_tb.dut.l2_nodes.slices_0.mshrCtl.mshrs_15
ANNOTATION: "S6 [Structural]: MSHRCtl.scala:110-113,161-162 a_mshrFull=(pipeReqCount+mshrCount>=15) with low-index priority mshrSelector guarantees mshrs_15 can ONLY allocate Channel B (Snoop) requests; all Channel A paths in mshrs_15 are unreachable."
Block 206 "157054128" "req_traceTag <= io_resps_rxrsp_bits_traceTag;"
Block 208 "506800276" "req_traceTag <= (req_traceTag | io_resps_rxdat_bits_traceTag);"
Block 213 "2517149154" "dirResult_tag <= io_replResp_bits_tag;"
Block 223 "1149537796" "dirResult_way <= io_replResp_bits_way;"
Block 229 "421808142" "dirResult_meta_state <= 2'b0;"
Block 231 "237486675" "dirResult_meta_state <= {1'b0, (|dirResult_meta_state)};"
Block 234 "1671594589" "dirResult_meta_state <= 2'b0;"
Block 257 "1645328479" "dirResult_meta_state <= 2'b0;"
Block 258 "271336520" "if (_GEN_68)"
Block 260 "557758357" "if (io_resps_sinkC_valid)"
Block 274 "839980655" "if (_GEN_48)"
Block 275 "4190506828" "if (io_alloc_valid)"
Block 280 "1714004855" "if (_GEN_76)"
Block 281 "1799397156" "dirResult_meta_state <= 2'b0;"
Block 282 "2810630611" "if (_GEN_74)"
Block 283 "1174211139" "dirResult_meta_state <= 2'h3;"
Block 284 "1412483503" "if (_GEN_68)"
Block 286 "2710833731" "if (io_resps_sinkC_valid)"
Block 287 "1594538777" "if (_GEN_57)"
Block 291 "2211939294" "if (_GEN_55)"
Block 292 "4189957874" "if (dirResult_meta_state[1])"
Block 293 "4214007577" "dirResult_meta_state <= 2'h3;"
Block 300 "2886769088" "if (_GEN_48)"
Block 301 "1719812512" "if (io_alloc_valid)"
Block 304 "2822281223" "dirResult_meta_state <= 2'b0;"
Block 306 "2033612069" "dirResult_meta_state <= io_replResp_bits_meta_state;"
Block 316 "296156102" "if (_GEN_48)"
Block 317 "2438996098" "if (io_alloc_valid)"
Block 325 "1716486785" "dirResult_meta_state <= 2'b0;"
Block 327 "2433058280" "state_s_acquire <= (((~cmo_cbo) | state_s_acquire) | state_w_releaseack);"
Block 337 "4004476771" "req_released_chiOpcode <= mp_release_chiOpcode;"
Block 339 "3524850423" "retryTimes <= (retryTimes + 2'b1);"
Block 344 "1584591549" "backoffTimer <= 5'b0;"
Block 346 "1092013156" "backoffTimer <= (backoffTimer + 5'b1);"
Block 351 "1282525125" "pcrdtype <= io_resps_rxrsp_bits_pCrdType;"
Block 356 "1862387778" "mp_grant_task_merge_task_off <= io_aMergeTask_bits_off;"
Block 364 "3003666277" "tgtid_rcompack <= io_resps_rxrsp_bits_srcID;"
Block 366 "3100931685" "tgtid_rcompack <= io_resps_rxdat_bits_homeNID;"
Block 369 "1222059218" "tgtid_wcompack <= io_resps_rxrsp_bits_srcID;"
Block 372 "1689730699" "srcid_retryack <= io_resps_rxrsp_bits_srcID;"
Block 375 "3882782888" "acquire_ts <= timer;"
Block 378 "3570311763" "release_ts <= timer;"
Condition 6 "3699330215" "(_GEN_68 ? io_replResp_bits_meta_dirty : ((_GEN_52 | (_GEN_47 ? _GEN_40 : (release_valid1 ? ((~isEvict) & _GEN_40) : ((~mp_cbwrdata_valid) & _GEN_40)))))) 1 -1" (2 "1")
Condition 7 "2798476987" "(_GEN_68 ? io_replResp_bits_meta_clients : (((~(io_resps_sinkC_valid & _GEN_55)) & (io_alloc_valid ? io_alloc_bits_dirResult_meta_clients : dirResult_meta_clients)))) 1 -1" (2 "1")
Condition 8 "1722215259" "(_GEN_64 ? (io_resps_rxrsp_bits_resp == 3'h2) : (io_resps_rxdat_valid ? (_rxdatErrValid_T ? ((rxdatIsU | rxdatIsU_PD)) : (_rxdatErrDataSepRespValid_T ? ((rxdatIsU | rxdatIsU_PD)) : _GEN_41)) : _GEN_41)) 1 -1" (2 "1")
Condition 9 "3648801875" "(io_resps_rxdat_valid ? (_rxdatErrValid_T ? ((rxdatIsU | rxdatIsU_PD)) : (_rxdatErrDataSepRespValid_T ? ((rxdatIsU | rxdatIsU_PD)) : _GEN_41)) : _GEN_41) 1 -1" (2 "1")
Condition 10 "3723366643" "(_rxdatErrValid_T ? ((rxdatIsU | rxdatIsU_PD)) : (_rxdatErrDataSepRespValid_T ? ((rxdatIsU | rxdatIsU_PD)) : _GEN_41)) 1 -1" (1 "0")
Condition 10 "3723366643" "(_rxdatErrValid_T ? ((rxdatIsU | rxdatIsU_PD)) : (_rxdatErrDataSepRespValid_T ? ((rxdatIsU | rxdatIsU_PD)) : _GEN_41)) 1 -1" (2 "1")
Condition 11 "3391943182" "(_rxdatErrDataSepRespValid_T ? ((rxdatIsU | rxdatIsU_PD)) : _GEN_41) 1 -1" (2 "1")
Condition 13 "2844511129" "(((io_resps_rxdat_valid & _rxdatErrDataSepRespValid_T)) ? ((beatCnt - 1'b1)) : (((~io_alloc_valid) & beatCnt))) 1 -1" (2 "1")
Condition 15 "1909242261" "(((io_resps_rxrsp_valid & _rxrspErrValid_T)) ? (((_GEN_32 | _GEN_62) | _GEN_36)) : ((_GEN_62 | _GEN_36))) 1 -1" (2 "1")
Condition 16 "1153396374" "(io_resps_rxrsp_valid ? (_rxrspErrValid_T ? (((_GEN_32 | _GEN_63) | _GEN_38)) : ((_GEN_63 | _GEN_38))) : ((_GEN_31 | _GEN_38))) 1 -1" (2 "1")
Condition 17 "3466859832" "(_rxrspErrValid_T ? (((_GEN_32 | _GEN_63) | _GEN_38)) : ((_GEN_63 | _GEN_38))) 1 -1" (1 "0")
Condition 17 "3466859832" "(_rxrspErrValid_T ? (((_GEN_32 | _GEN_63) | _GEN_38)) : ((_GEN_63 | _GEN_38))) 1 -1" (2 "1")
Condition 18 "1677129857" "(_GEN_80 ? cmo_cbo : ((_GEN_68 | (_GEN_66 ? ((state_w_replResp | _denied_T_1) | _denied_T_3) : (_GEN_64 ? (state_w_replResp | (&io_resps_rxrsp_bits_respErr)) : (io_alloc_valid ? io_alloc_bits_state_w_replResp : state_w_replResp)))))) 1 -1" (2 "1")
Condition 19 "2248770844" "(_GEN_66 ? (((denied | _denied_T_1) | _denied_T_3)) : (_GEN_58 ? ((denied | io_resps_sinkC_bits_denied)) : (((~io_alloc_valid) & denied)))) 1 -1" (2 "1")
Condition 21 "2405863665" "(_GEN_66 ? ((corrupt | (rxdatErrValid & (((io_resps_rxdat_bits_respErr == 2'h2) | (&io_resps_rxdat_bits_respErr)) | io_resps_rxdat_bits_corrupt)))) : (_GEN_58 ? ((corrupt | io_resps_sinkC_bits_corrupt)) : (((~io_alloc_valid) & corrupt)))) 1 -1" (2 "1")
Condition 23 "1981449410" "(((io_resps_rxrsp_valid & _GEN_34)) ? io_resps_rxrsp_bits_traceTag : (((~io_alloc_valid) & cbWrDataTraceTag))) 1 -1" (2 "1")
Condition 26 "4208960635" "(((release_valid2 | _a_task_io_tasks_txreq_bits_opcode_T_1)) ? (release_valid2 ? req_released_chiOpcode : ({6'h04, (~req_cboClean)})) : ((((req_cboInval | req_acquirePerm) | req_putfull)) ? (req_cboInval ? 7'h0a : 7'h0c) : (req_needT ? 7'h07 : 7'h26))) 1 -1" (2 "1")
Condition 27 "3798042455" "(release_valid2 ? req_released_chiOpcode : ({6'h04, (~req_cboClean)})) 1 -1" (1 "0")
Condition 27 "3798042455" "(release_valid2 ? req_released_chiOpcode : ({6'h04, (~req_cboClean)})) 1 -1" (2 "1")
Condition 28 "3365524877" "((((req_cboInval | req_acquirePerm) | req_putfull)) ? (req_cboInval ? 7'h0a : 7'h0c) : (req_needT ? 7'h07 : 7'h26)) 1 -1" (2 "1")
Condition 29 "1236729707" "(req_cboInval ? 7'h0a : 7'h0c) 1 -1" (1 "0")
Condition 29 "1236729707" "(req_cboInval ? 7'h0a : 7'h0c) 1 -1" (2 "1")
Condition 30 "3459633714" "(req_needT ? 7'h07 : 7'h26) 1 -1" (1 "0")
Condition 31 "3738436626" "(cmo_cbo ? (req_cboClean ? 7'h17 : (((req_cboFlush & isWriteBackFull)) ? 7'h1b : 7'h0d)) : (isWriteBackFull ? 7'h1b : (isWriteEvictOrEvict ? 7'h42 : 7'h0d))) 1 -1" (2 "1")
Condition 32 "2536439508" "(req_cboClean ? 7'h17 : (((req_cboFlush & isWriteBackFull)) ? 7'h1b : 7'h0d)) 1 -1" (1 "0")
Condition 32 "2536439508" "(req_cboClean ? 7'h17 : (((req_cboFlush & isWriteBackFull)) ? 7'h1b : 7'h0d)) 1 -1" (2 "1")
Condition 33 "187118859" "(((req_cboFlush & isWriteBackFull)) ? 7'h1b : 7'h0d) 1 -1" (1 "0")
Condition 33 "187118859" "(((req_cboFlush & isWriteBackFull)) ? 7'h1b : 7'h0d) 1 -1" (2 "1")
Condition 36 "1022555404" "(((req_get | req_prefetch)) ? dirResult_meta_alias : req_alias) 1 -1" (2 "1")
Condition 37 "2593434571" "(_io_tasks_mainpipe_bits_T_2 ? (mp_grant_valid ? 3'b0 : (release_valid1 ? 3'b1 : 3'h4)) : (mp_probeack_valid ? (doRespData ? 3'h4 : 3'h2) : ({mp_dct_valid, 2'b0}))) 1 -1" (2 "1")
Condition 38 "2514539582" "(mp_grant_valid ? 3'b0 : (release_valid1 ? 3'b1 : 3'h4)) 1 -1" (1 "0")
Condition 38 "2514539582" "(mp_grant_valid ? 3'b0 : (release_valid1 ? 3'b1 : 3'h4)) 1 -1" (2 "1")
Condition 39 "2167559730" "(release_valid1 ? 3'b1 : 3'h4) 1 -1" (1 "0")
Condition 39 "2167559730" "(release_valid1 ? 3'b1 : 3'h4) 1 -1" (2 "1")
Condition 42 "1637305248" "(_io_tasks_mainpipe_bits_T_2 ? (mp_grant_valid ? _GEN_0 : 4'h6) : 4'b0) 1 -1" (2 "1")
Condition 43 "3617748311" "(mp_grant_valid ? _GEN_0 : 4'h6) 1 -1" (1 "0")
Condition 43 "3617748311" "(mp_grant_valid ? _GEN_0 : 4'h6) 1 -1" (2 "1")
Condition 44 "4082701249" "(_io_tasks_mainpipe_bits_T_2 ? (mp_grant_valid ? 7'b0 : (release_valid1 ? mp_release_chiOpcode : 7'h02)) : (mp_probeack_valid ? ({2'b0,(((&_mp_probeack_task_mp_probeack_chiOpcode_T_1)) ? 5'h06 : ((_mp_probeack_task_mp_probeack_chiOpcode_T_1 == 2'b1) ? 5'b1 : ({1'b0, (_mp_probeack_task_mp_probeack_chiOpcode_T_1 == 2'h2), 3'b1})))}) : ({4'b0, mp_dct_valid, 2'b0}))) 1 -1" (2 "1")
Condition 45 "1888834858" "(mp_grant_valid ? 7'b0 : (release_valid1 ? mp_release_chiOpcode : 7'h02)) 1 -1" (1 "0")
Condition 45 "1888834858" "(mp_grant_valid ? 7'b0 : (release_valid1 ? mp_release_chiOpcode : 7'h02)) 1 -1" (2 "1")
Condition 46 "4011703270" "(release_valid1 ? mp_release_chiOpcode : 7'h02) 1 -1" (1 "0")
Condition 46 "4011703270" "(release_valid1 ? mp_release_chiOpcode : 7'h02) 1 -1" (2 "1")
Condition 51 "1324790939" "(_io_tasks_mainpipe_bits_T_2 ? (_GEN_3 ? 3'b0 : ((metaChi | {dirResult_meta_dirty, 2'b0}))) : (mp_probeack_valid ? ((((_mp_probeack_task_mp_probeack_dsWen_T | snpToB) ? {2'b0, (~(_mp_probeack_task_mp_probeack_dsWen_T | req_snpHitReleaseToInval))} : ((_mp_probeack_task_mp_probeack_meta_x5_T_14 | _mp_probeack_task_mp_probeack_meta_x6_T_1) ? (req_snpHitReleaseToInval ? 3'b0 : (req_snpHitReleaseToClean ? (req_snpHitReleaseMeta_dirty ? 3'b1 : metaChi) : (dirResult_meta_dirty ? 3'h2 : metaChi))) : (((((req_chiOpcode == 7'h0b) | (req_chiOpcode == 7'h0c)) | _respCacheState_T_12) ? dirResult_meta_dirty : dirResult_meta_state[1]) ? 3'h2 : metaChi))) | {(((hitDirtyOrWriteDirty & (~tagErr)) & (((((snpToB | _respPassDirty_T_2) | _respPassDirty_T_4) | _mp_probeack_task_mp_probeack_meta_x5_T_6) | _respPassDirty_T_8) | _respPassDirty_T_10)) | (hitWriteDirty & _mp_probeack_task_mp_probeack_meta_x6_T_1)), 2'b0})) : (mp_dct_valid ? ((fwdCacheState | _mp_dct_task_mp_dct_resp_T)) : 3'b0))) 1 -1" (2 "1")
Condition 52 "1056952047" "(_GEN_3 ? 3'b0 : ((metaChi | {dirResult_meta_dirty, 2'b0}))) 1 -1" (1 "0")
Condition 52 "1056952047" "(_GEN_3 ? 3'b0 : ((metaChi | {dirResult_meta_dirty, 2'b0}))) 1 -1" (2 "1")
Condition 58 "1466629312" "(release_valid2 ? dirResult_tag : req_tag) 1 -1" (2 "1")
Condition 60 "3901512180" "(release_valid2 ? (req_released_chiOpcode == 7'h42) : ((~cmo_cbo))) 1 -1" (2 "1")
Condition 61 "852805583" "(wcompack_valid ? tgtid_wcompack : tgtid_rcompack) 1 -1" (2 "1")
Condition 62 "3140760473" "(wcompack_valid ? txnid_wcompack : txnid_rcompack) 1 -1" (2 "1")
Condition 64 "1855043880" "(((((req_get | req_cboClean) & dirResult_hit) & _mp_release_task_mp_release_meta_state_T)) ? 2'b1 : 2'h2) 1 -1" (2 "1")
Condition 67 "1400467250" "(_GEN_5 ? req_tag : dirResult_tag) 1 -1" (1 "0")
Condition 68 "1587827421" "(_GEN_5 ? req_off : 6'b0) 1 -1" (1 "0")
Condition 69 "4091775277" "(_GEN_6 ? mp_grant_alias : 2'b0) 1 -1" (2 "1")
Condition 70 "2208480654" "(_io_tasks_mainpipe_bits_T_2 ? (mp_grant_valid ? ((((((req_putfull | req_get) | req_prefetch) | (req_param == 3'b1)) | (req_param == 3'h2))) ? 3'b0 : ((req_param == 3'b0) ? _GEN_1 : req_param)) : (release_valid1 ? (cmo_cbo ? (req_cboClean ? 3'b0 : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) : 3'b0)) : 3'b0) 1 -1" (2 "1")
Condition 71 "1439461931" "(mp_grant_valid ? ((((((req_putfull | req_get) | req_prefetch) | (req_param == 3'b1)) | (req_param == 3'h2))) ? 3'b0 : ((req_param == 3'b0) ? _GEN_1 : req_param)) : (release_valid1 ? (cmo_cbo ? (req_cboClean ? 3'b0 : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) : 3'b0)) 1 -1" (1 "0")
Condition 71 "1439461931" "(mp_grant_valid ? ((((((req_putfull | req_get) | req_prefetch) | (req_param == 3'b1)) | (req_param == 3'h2))) ? 3'b0 : ((req_param == 3'b0) ? _GEN_1 : req_param)) : (release_valid1 ? (cmo_cbo ? (req_cboClean ? 3'b0 : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) : 3'b0)) 1 -1" (2 "1")
Condition 72 "3730946162" "((((((req_putfull | req_get) | req_prefetch) | (req_param == 3'b1)) | (req_param == 3'h2))) ? 3'b0 : ((req_param == 3'b0) ? _GEN_1 : req_param)) 1 -1" (1 "0")
Condition 72 "3730946162" "((((((req_putfull | req_get) | req_prefetch) | (req_param == 3'b1)) | (req_param == 3'h2))) ? 3'b0 : ((req_param == 3'b0) ? _GEN_1 : req_param)) 1 -1" (2 "1")
Condition 73 "1954543756" "((req_param == 3'b0) ? _GEN_1 : req_param) 1 -1" (2 "1")
Condition 74 "418885862" "(release_valid1 ? (cmo_cbo ? (req_cboClean ? 3'b0 : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) : 3'b0) 1 -1" (1 "0")
Condition 74 "418885862" "(release_valid1 ? (cmo_cbo ? (req_cboClean ? 3'b0 : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) : 3'b0) 1 -1" (2 "1")
Condition 75 "1648921736" "(cmo_cbo ? (req_cboClean ? 3'b0 : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) 1 -1" (1 "0")
Condition 75 "1648921736" "(cmo_cbo ? (req_cboClean ? 3'b0 : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) 1 -1" (2 "1")
Condition 76 "1210790661" "(req_cboClean ? 3'b0 : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) 1 -1" (1 "0")
Condition 76 "1210790661" "(req_cboClean ? 3'b0 : (dirResult_meta_state[1] ? 3'b1 : 3'h2)) 1 -1" (2 "1")
Condition 77 "3497131600" "(dirResult_meta_state[1] ? 3'b1 : 3'h2) 1 -1" (1 "0")
Condition 77 "3497131600" "(dirResult_meta_state[1] ? 3'b1 : 3'h2) 1 -1" (2 "1")
Condition 78 "1977907147" "(dirResult_meta_state[1] ? 3'b1 : 3'h2) 1 -1" (1 "0")
Condition 78 "1977907147" "(dirResult_meta_state[1] ? 3'b1 : 3'h2) 1 -1" (2 "1")
Condition 79 "3181198132" "(_GEN_6 ? 3'b0 : 3'h6) 1 -1" (2 "1")
Condition 80 "3077669267" "(_GEN_6 ? req_sourceId : 6'b0) 1 -1" (2 "1")
Condition 81 "1848944098" "(_io_tasks_mainpipe_bits_T_2 ? (mp_grant_valid ? (((~req_putfull) & ((dirResult_hit & req_get) | (req_aliasTask & (~(_mp_grant_task_mp_grant_useProbeData_T_2 & req_needT)))))) : ((release_valid1 & cmo_cbo))) : ((mp_probeack_valid | mp_dct_valid))) 1 -1" (2 "1")
Condition 82 "2418805337" "(mp_grant_valid ? (((~req_putfull) & ((dirResult_hit & req_get) | (req_aliasTask & (~(_mp_grant_task_mp_grant_useProbeData_T_2 & req_needT)))))) : ((release_valid1 & cmo_cbo))) 1 -1" (1 "0")
Condition 82 "2418805337" "(mp_grant_valid ? (((~req_putfull) & ((dirResult_hit & req_get) | (req_aliasTask & (~(_mp_grant_task_mp_grant_useProbeData_T_2 & req_needT)))))) : ((release_valid1 & cmo_cbo))) 1 -1" (2 "1")
Condition 83 "696453680" "(_io_tasks_mainpipe_bits_T_2 ? (((~mp_grant_valid) & ((~release_valid1) | (cmo_cbo & (req_cboClean | (req_cboFlush & isWriteBackFull)))))) : (mp_probeack_valid ? ((doRespData | mp_probeack_dsWen)) : mp_dct_valid)) 1 -1" (2 "1")
Condition 85 "1476787256" "(_io_tasks_mainpipe_bits_T_2 ? ((mp_grant_valid & ((req_putfull | gotDirty) | hitDirty))) : (((mp_probeack_valid & (~tagErr)) & ((~((((((~dirResult_hit) | (~dirResult_meta_dirty)) | snpToN) | snpToB) | _mp_probeack_task_mp_probeack_meta_x5_T_6) | ((_mp_probeack_task_mp_probeack_meta_x5_T_14 | _mp_probeack_task_mp_probeack_meta_x6_T_1) & req_snpHitReleaseToClean))) | ((_mp_probeack_task_mp_probeack_meta_x5_T_14 | _mp_probeack_task_mp_probeack_meta_x6_T_1) & probeDirty))))) 1 -1" (2 "1")
Condition 86 "2402287511" "(_io_tasks_mainpipe_bits_T_2 ? (mp_grant_valid ? (req_putfull ? 2'h3 : (req_get ? ({(dirResult_hit ? dirResult_meta_state[1] : req_promoteT),1'b1}) : (((req_promoteT | req_needT)) ? ({1'b1, req_prefetch}) : 2'b1))) : (_GEN_2 ? (_mp_release_task_mp_release_meta_state_T ? 2'h3 : dirResult_meta_state) : 2'b0)) : (mp_probeack_valid ? (_mp_probeack_task_mp_probeack_dsWen_T ? 2'b0 : (((snpToB | (_mp_probeack_task_mp_probeack_meta_x6_T_1 & hitWriteClean))) ? 2'b1 : dirResult_meta_state)) : (mp_dct_valid ? 2'b0 : 2'h3))) 1 -1" (2 "1")
Condition 87 "3425661762" "(mp_grant_valid ? (req_putfull ? 2'h3 : (req_get ? ({(dirResult_hit ? dirResult_meta_state[1] : req_promoteT),1'b1}) : (((req_promoteT | req_needT)) ? ({1'b1, req_prefetch}) : 2'b1))) : (_GEN_2 ? (_mp_release_task_mp_release_meta_state_T ? 2'h3 : dirResult_meta_state) : 2'b0)) 1 -1" (1 "0")
Condition 87 "3425661762" "(mp_grant_valid ? (req_putfull ? 2'h3 : (req_get ? ({(dirResult_hit ? dirResult_meta_state[1] : req_promoteT),1'b1}) : (((req_promoteT | req_needT)) ? ({1'b1, req_prefetch}) : 2'b1))) : (_GEN_2 ? (_mp_release_task_mp_release_meta_state_T ? 2'h3 : dirResult_meta_state) : 2'b0)) 1 -1" (2 "1")
Condition 88 "1682444455" "(req_putfull ? 2'h3 : (req_get ? ({(dirResult_hit ? dirResult_meta_state[1] : req_promoteT),1'b1}) : (((req_promoteT | req_needT)) ? ({1'b1, req_prefetch}) : 2'b1))) 1 -1" (1 "0")
Condition 88 "1682444455" "(req_putfull ? 2'h3 : (req_get ? ({(dirResult_hit ? dirResult_meta_state[1] : req_promoteT),1'b1}) : (((req_promoteT | req_needT)) ? ({1'b1, req_prefetch}) : 2'b1))) 1 -1" (2 "1")
Condition 89 "1965486894" "(req_get ? ({(dirResult_hit ? dirResult_meta_state[1] : req_promoteT),1'b1}) : (((req_promoteT | req_needT)) ? ({1'b1, req_prefetch}) : 2'b1)) 1 -1" (1 "0")
Condition 89 "1965486894" "(req_get ? ({(dirResult_hit ? dirResult_meta_state[1] : req_promoteT),1'b1}) : (((req_promoteT | req_needT)) ? ({1'b1, req_prefetch}) : 2'b1)) 1 -1" (2 "1")
Condition 91 "1886961256" "(dirResult_hit ? dirResult_meta_state[1] : req_promoteT) 1 -1" (1 "0")
Condition 91 "1886961256" "(dirResult_hit ? dirResult_meta_state[1] : req_promoteT) 1 -1" (2 "1")
Condition 92 "3819058995" "(((req_promoteT | req_needT)) ? ({1'b1, req_prefetch}) : 2'b1) 1 -1" (1 "0")
Condition 92 "3819058995" "(((req_promoteT | req_needT)) ? ({1'b1, req_prefetch}) : 2'b1) 1 -1" (2 "1")
Condition 93 "13655047" "(_GEN_2 ? (_mp_release_task_mp_release_meta_state_T ? 2'h3 : dirResult_meta_state) : 2'b0) 1 -1" (1 "0")
Condition 93 "13655047" "(_GEN_2 ? (_mp_release_task_mp_release_meta_state_T ? 2'h3 : dirResult_meta_state) : 2'b0) 1 -1" (2 "1")
Condition 94 "4022627916" "(_mp_release_task_mp_release_meta_state_T ? 2'h3 : dirResult_meta_state) 1 -1" (1 "0")
Condition 99 "1210441978" "(_io_tasks_mainpipe_bits_T_2 ? (mp_grant_valid ? (((~req_putfull) & (req_prefetch ? (dirResult_hit & dirResult_meta_clients) : (~(req_get & ((~dirResult_hit) | (~dirResult_meta_clients))))))) : ((_GEN_2 & dirResult_meta_clients))) : (mp_probeack_valid ? ((dirResult_meta_clients & (~snpToN))) : (((~mp_dct_valid) & dirResult_meta_clients)))) 1 -1" (2 "1")
Condition 100 "1310966266" "(mp_grant_valid ? (((~req_putfull) & (req_prefetch ? (dirResult_hit & dirResult_meta_clients) : (~(req_get & ((~dirResult_hit) | (~dirResult_meta_clients))))))) : ((_GEN_2 & dirResult_meta_clients))) 1 -1" (1 "0")
Condition 100 "1310966266" "(mp_grant_valid ? (((~req_putfull) & (req_prefetch ? (dirResult_hit & dirResult_meta_clients) : (~(req_get & ((~dirResult_hit) | (~dirResult_meta_clients))))))) : ((_GEN_2 & dirResult_meta_clients))) 1 -1" (2 "1")
Condition 102 "2845057124" "(_io_tasks_mainpipe_bits_T_2 ? (mp_grant_valid ? mp_grant_alias : (_GEN_2 ? dirResult_meta_alias : 2'b0)) : (((mp_probeack_valid | (~mp_dct_valid))) ? dirResult_meta_alias : 2'b0)) 1 -1" (2 "1")
Condition 103 "812398325" "(mp_grant_valid ? mp_grant_alias : (_GEN_2 ? dirResult_meta_alias : 2'b0)) 1 -1" (1 "0")
Condition 103 "812398325" "(mp_grant_valid ? mp_grant_alias : (_GEN_2 ? dirResult_meta_alias : 2'b0)) 1 -1" (2 "1")
Condition 104 "87877874" "(_GEN_2 ? dirResult_meta_alias : 2'b0) 1 -1" (1 "0")
Condition 104 "87877874" "(_GEN_2 ? dirResult_meta_alias : 2'b0) 1 -1" (2 "1")
Condition 106 "1811673265" "(_io_tasks_mainpipe_bits_T_2 ? (mp_grant_valid ? ((req_prefetch | (dirResult_hit & dirResult_meta_prefetch))) : ((_GEN_2 & dirResult_meta_prefetch))) : (mp_probeack_valid ? (((~snpToN) & dirResult_meta_prefetch)) : (((~mp_dct_valid) & dirResult_meta_prefetch)))) 1 -1" (2 "1")
Condition 107 "247493733" "(mp_grant_valid ? ((req_prefetch | (dirResult_hit & dirResult_meta_prefetch))) : ((_GEN_2 & dirResult_meta_prefetch))) 1 -1" (1 "0")
Condition 107 "247493733" "(mp_grant_valid ? ((req_prefetch | (dirResult_hit & dirResult_meta_prefetch))) : ((_GEN_2 & dirResult_meta_prefetch))) 1 -1" (2 "1")
Condition 109 "307287112" "(_io_tasks_mainpipe_bits_T_2 ? (mp_grant_valid ? ((req_reqSource == 5'h08) ? 4'h2 : ((req_reqSource == 5'h09) ? 4'h3 : ((req_reqSource == 5'h0a) ? 4'b1 : ((req_reqSource == 5'h0d) ? 4'h6 : ((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0))))))))) : (_GEN_2 ? dirResult_meta_prefetchSrc : 4'b0)) : (_GEN_4 ? 4'b0 : dirResult_meta_prefetchSrc)) 1 -1" (2 "1")
Condition 110 "3147106896" "(mp_grant_valid ? ((req_reqSource == 5'h08) ? 4'h2 : ((req_reqSource == 5'h09) ? 4'h3 : ((req_reqSource == 5'h0a) ? 4'b1 : ((req_reqSource == 5'h0d) ? 4'h6 : ((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0))))))))) : (_GEN_2 ? dirResult_meta_prefetchSrc : 4'b0)) 1 -1" (1 "0")
Condition 110 "3147106896" "(mp_grant_valid ? ((req_reqSource == 5'h08) ? 4'h2 : ((req_reqSource == 5'h09) ? 4'h3 : ((req_reqSource == 5'h0a) ? 4'b1 : ((req_reqSource == 5'h0d) ? 4'h6 : ((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0))))))))) : (_GEN_2 ? dirResult_meta_prefetchSrc : 4'b0)) 1 -1" (2 "1")
Condition 111 "1545269310" "((req_reqSource == 5'h08) ? 4'h2 : ((req_reqSource == 5'h09) ? 4'h3 : ((req_reqSource == 5'h0a) ? 4'b1 : ((req_reqSource == 5'h0d) ? 4'h6 : ((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0))))))))) 1 -1" (1 "0")
Condition 112 "2836430173" "((req_reqSource == 5'h09) ? 4'h3 : ((req_reqSource == 5'h0a) ? 4'b1 : ((req_reqSource == 5'h0d) ? 4'h6 : ((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0)))))))) 1 -1" (1 "0")
Condition 113 "3137801408" "((req_reqSource == 5'h0a) ? 4'b1 : ((req_reqSource == 5'h0d) ? 4'h6 : ((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0))))))) 1 -1" (1 "0")
Condition 113 "3137801408" "((req_reqSource == 5'h0a) ? 4'b1 : ((req_reqSource == 5'h0d) ? 4'h6 : ((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0))))))) 1 -1" (2 "1")
Condition 114 "1621467293" "((req_reqSource == 5'h0d) ? 4'h6 : ((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0)))))) 1 -1" (1 "0")
Condition 115 "2727195556" "((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0))))) 1 -1" (1 "0")
Condition 115 "2727195556" "((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0))))) 1 -1" (2 "1")
Condition 116 "1071687189" "((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0)))) 1 -1" (1 "0")
Condition 116 "1071687189" "((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0)))) 1 -1" (2 "1")
Condition 117 "695043242" "((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0))) 1 -1" (1 "0")
Condition 117 "695043242" "((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0))) 1 -1" (2 "1")
Condition 118 "3171101208" "((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0)) 1 -1" (1 "0")
Condition 119 "3744086363" "((req_reqSource == 5'h16) ? 4'h9 : 4'b0) 1 -1" (1 "0")
Condition 120 "3417299753" "(_GEN_2 ? dirResult_meta_prefetchSrc : 4'b0) 1 -1" (1 "0")
Condition 120 "3417299753" "(_GEN_2 ? dirResult_meta_prefetchSrc : 4'b0) 1 -1" (2 "1")
Condition 122 "2749789258" "(_io_tasks_mainpipe_bits_T_2 ? (mp_grant_valid ? (((req_putfull | req_acquire) | req_get)) : ((_GEN_2 & dirResult_meta_accessed))) : (mp_probeack_valid ? (((~snpToN) & dirResult_meta_accessed)) : (((~mp_dct_valid) & dirResult_meta_accessed)))) 1 -1" (2 "1")
Condition 123 "2455848573" "(mp_grant_valid ? (((req_putfull | req_acquire) | req_get)) : ((_GEN_2 & dirResult_meta_accessed))) 1 -1" (1 "0")
Condition 123 "2455848573" "(mp_grant_valid ? (((req_putfull | req_acquire) | req_get)) : ((_GEN_2 & dirResult_meta_accessed))) 1 -1" (2 "1")
Condition 125 "229752188" "(_io_tasks_mainpipe_bits_T_2 ? ((((~mp_grant_valid) & _GEN_2) & dirResult_meta_tagErr)) : (((~_GEN_4) & dirResult_meta_tagErr))) 1 -1" (2 "1")
Condition 126 "2432661766" "(_io_tasks_mainpipe_bits_T_2 ? ((((~mp_grant_valid) & _GEN_2) & dirResult_meta_dataErr)) : (((~_GEN_4) & dirResult_meta_dataErr))) 1 -1" (2 "1")
Condition 127 "218259432" "(_io_tasks_mainpipe_bits_T_2 ? (mp_grant_valid ? (((~cmo_cbo) & (~denied))) : ((release_valid1 & cmo_cbo))) : (mp_probeack_valid ? ((~req_snpHitReleaseToInval)) : ((~mp_dct_valid)))) 1 -1" (2 "1")
Condition 128 "4230101023" "(mp_grant_valid ? (((~cmo_cbo) & (~denied))) : ((release_valid1 & cmo_cbo))) 1 -1" (1 "0")
Condition 128 "4230101023" "(mp_grant_valid ? (((~cmo_cbo) & (~denied))) : ((release_valid1 & cmo_cbo))) 1 -1" (2 "1")
Condition 130 "3312334521" "(_io_tasks_mainpipe_bits_T_2 ? (mp_grant_valid ? ((((req_putfull | gotGrantData) | (probeDirty & (req_get | req_aliasTask))) & (~denied))) : ((release_valid1 & (cmo_cbo ? probeDirty : (req_opcode != 4'h7))))) : ((mp_probeack_valid & mp_probeack_dsWen))) 1 -1" (2 "1")
Condition 131 "1963438438" "(mp_grant_valid ? ((((req_putfull | gotGrantData) | (probeDirty & (req_get | req_aliasTask))) & (~denied))) : ((release_valid1 & (cmo_cbo ? probeDirty : (req_opcode != 4'h7))))) 1 -1" (1 "0")
Condition 131 "1963438438" "(mp_grant_valid ? ((((req_putfull | gotGrantData) | (probeDirty & (req_get | req_aliasTask))) & (~denied))) : ((release_valid1 & (cmo_cbo ? probeDirty : (req_opcode != 4'h7))))) 1 -1" (2 "1")
Condition 132 "1326428769" "(_GEN_6 ? mp_grant_task_merge_task_off : 6'b0) 1 -1" (2 "1")
Condition 133 "2624928401" "(_GEN_6 ? mp_grant_task_merge_task_alias : 2'b0) 1 -1" (2 "1")
Condition 134 "88445445" "(_GEN_6 ? _GEN[mp_grant_task_merge_task_opcode][2:0] : 3'b0) 1 -1" (2 "1")
Condition 135 "4210156473" "(((((~_GEN_6) | (mp_grant_task_merge_task_param == 3'b1)) | (mp_grant_task_merge_task_param == 3'h2))) ? 3'b0 : ((mp_grant_task_merge_task_param == 3'b0) ? _GEN_1 : mp_grant_task_merge_task_param)) 1 -1" (1 "0")
Condition 136 "3541299289" "((mp_grant_task_merge_task_param == 3'b0) ? _GEN_1 : mp_grant_task_merge_task_param) 1 -1" (2 "1")
Condition 137 "1879516257" "(_GEN_6 ? mp_grant_task_merge_task_sourceId : 6'b0) 1 -1" (2 "1")
Condition 138 "146895421" "(_GEN_6 ? (((((req_promoteT | (~mp_grant_task_merge_task_opcode[2])) | ((mp_grant_task_merge_task_opcode == 4'h5) & (mp_grant_task_merge_task_param == 3'b1))) | (((mp_grant_task_merge_task_opcode == 4'h6) | (mp_grant_task_merge_task_opcode == 4'h7)) & (|mp_grant_task_merge_task_param)))) ? 2'h2 : 2'b1) : 2'b0) 1 -1" (2 "1")
Condition 139 "1734446784" "(((((req_promoteT | (~mp_grant_task_merge_task_opcode[2])) | ((mp_grant_task_merge_task_opcode == 4'h5) & (mp_grant_task_merge_task_param == 3'b1))) | (((mp_grant_task_merge_task_opcode == 4'h6) | (mp_grant_task_merge_task_opcode == 4'h7)) & (|mp_grant_task_merge_task_param)))) ? 2'h2 : 2'b1) 1 -1" (1 "0")
Condition 139 "1734446784" "(((((req_promoteT | (~mp_grant_task_merge_task_opcode[2])) | ((mp_grant_task_merge_task_opcode == 4'h5) & (mp_grant_task_merge_task_param == 3'b1))) | (((mp_grant_task_merge_task_opcode == 4'h6) | (mp_grant_task_merge_task_opcode == 4'h7)) & (|mp_grant_task_merge_task_param)))) ? 2'h2 : 2'b1) 1 -1" (2 "1")
Condition 140 "2009029336" "(_GEN_6 ? mp_grant_task_merge_task_alias : 2'b0) 1 -1" (2 "1")
Condition 141 "2548685533" "(_GEN_6 ? mp_grant_task_merge_task_matrixPrefetchTag : 20'b0) 1 -1" (2 "1")
Condition 142 "3163854689" "(_io_tasks_mainpipe_bits_T_2 ? 8'b0 : req_snpHitReleaseIdx) 1 -1" (2 "1")
Condition 146 "2795173551" "(_io_tasks_mainpipe_bits_T_2 ? (_GEN_3 ? 11'b0 : tgtid_wcompack) : (mp_probeack_valid ? req_srcID : (mp_dct_valid ? req_fwdNID : 11'b0))) 1 -1" (2 "1")
Condition 147 "1373741978" "(_GEN_3 ? 11'b0 : tgtid_wcompack) 1 -1" (1 "0")
Condition 147 "1373741978" "(_GEN_3 ? 11'b0 : tgtid_wcompack) 1 -1" (2 "1")
Condition 150 "2999630728" "(_io_tasks_mainpipe_bits_T_2 ? (mp_grant_valid ? 12'b0 : (release_valid1 ? io_tasks_txreq_bits_txnID_0 : txnid_wcompack)) : (mp_probeack_valid ? req_txnID : (mp_dct_valid ? req_fwdTxnID : 12'b0))) 1 -1" (2 "1")
Condition 151 "2341804473" "(mp_grant_valid ? 12'b0 : (release_valid1 ? io_tasks_txreq_bits_txnID_0 : txnid_wcompack)) 1 -1" (1 "0")
Condition 151 "2341804473" "(mp_grant_valid ? 12'b0 : (release_valid1 ? io_tasks_txreq_bits_txnID_0 : txnid_wcompack)) 1 -1" (2 "1")
Condition 152 "284512675" "(release_valid1 ? io_tasks_txreq_bits_txnID_0 : txnid_wcompack) 1 -1" (1 "0")
Condition 152 "284512675" "(release_valid1 ? io_tasks_txreq_bits_txnID_0 : txnid_wcompack) 1 -1" (2 "1")
Condition 157 "683689906" "(_io_tasks_mainpipe_bits_T_2 ? (((~mp_grant_valid) & req_retToSrc)) : ((mp_probeack_valid & req_retToSrc))) 1 -1" (2 "1")
Condition 158 "1352492456" "(_io_tasks_mainpipe_bits_T_2 ? (((~_GEN_3) & cbWrDataTraceTag)) : ((_GEN_4 & req_traceTag))) 1 -1" (2 "1")

MODULE: MSHRCtl
ANNOTATION: "S7 [Structural]: MSHRCtl.scala:166-169 / MSHR.scala:276-281 mshrs_15 is Snoop-only and never asserts tasks.txreq.valid or tasks.txrsp.valid (CompAck); ArbPerf wait counters for index 15 are unreachable."
Block 96 "3180287155" "if (((_mshrs_15_io_tasks_txreq_valid & (~_txreq_arb_io_in_15_ready)) & io_toTXREQ_ready))"
Block 97 "1449738892" "w_15 <= (w_15 + 64'b1);"
Block 176 "1099966579" "if (((_mshrs_15_io_tasks_txrsp_valid & (~_txrsp_arb_io_in_15_ready)) & io_toTXRSP_ready))"
Block 177 "3524865398" "w_31 <= (w_31 + 64'b1);"

MODULE: CoupledL2
ANNOTATION: "S7 [Structural]: CoupledL2.scala:636-660 mshrPCrdQuerys(31) maps to mshrs_15 (16 MMIO + 16 MSHRs); Snoop-only mshrs_15 never sends TXREQ or queries pCrd."
Block 170 "434430432" "if ((mshrPCrdHits_31 & (~_pcrdgrant_arb_io_in_31_ready)))"
Block 171 "3264724303" "w_33 <= (w_33 + 64'b1);"

INSTANCE: tltest_vcs_tb.dut.l2_nodes.slices_0.refillBuf
ANNOTATION: "S7 [Structural]: Slice.scala:191-195 all three refillBuf writers (RXDAT, SinkC.NewDataNestC, MainPipe.PutBuffer) target Channel-A MSHRs only; slot 15 (mshrs_15) is never written."
Block 220 "3078697641" "buffer_15_0 <= w_data_15_data[255:0];"
Block 223 "3007306527" "buffer_15_1 <= w_data_15_data[511:256];"
Condition 16 "3727541994" "(_w_beatSel_T_60 ? io_w_0_bits_beatMask : 2'h3) 1 -1" (2 "1")
Condition 47 "340212788" "(_w_beatSel_T_60 ? io_w_0_bits_data_data : (_w_beatSel_T_61 ? io_w_1_bits_data_data : io_w_2_bits_data_data)) 1 -1" (2 "1")
Condition 48 "451166500" "(_w_beatSel_T_61 ? io_w_1_bits_data_data : io_w_2_bits_data_data) 1 -1" (2 "1")

MODULE: RequestBuffer
ANNOTATION: "S7 [Structural]: RequestBuffer.scala:191-201 dupMask_15 requires mshrs_15.isAcqOrPrefetch, which is permanently 0 for Snoop-only mshrs_15."
Condition 68 "2419472111" "(dupMask_15 ? io_mshrInfo_15_bits_reqSource : buffer_0_task_reqSource) 1 -1" (2 "1")

INSTANCE: tltest_vcs_tb.dut.l2_nodes.slices_0.mshrCtl.mshrs_14
ANNOTATION: "S8 [Structural]: RequestBuffer.scala:180-182 pfThrottleByMSHR=RegNext(count>=13) blocks Hint prefetches; with 1-req/cycle pipe entrance at most 1 prefetch can enter mshrs_13 during the 1-cycle RegNext window, never mshrs_14."
Block 356 "1862387778" "mp_grant_task_merge_task_off <= io_aMergeTask_bits_off;"
Condition 113 "3137801408" "((req_reqSource == 5'h0a) ? 4'b1 : ((req_reqSource == 5'h0d) ? 4'h6 : ((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0))))))) 1 -1" (2 "1")
Condition 115 "2727195556" "((req_reqSource == 5'h0b) ? 4'h4 : ((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0))))) 1 -1" (2 "1")
Condition 116 "1071687189" "((req_reqSource == 5'h0c) ? 4'h5 : ((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0)))) 1 -1" (2 "1")
Condition 117 "695043242" "((req_reqSource == 5'h0e) ? 4'h7 : ((req_reqSource == 5'h0f) ? 4'h8 : ((req_reqSource == 5'h16) ? 4'h9 : 4'b0))) 1 -1" (2 "1")
Condition 139 "1734446784" "(((((req_promoteT | (~mp_grant_task_merge_task_opcode[2])) | ((mp_grant_task_merge_task_opcode == 4'h5) & (mp_grant_task_merge_task_param == 3'b1))) | (((mp_grant_task_merge_task_opcode == 4'h6) | (mp_grant_task_merge_task_opcode == 4'h7)) & (|mp_grant_task_merge_task_param)))) ? 2'h2 : 2'b1) 1 -1" (1 "0")

