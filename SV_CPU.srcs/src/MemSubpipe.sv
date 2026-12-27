
import Base::*;
import InsDefs::*;
import Asm::*;
import Emulation::*;
import EmulationDefs::*;

import AbstractSim::*;
import Insmap::*;
import ExecDefs::*;

import MemoryLogic::*;


module MemSubpipe#()
(
    ref InstructionMap insMap,
    input EventInfo branchEventInfo,
    input EventInfo lateEventInfo,
    input UopPacket opP,

    input Translation cacheTranslation,
    input DataCacheOutput cacheResp,
    input DataCacheOutput uncachedResp,
    input DataCacheOutput sysRegResp,
    input UopPacket sqResp,
    input UopPacket lqResp
);

    UopMemPacket p0, p1 = EMPTY_UOP_PACKET, pE0 = EMPTY_UOP_PACKET, pE1 = EMPTY_UOP_PACKET, pE2 = EMPTY_UOP_PACKET, pE3 = EMPTY_UOP_PACKET,
                 pD0 = EMPTY_UOP_PACKET, pD1 = EMPTY_UOP_PACKET, pD2 = EMPTY_UOP_PACKET;
    UopMemPacket p0_E, p1_E, pE0_E, pE1_E, pE2_E, pE3_E, pD0_E, pD1_E, pD2_E;
        UopPacket p0_Emp, p1_Emp, pE0_Emp, pE1_Emp, pE2_Emp, pE3_Emp, pD0_Emp, pD1_Emp, pD2_Emp;
    Translation trE0, trE1 = DEFAULT_TRANSLATION, trE2 = DEFAULT_TRANSLATION, trE3 = DEFAULT_TRANSLATION;


    UopMemPacket stage0, stage0_E, stage1_E;
    Translation tr0;
    AccessDesc ad0;

    AccessDesc accessDescE0 = DEFAULT_ACCESS_DESC, accessDescE1 = DEFAULT_ACCESS_DESC, accessDescE2 = DEFAULT_ACCESS_DESC, accessDescE3 = DEFAULT_ACCESS_DESC;

    always_comb stage0_E = pE3_E;
    always_comb stage1_E = pD0_E;
    assign tr0 = trE2;
    assign ad0 = accessDescE2;

    always_comb p0 = TMP_toMemPacket(opP);

    assign trE0 = cacheTranslation;


    always @(posedge AbstractCore.clk) begin
        p1 <= tickP(p0);

        performE0();
        performE1();
        performE2();

        pE3 <= tickP(pE2);
        
        pD0 <= tickP(pE3);
        pD1 <= tickP(pD0);
        pD2 <= tickP(pD1);

        trE1 <= trE0;
        trE2 <= trE1;
        trE3 <= trE2;

        accessDescE1 <= accessDescE0;
        accessDescE2 <= accessDescE1;
        accessDescE3 <= accessDescE2;
    end


    always_comb p0_E = effP(p0);
    always_comb p1_E = effP(p1);
    always_comb pE0_E = effP(pE0);
    always_comb pE1_E = effP(pE1);
    always_comb pE2_E = effP(pE2);
    always_comb pE3_E = effP(pE3);
    always_comb pD0_E = effP(pD0);
    always_comb pD1_E = effP(pD1);
    always_comb pD2_E = effP(pD2);


        always_comb p0_Emp = TMP_mp(p0_E);
        always_comb p1_Emp = TMP_mp(p1_E);
        always_comb pE0_Emp = TMP_mp(pE0_E);
        always_comb pE1_Emp = TMP_mp(pE1_E);
        always_comb pE2_Emp = TMP_mp(pE2_E);
        always_comb pE3_Emp = TMP_mp(pE3_E);
        always_comb pD0_Emp = TMP_mp(pD0_E);
        always_comb pD1_Emp = TMP_mp(pD1_E);
        always_comb pD2_Emp = TMP_mp(pD2_E);


    ForwardingElement image_E[-3:2];
    ForwardingElement imageM1_E[-3:2];
    
    assign image_E = '{
        -3: pE0_Emp,
        -2: pE1_Emp,
        -1: pE2_Emp,
        0: pE3_Emp,
        1: pD0_Emp,
        2: pD1_Emp,
        default: EMPTY_FORWARDING_ELEMENT
    };
    
    assign imageM1_E = '{
        -3: pE1_Emp,
        -2: pE2_Emp,
        -1: pE3_Emp,
        0: pD0_Emp,
        1: pD1_Emp,
        2: pD2_Emp,
        default: EMPTY_FORWARDING_ELEMENT
    };

    /////////////////////////////////////////////////////////////////////////////////////

    // 
    function automatic AccessDesc getAccessDesc(input UopMemPacket p, input Mword adr, input logic isUpper);
        AccessDesc res;
        UopName uname = decUname(p.uid);

        AccessSize trSize = getTransactionSize(uname);
        Mword vadr = isUpper ? adr - (adr % trSize) + trSize : adr;
        AccessInfo aInfo = analyzeAccess(vadr, getTransactionSize(uname));

        if (!p.active) return res;

        res.active = 1;

        res.invalid = !isStoreSysUop(uname) && !isLoadSysUop(uname) && !virtualAddressValid(adr); // TODO: always valid for general barriers etc.?

        res.info.size = trSize;

        res.noAlloc = isNoAccessUop(uname) || isCacheInvUop(uname) || TMP_isCrossDomainUop(uname);

        res.store = isStoreUop(uname);
        res.sys = isLoadSysUop(uname) || isStoreSysUop(uname);
        res.uncachedReq = (p.status == ES_UNCACHED_1) && !res.store;
        res.uncachedCollect = (p.status == ES_UNCACHED_2) && !res.store;
        res.uncachedStore = (p.status == ES_UNCACHED_2) && res.store;

        res.acq = isLoadAqUop(uname) && p.status == ES_AQ_REL_1;
        res.rel = isStoreRelUop(uname) && p.status == ES_AQ_REL_1;

        if (isStoreRelUop(uname) && p.status == ES_BEGIN) res.active = 0; // Don't cause lock clearing by idle run
        if (isMemBarrierUop(uname) && !isLoadAqUop(uname)) res.active = 0; // Pure barriers don't make access

        res.info.vadr = vadr;

        res.info.blockIndex = aInfo.blockIndex;
        res.info.blockOffset = aInfo.blockOffset;

        res.info.unaligned = aInfo.unaligned;
        res.info.blockCross = aInfo.blockCross;
        res.info.pageCross = aInfo.pageCross;
    
        res.shift = isUpper ? (adr % 8) : 0;

        return res;
    endfunction 


 
    task automatic performE0();    
        UopMemPacket stateE0 = tickP(p1);
        Mword adr = getEffectiveAddress(stateE0.uid);
        accessDescE0 <= getAccessDesc(stateE0, adr, (p1.ma inside {M_loadUaComb, M_loadUaCombReTlb, M_loadUaCombReTlb, M_loadUaCombReData}));//(p1.memClass == MC_UPPER_B));
        pE0 <= updateE0(stateE0, adr);
    endtask
    
    task automatic performE1();
        UopPacket stateE1 = tickP(pE0);
        stateE1 = updateE1(stateE1);
        pE1 <= stateE1;
    endtask
    
    task automatic performE2();    
        UopMemPacket stateE2 = tickP(pE1);
        stateE2 = updateE2(stateE2, accessDescE1, cacheResp, uncachedResp, sysRegResp, sqResp, lqResp);

            if (stateE2.active) begin
                if ((stateE2.status inside {ES_REFETCH})) begin
                    assert (stateE2.ma == M_refetch) else $error("Refetch but not M_refetch!!");
                end
                else if ((stateE2.status inside {ES_OK})) begin
                    assert (stateE2.ma == M_done) else $error("OK but not M_done!!   %p\n %p", decUname(stateE2.uid), stateE2);
                end
                else if (needsReplay(stateE2.status)) begin

                end
                else begin
                    assert (stateE2.ma == M_error) else $error("hoel M_eror?!   %p\n %p", decUname(stateE2.uid), stateE2);
                end
            end

        pE2 <= stateE2;
    endtask


    function automatic UopMemPacket updateE0(input UopMemPacket p, input Mword adr);
        UopMemPacket res = p;
        UopName uname = decUname(p.uid);

        if (!p.active)
            return res;

        //if (p.memClass != MC_UPPER_B)
        if (!(p.ma inside {M_loadUaComb, M_loadUaCombReTlb, M_loadUaCombReTlb, M_loadUaCombReData}))
            res.result = adr;

        // Classify
        // if (p.memClass == MC_NONE) begin
        //     if (isLoadAqUop(uname) || isStoreRelUop(uname))
        //         res.memClass = MC_AQ_REL;
        //     else if (isMemBarrierUop(uname))
        //         res.memClass = MC_BARRIER;
        //     else if (isLoadSysUop(uname) || isStoreSysUop(uname))
        //         res.memClass = MC_SYS;
        //     else if (TMP_isCrossDomainUop(uname))
        //         res.memClass = MC_CROSS_DOMAIN;
        //     else
        //         res.memClass = MC_NORMAL;
        // end
        

        if (res.ma != M_none) return res;

        if (isLoadAqUop(uname))
            res.ma = M_loadAqInit;
        else if (isStoreRelUop(uname))
            res.ma = M_storeRelInit;
        else if (isMemBarrierUop(uname))
            res.ma = M_barrierInit;
        else if (TMP_isCrossDomainUop(uname))
            res.ma = M_cross;
        else if (isLoadMemUop(uname))
            res.ma = M_loadNormal;
        else if (isStoreMemUop(uname))
            res.ma = M_storeNormal;
        else if (isCacheInvUop(uname))
            res.ma = M_inv;
        else if (isLoadSysUop(uname))
            res.ma = M_loadSys;
        else if (isStoreSysUop(uname))
            res.ma = M_storeSys;
        else if (uname inside {UOP_mem_translate})
            res.ma = M_translate;
        else if (isNoAccessUop(uname))
            res.ma = M_pref;
        else begin
            res.ma = M_none;
            $error("Different op: %p\n%p", uname, p);
        end

        return res; 
    endfunction



    function automatic UopMemPacket updateE1(input UopMemPacket p);
        return p;
    endfunction



    function automatic UopMemPacket TMP_updateSysTransfer(input UopMemPacket p, input DataCacheOutput sysResp);
        UopMemPacket res = p;
        UopId uid = p.uid;

        if (sysResp.status == CR_INVALID) begin
            insMap.setException(U2M(p.uid), PE_SYS_INVALID_ADDRESS); // Exception on invalid sys reg access: set in relevant of SQ/LQ
            res.status = ES_INVALID;
        end
        else begin
            res.status = ES_OK;
        end
        
        if (isLoadSysUop(decUname(uid))) begin
            insMap.setActualResult(uid, sysResp.data);
            res.result = sysResp.data;            
        end

        return res;
    endfunction



    function automatic UopMemPacket updateE2(input UopMemPacket p, input AccessDesc ad,
                                             input DataCacheOutput cacheResp, input DataCacheOutput uncachedResp, 
                                             input DataCacheOutput sysResp, input UopPacket sqResp, input UopPacket lqResp);
        UopMemPacket res = p;
        UopId uid = p.uid;
        UopName uname = decUname(uid);
            MemoryAction oldMA = p.ma;
            MemoryAction newMA = M_none;

        if (!p.active)
            return res;


        case (oldMA)
            M_loadSys, M_storeSys: begin
                newMA = updateMemAction(res, ad, cacheResp, uncachedResp, sysResp, sqResp, lqResp);
                res.ma = newMA;

                return TMP_updateSysTransfer(res, sysResp);
            end

            M_cross, M_crossRe: begin
                newMA = updateMemAction(res, ad, cacheResp, uncachedResp, sysResp, sqResp, lqResp);
                res.ma = newMA;

                if (sqResp.status == ES_SQ_MISS) begin
                    res.status = ES_SQ_MISS;
                    return res;
                end
                else if (sqResp.status == ES_OK) begin
                    res.status = ES_OK;
                    res.result = sqResp.result;
                    insMap.setActualResult(uid, res.result);
                    return res;
                end
                else
                    $fatal(2, "Wrong SQ response");
            end

            default: ;
        endcase


        // Concerning actual memory

        if (ad.invalid) begin
            res.status = ES_INVALID;
            res.result = 0;
            insMap.setException(U2M(p.uid), PE_MEM_INVALID_ADDRESS);

            res.ma = M_error;
            return res;
        end

            newMA = updateMemAction(res, ad, cacheResp, uncachedResp, sysResp, sqResp, lqResp);
            res.ma = newMA;


        if (0) begin
        end
        else if (oldMA inside {M_pref}) begin
            res.status = ES_OK;
            return res;
        end
        else if (oldMA inside {M_inv}) begin
            res.status = ES_OK;
            return res;
        end
        else if (oldMA inside {M_barrierInit}) begin
            res.status = ES_BARRIER_1;
            return res;
        end
        else if (oldMA inside {M_loadUncReq, M_storeUncReq}) begin
            res.status = ES_UNCACHED_2;
            return res; // To RQ again
        end
        else if (oldMA inside {M_barrier}) begin
            res.status = ES_OK; 
            return res;
        end
        else if (oldMA inside {M_translate, M_translateReTlb}) begin
            if (cacheResp.status == CR_TLB_MISS) begin
                res.status = ES_TLB_MISS;
                res.result = 0; // TMP
                return res;
            end
            else begin
                res.status = ES_OK;
                res.result = cacheResp.data;
                insMap.setActualResult(uid, res.result);
                return res;
            end
            //return res;
        end
        else if (oldMA inside {M_loadAqInit, M_storeRelInit}) begin

            if (ad.info.unaligned) begin
                res.status = ES_UNALIGNED;
                res.result = 0;
                insMap.setException(U2M(p.uid), PE_MEM_UNALIGNED_ADDRESS);
                return res;
            end
            else if (cacheResp.status == CR_NOT_ALLOWED) begin
                res.status = ES_ILLEGAL;
                res.result = 0;
                insMap.setException(U2M(p.uid), PE_MEM_DISALLOWED_ACCESS);
                return res;
            end
            else if (cacheResp.status == CR_UNCACHED) begin
                res.status = ES_ILLEGAL;
                res.result = 0;
                insMap.setException(U2M(p.uid), PE_MEM_DISALLOWED_ACCESS);
                return res;
            end
            else begin
                res.status = ES_AQ_REL_1;
                return res;
            end
        end
        else if (oldMA inside {M_loadUncGet, M_storeUncCheck}) begin
            assert (!cacheResp.active) else $error("Why cache resp\n%p\n%p", uncachedResp, cacheResp);

            if (uncachedResp.status == CR_HIT) begin 
                res.status = ES_OK; // Go on to handle mem result
                res.result = loadValue(uncachedResp.data, uname);
                insMap.setActualResult(uid, res.result);
                return res;
            end
            else if (uncachedResp.status == CR_INVALID) begin
                res.status = ES_NONEXISTENT;
                res.result = 0;
                insMap.setException(U2M(p.uid), PE_MEM_NONEXISTENT_ADDRESS);
                return res;
            end
            else
                $fatal(2, "Wrong status %p", cacheResp.status);
        end
        else if (oldMA inside {M_loadAq, M_loadAqReTlb, M_loadAqReData, M_loadAqReSq, M_loadAqReInstant,
                               M_storeRel, M_storeRelReTlb, M_storeRelReData}) begin
            
            // Detection of errors: same as for loadAqInit, storeRelInit
            if (ad.info.unaligned) begin // redundant because Init ops would have failed, but keep for symmetry
                res.status = ES_UNALIGNED;
                res.result = 0;
                insMap.setException(U2M(p.uid), PE_MEM_UNALIGNED_ADDRESS);
                return res;
            end
            else if (cacheResp.status == CR_NOT_ALLOWED) begin // Need to check because TLB may have missed on Init op
                res.status = ES_ILLEGAL;
                res.result = 0;
                insMap.setException(U2M(p.uid), PE_MEM_DISALLOWED_ACCESS);
                return res;
            end
            else if (cacheResp.status == CR_UNCACHED) begin // Likewise
                res.status = ES_ILLEGAL;
                res.result = 0;
                insMap.setException(U2M(p.uid), PE_MEM_DISALLOWED_ACCESS);
                return res;
            end

            // else: treat like normal mem op
        end


        // Cache responses for regular mem
        if (cacheResp.status == CR_TAG_MISS) begin
            res.status = ES_DATA_MISS;
            return res;
        end
        else if (cacheResp.status == CR_TLB_MISS) begin
            res.status = ES_TLB_MISS;
            return res;
        end
        else if (cacheResp.status == CR_NOT_ALLOWED) begin
            insMap.setException(U2M(p.uid), PE_MEM_DISALLOWED_ACCESS);
            res.status = ES_ILLEGAL;
            return res;
        end
        else if (cacheResp.status == CR_UNCACHED) begin
            // if (p.memClass != MC_NORMAL) begin
            //         $error("Should never get here!");

            //     insMap.setException(U2M(p.uid), PE_MEM_DISALLOWED_ACCESS);
            //     res.status = ES_ILLEGAL;
            //     return res;
            // end

            if (ad.info.unaligned) begin
                insMap.setException(U2M(p.uid), PE_MEM_UNALIGNED_ADDRESS);
                res.status = ES_UNALIGNED;

                    //$error("%p", p);
                return res;
            end

//            res.memClass = MC_UNCACHED;   // other flow
            if (p.status == ES_BEGIN) res.status = ES_UNCACHED_1;

            return res; // go to RQ
        end
        // else: _Regular

        assert (!uncachedResp.active) else $error("Why uncched\n%p\n%p", uncachedResp, cacheResp);

//        assert (!(p.memClass inside {MC_UNCACHED, MC_SYS, MC_BARRIER})) else $fatal(2, "Wrong class for %p", p.memClass);

        if (isStoreMemUop(uname)) begin
            res.status = ES_OK;
            return res;
        end

        return updateE2_Regular(res, ad, cacheResp, sqResp, lqResp,  oldMA, newMA);
    endfunction



    function automatic UopMemPacket updateE2_Regular(input UopMemPacket p, input AccessDesc ad, input DataCacheOutput cacheResp,
                                                     input UopPacket sqResp, input UopPacket lqResp,
                                                     input MemoryAction oldMA, input MemoryAction newMA);
        UopPacket res = p;
        UopId uid = p.uid;
        UopName uname = decUname(uid);

        assert (isLoadMemUop(uname)) else $error("Regular but not mem load?");


        if (oldMA inside {M_loadUaComb, M_loadUaCombReTlb, M_loadUaCombReData}) begin
            if (sqResp.active) begin
                res.status = ES_REFETCH;
                insMap.setRefetch(U2M(uid));
                res.result = 0; // TMP
                return res;
            end

                res.status = ES_OK;
                res.result = combineLoadValues(p.result, cacheResp.data, ad.shift, uname);
                insMap.setActualResult(uid, res.result);
                return res;
        end
        else if (ad.info.blockCross) begin
            if (sqResp.active) begin
                res.status = ES_REFETCH;
                insMap.setRefetch(U2M(uid));
                res.result = 0; // TMP
                return res;
            end

                //res.memClass = MC_UPPER_B;
                res.status = ES_LOWER_DONE;
                res.result = cacheResp.data;
                return res;
        end
        else begin

            if (sqResp.active) begin
                if (sqResp.status == ES_CANT_FORWARD) begin
                    res.status = ES_REFETCH;
                    insMap.setRefetch(U2M(uid)); // Refetch load that cannot be forwarded; set in LQ
                    res.result = 0; // TMP
                    return res;
                end
                else if (sqResp.status == ES_INSTANT_REPLAY) begin
                    res.status = ES_INSTANT_REPLAY;
                    res.result = 0; // TMP
                    return res;
                end
                else if (sqResp.status == ES_SQ_MISS) begin
                    res.status = ES_SQ_MISS;
                    res.result = 0; // TMP
                    return res;
                end
                else begin
                    res.status = ES_OK;
                    res.result = loadValue(sqResp.result, uname);
                    putMilestone(uid, InstructionMap::MemFwConsume);
                    insMap.setActualResult(uid, res.result);
                    return res;
                end
            end

                res.status = ES_OK;
                res.result = loadValue(cacheResp.data, uname);
                insMap.setActualResult(uid, res.result);
                return res;
        end

        return res;
    endfunction


    // Must be in module because refers to module function (get args)
    function automatic Mword getEffectiveAddress(input UopId uid);
        return (uid == UID_NONE) ? 'x : calcEffectiveAddress(rn.getAndVerifyArgs(uid));
    endfunction


        function automatic MemoryAction updateBasicLoadFlow(input AccessDesc ad, input DataCacheOutput cacheResp, input UopPacket sqResp);
            case (cacheResp.status)
                CR_TLB_MISS: return M_loadNormalReTlb;
                CR_NOT_ALLOWED: return M_error;
                CR_UNCACHED: begin
                    if (ad.info.unaligned) return M_error; 
                    return M_loadUncReq;
                end
                CR_TAG_MISS: return M_loadNormalReData;
                CR_HIT: begin
                    if (!sqResp.active) begin
                        if (ad.info.blockCross) begin
                            return M_loadUaComb;
                        end
                        else return M_done;
                    end
                    else begin
                        // TODO: combine unaligned with SQ forwarding??
                        if (ad.info.unaligned) return M_refetch;

                        case (sqResp.status)
                            ES_CANT_FORWARD: return M_refetch;
                            ES_SQ_MISS: return M_loadNormalReSq;
                            ES_INSTANT_REPLAY: return M_loadNormalReInstant; // ???
                            ES_OK: return M_done;
                        endcase
                    end
                end
                default: $fatal(2, "Wrong cache resp: %p", cacheResp);
            endcase
        endfunction

        function automatic MemoryAction updateBasicStoreFlow(input AccessDesc ad, input DataCacheOutput cacheResp, input UopPacket sqResp);
            case (cacheResp.status)
                CR_TLB_MISS: return M_storeNormalReTlb;
                CR_NOT_ALLOWED: return M_error;
                CR_UNCACHED: begin
                    if (ad.info.unaligned) return M_error; 
                    return M_storeUncReq;
                end
                CR_TAG_MISS: return M_storeNormalReData;
                CR_HIT: return M_done;
                default: $fatal(2, "Wrong cache resp: %p", cacheResp);
            endcase
        endfunction



        function automatic MemoryAction updateBasicLoadFlow_Second(input AccessDesc ad, input DataCacheOutput cacheResp, input UopPacket sqResp);
            case (cacheResp.status)
                CR_TLB_MISS: return M_loadUaCombReTlb;
                CR_NOT_ALLOWED: return M_error;
                CR_UNCACHED: return M_error;
                CR_TAG_MISS: return M_loadUaCombReData;
                CR_HIT: begin
                    if (!sqResp.active) begin
                        return M_done;
                    end
                    else begin
                        return M_refetch;
                    end
                end
                default: $fatal(2, "Wrong cache resp: %p", cacheResp);
            endcase
        endfunction



        function automatic MemoryAction updateBasicLoadFlow_Aq(input AccessDesc ad, input DataCacheOutput cacheResp, input UopPacket sqResp);
            if (ad.info.unaligned) return M_error;

            case (cacheResp.status)
                CR_TLB_MISS: return M_loadAqReTlb;
                CR_NOT_ALLOWED: return M_error;
                CR_UNCACHED: return M_error;
                CR_TAG_MISS: return M_loadAqReData;
                CR_HIT: begin
                    if (!sqResp.active) begin
                        return M_done;
                    end
                    else begin
                        case (sqResp.status)
                            ES_CANT_FORWARD: return M_refetch;
                            ES_SQ_MISS: return M_loadAqReSq;
                            ES_INSTANT_REPLAY: return M_loadAqReInstant; // ???
                            ES_OK: return M_done;
                        endcase
                    end
                end
                default: $fatal(2, "Wrong cache resp: %p", cacheResp);
            endcase
        endfunction


        function automatic MemoryAction updateBasicStoreFlow_Rel(input AccessDesc ad, input DataCacheOutput cacheResp, input UopPacket sqResp);
            if (ad.info.unaligned) return M_error;

            case (cacheResp.status)
                CR_TLB_MISS: return M_storeRelReTlb;
                CR_NOT_ALLOWED: return M_error;
                CR_UNCACHED: return M_error;
                CR_TAG_MISS: return M_storeRelReData;
                CR_HIT: return M_done;
                default: $error(2, "Wrong cache resp: %p", cacheResp);
            endcase
        endfunction


    function automatic MemoryAction updateMemAction(input UopMemPacket p, input AccessDesc ad,
                                             input DataCacheOutput cacheResp, input DataCacheOutput uncachedResp, 
                                             input DataCacheOutput sysResp, input UopPacket sqResp, input UopPacket lqResp);
           // if (p.uid.m == 10994) $error("ad = %p\n, ca = %p\n, un = %p\n, sq = %p\n", ad, cacheResp, uncachedResp, sqResp);

        case (p.ma)
            M_loadNormal: begin

                return updateBasicLoadFlow(ad, cacheResp, sqResp);
            end    

            M_loadNormalReTlb: begin
                if (cacheResp.status inside {CR_TLB_MISS}) $error("Wrong!!");
                return updateBasicLoadFlow(ad, cacheResp, sqResp);
            end

            M_loadNormalReData: begin
                if (cacheResp.status inside {CR_TLB_MISS, CR_NOT_ALLOWED, CR_UNCACHED}) $error("Wrong!!");
                return updateBasicLoadFlow(ad, cacheResp, sqResp);
            end

            M_loadNormalReSq: begin
                if (!(cacheResp.status inside {CR_HIT}))  $error("Wrong");
                if (!(sqResp.status inside {ES_SQ_MISS, ES_INSTANT_REPLAY, ES_OK})) $error("Wrong SQ!!  %p\n%p\n%p", p, cacheResp, sqResp);
                return updateBasicLoadFlow(ad, cacheResp, sqResp);
            end

            M_loadNormalReInstant: begin
                if (!(cacheResp.status inside {CR_HIT})) $error("Wrong");
                if (!(sqResp.status inside {ES_OK})) $error("Wrong SQ!!");
                return updateBasicLoadFlow(ad, cacheResp, sqResp);
            end


            M_storeNormal: begin
                return updateBasicStoreFlow(ad, cacheResp, sqResp);
            end    

            M_storeNormalReTlb: begin
                if (cacheResp.status inside {CR_TLB_MISS}) $error("Wrong!!");
                return updateBasicStoreFlow(ad, cacheResp, sqResp);
            end

            M_storeNormalReData: begin
                if (cacheResp.status inside {CR_TLB_MISS, CR_NOT_ALLOWED, CR_UNCACHED}) $error("Wrong!!");
                return updateBasicStoreFlow(ad, cacheResp, sqResp);
            end


            //////////////////////////////////////////////////////////////////////////
            // Unaligned second part:
            M_loadUaComb: begin
                // if SQ FW, we refetch? and for all parts of this flow?

                return updateBasicLoadFlow_Second(ad, cacheResp, sqResp);
            end

            M_loadUaCombReTlb: begin

                return updateBasicLoadFlow_Second(ad, cacheResp, sqResp);
            end

            M_loadUaCombReData: begin

                return updateBasicLoadFlow_Second(ad, cacheResp, sqResp);
            end


            ///////////////////////////////////////////////////////////////////////////
            // Uncached access
            M_loadUncReq: begin
                return M_loadUncGet;        
            end

            M_loadUncGet: begin
                case (uncachedResp.status)
                    CR_INVALID: return M_error;
                    CR_HIT: return M_done;
                    default: $fatal(2, "Wat");
                endcase
            end

            M_storeUncReq: begin
                return M_storeUncCheck;
            end

            M_storeUncCheck: return M_done;

            //////////////////////////////////////////////////////////////////////////////
            // Aq-rel

            M_loadAqInit: begin
                if (ad.info.unaligned) return M_error;
                if (cacheResp.status == CR_NOT_ALLOWED) return M_error;
                if (cacheResp.status == CR_UNCACHED) return M_error;

                return M_loadAq;
            end

            M_loadAq: begin

                return updateBasicLoadFlow_Aq(ad, cacheResp, sqResp);
            end

            M_loadAqReTlb: begin

                return updateBasicLoadFlow_Aq(ad, cacheResp, sqResp);
            end

            M_loadAqReData: begin

                return updateBasicLoadFlow_Aq(ad, cacheResp, sqResp);
            end

            M_loadAqReSq: begin

                return updateBasicLoadFlow_Aq(ad, cacheResp, sqResp);
            end

            M_loadAqReInstant: begin

                return updateBasicLoadFlow_Aq(ad, cacheResp, sqResp);
            end



            M_storeRelInit: begin
                if (ad.info.unaligned) return M_error;
                if (cacheResp.status == CR_NOT_ALLOWED) return M_error;
                if (cacheResp.status == CR_UNCACHED) return M_error;

                return M_storeRel;
            end

            M_storeRel: begin

                return updateBasicStoreFlow_Rel(ad, cacheResp, sqResp);
            end

            M_storeRelReTlb: begin

                return updateBasicStoreFlow_Rel(ad, cacheResp, sqResp);
            end

            M_storeRelReData: begin

                return updateBasicStoreFlow_Rel(ad, cacheResp, sqResp);
            end


            ///////////////////////////////////////////////////////////////////////////////
            // Sys

            M_loadSys: begin
                if (sysResp.status == CR_HIT) return M_done;
                else return M_error;
            end

            M_storeSys: begin
                if (sysResp.status == CR_HIT) return M_done;
                else return M_error;
            end

            /////////////////////////////////////////////
            // Barrier

            M_barrierInit: return M_barrier;

            M_barrier: begin 
                return M_done;
            end
            M_inv: return M_done;

            M_pref: return M_done;

            M_translate: begin
                case (cacheResp.status)
                    CR_TLB_MISS: return M_translateReTlb;
                    CR_TAG_MISS, CR_UNCACHED, CR_HIT: return M_done; 
                    default: return M_error;
                endcase
            end

            M_translateReTlb: return M_done;

            M_cross, M_crossRe: begin
                if (sqResp.status == ES_OK) return M_done;
                else return M_crossRe;
            end

            default: begin
                $error("Other ma! %p\n%p", decUname(p.uid), p);
            end
        endcase


        return M_none;
    endfunction

endmodule
