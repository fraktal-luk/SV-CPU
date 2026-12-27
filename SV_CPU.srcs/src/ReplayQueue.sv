
import Base::*;
import InsDefs::*;
import Asm::*;
import Emulation::*;

import AbstractSim::*;
import Insmap::*;
import ExecDefs::*;


module ReplayQueue(
    ref InstructionMap insMap,
    input logic clk,
    input EventInfo branchEventInfo,
    input EventInfo lateEventInfo,
    input UopPacket inputUopsE0[N_MEM_PORTS],
    input UopPacket inputUopsE3[N_MEM_PORTS],
    output UopPacket outPacket
);

    localparam int SIZE = 32;


    typedef struct {
        logic used;
        UopId uid;
        logic issued;
        logic cancel;
        int outCnt;

        logic ready;
        int readyCnt;

        UopPacket p;
        AccessDesc ad;
        Translation tr;
    } TMP_Entry;

    localparam TMP_Entry TMP_EMPTY_ENTRY = '{0, UID_NONE, 0, 0, -1,
                                             0, -1,
                                            EMPTY_UOP_PACKET, DEFAULT_ACCESS_DESC, DEFAULT_TRANSLATION};

    int numUsed = 0;
    logic accept;

    TMP_Entry entries[SIZE] = '{default: TMP_EMPTY_ENTRY};

    typedef int InputLocs[N_MEM_PORTS];

    UopPacket issued0 = EMPTY_UOP_PACKET,
              issued1 = EMPTY_UOP_PACKET;

    always @(posedge clk) begin
        if (lateEventInfo.redirect || branchEventInfo.redirect) begin
           flush();
        end

        issue();
        wakeup();

        writeInput();
        removeCanceled();

        issued1 <= tickP(issued0);
        numUsed = getNumUsed();
    end


    task automatic writeInput();
        InputLocs inLocs = getInputLocs();

        AccessDesc adsE3[N_MEM_PORTS] = mn.adE3;
        Translation trsE3[N_MEM_PORTS] = mn.trE3;

        foreach (inputUopsE0[i]) begin
            if (inputUopsE0[i].active) begin 
                // Already present?
                int inds[$] = entries.find_first_index with (item.uid == inputUopsE0[i].uid);
                if (inds.size() > 0) continue;

                entries[inLocs[i]] = '{1, inputUopsE0[i].uid, 0, 0, -1,
                                        0, 15,
                                        EMPTY_UOP_PACKET, DEFAULT_ACCESS_DESC, DEFAULT_TRANSLATION};

                putMilestone(inputUopsE0[i].uid, InstructionMap::RqEnter);
            end
        end

        foreach (inputUopsE3[i]) begin
            if (inputUopsE3[i].active) begin 
                int inds[$] = entries.find_first_index with (item.uid == inputUopsE3[i].uid);

                if (needsReplay(inputUopsE3[i].status)) begin
                    entries[inds[0]].cancel = 0;
                    entries[inds[0]].issued = 0;
                    entries[inds[0]].outCnt = -1;

                    entries[inds[0]].ready = 0;
                    entries[inds[0]].readyCnt = -1;

                    entries[inds[0]].p = inputUopsE3[i];
                    entries[inds[0]].ad = adsE3[i];
                    entries[inds[0]].tr = trsE3[i];
                    continue;
                end

                if (inds.size() > 0) begin
                    entries[inds[0]].cancel = 1;
                    entries[inds[0]].issued = 0;
                    entries[inds[0]].outCnt = -1;

                    entries[inds[0]].ready = 0;
                    entries[inds[0]].readyCnt = -1;
                end
            end

        end
    endtask


    task automatic wakeup();
        UopPacket wrInput = AbstractCore.theSq.submod.storeDataD2_E;
        logic storeDataActive = wrInput.active && (decUname(wrInput.uid) inside {UOP_data_int, UOP_data_fp});

        foreach (entries[i]) begin
            MemoryAction ma = entries[i].p.ma;

            if (!entries[i].used || !entries[i].p.active || entries[i].ready || entries[i].cancel) continue;

            if (ma inside {
                            M_loadNormalReTlb, M_storeNormalReTlb, M_loadAqReTlb, M_storeRelReTlb,  M_translateReTlb,
                            M_loadUaCombReTlb
            }) begin
                if (getPageBaseM(entries[i].ad.info.vadr) === getPageBaseM(AbstractCore.dataCache.tlbFillEngine.notifiedTr.vadr)) begin
                    entries[i].ready = 1;                    
                end
                continue;
            end
            else if (ma inside {
                            M_loadNormalReData, M_storeNormalReData, M_loadAqReData, M_storeRelReData,
                            M_loadUaCombReData
            }) begin
                if (getBlockBaseD(entries[i].tr.padr) === getBlockBaseD(AbstractCore.dataCache.dataFillEngine.notifiedTr.padr)) begin
                    entries[i].ready = 1;
                end
                continue;
            end
            else if (ma inside {
                            M_loadUncGet, M_storeUncCheck
            }) begin
                if (AbstractCore.dataCache.uncachedSubsystem.uncachedReads[0].ready || isStoreMemUop(decUname(entries[i].uid))) begin
                    entries[i].ready = 1;
                end
                continue;
            end
            else if (ma inside {
                            M_loadAq, M_storeRel, M_barrier, M_loadUncReq, M_storeUncReq
            }) begin
                if (U2M(entries[i].uid) == theRob.recScan.mid && !eventUnit.isHandling() && AbstractCore.writeBuffer.wqFree) begin
                    entries[i].ready = 1;
                end
                continue;
            end
            else if (ma inside {
                            M_loadUaComb,
                            M_loadNormalReInstant,
                            M_loadAqReInstant
            }) begin
                entries[i].ready = 1;
                continue;
            end



            else if (ma inside {
                            M_crossRe
            }) begin
                        if (storeDataActive && (U2M(entries[i].uid) == U2M(wrInput.uid)))
                            entries[i].ready = 1;

                continue;
            end

            else if (ma inside {
                                M_loadNormalReSq,
                                M_loadAqReSq
            }) begin

                        if (storeDataActive && (U2M(entries[i].uid) > U2M(wrInput.uid)))
                            entries[i].ready = 1;
                
                continue;  
            end

            else begin

                        $error("Unknown RQ reason\n%p", entries[i].p);


                    if (entries[i].used && entries[i].p.active && entries[i].readyCnt > 0) begin
                        entries[i].readyCnt--;
                        entries[i].ready = (entries[i].readyCnt == 0);
                    end

                    continue;
            end




            case (entries[i].p.status)
                // SQ data fill
                // ES_SQ_MISS: begin
                //     UopName uname = decMainUop(U2M(entries[i].uid));
                //     if (TMP_isCrossDomainUop(uname)) begin

                //         assert (ma inside {
                //                 M_crossRe
                //             })
                //         else $error("Not this kind of uop!     %p", ma);


                //         if (storeDataActive && (U2M(entries[i].uid) == U2M(wrInput.uid)))
                //             entries[i].ready = 1;
                //     end
                //     else begin
                //         assert (ma inside {
                //                 M_loadNormalReSq,
                //                 M_loadAqReSq
                //             })
                //         else $error("Not this kind of uop!     %p", ma);


                //         if (storeDataActive && (U2M(entries[i].uid) > U2M(wrInput.uid)))
                //             entries[i].ready = 1;
                //     end
                // end



                // Op becomes NextToCommit - no longer speculative
                ES_UNCACHED_1, ES_BARRIER_1, ES_AQ_REL_1: begin
                    assert (ma inside {
                            M_loadAq, M_storeRel, M_barrier, M_loadUncReq, M_storeUncReq
                        })
                    else $error("Not this kind of uop!     %p", ma);


                        $error(" shsouldnt !");

                    if (U2M(entries[i].uid) == theRob.recScan.mid && !eventUnit.isHandling() && AbstractCore.writeBuffer.wqFree) begin
                        entries[i].ready = 1;
                    end
                end



                // Instant replay
                ES_LOWER_DONE, ES_INSTANT_REPLAY: begin

                    assert (ma inside {
                            M_loadUaComb,
                            M_loadNormalReInstant,
                            M_loadAqReInstant
                        })
                    else $error("Not this kind of uop!     %p", ma);
                            $error(" shsoudddddnddd");

                    entries[i].ready = 1;
                end


                // TLB fill, VADR adr matching
                ES_TLB_MISS: begin
                    assert (ma inside {
                            M_loadNormalReTlb, M_storeNormalReTlb, M_loadAqReTlb, M_storeRelReTlb,  M_translateReTlb,
                            M_loadUaCombReTlb
                        })
                    else $error("Not this kind of uop!     %p", ma);


                        $error("-------- shudlnt");

                    if (getPageBaseM(entries[i].ad.info.vadr) === getPageBaseM(AbstractCore.dataCache.tlbFillEngine.notifiedTr.vadr)) begin
                        entries[i].ready = 1;                    
                    end
                end

                // Data fill, PADR matching
                ES_DATA_MISS: begin
                    assert (ma inside {
                            M_loadNormalReData, M_storeNormalReData, M_loadAqReData, M_storeRelReData,
                            M_loadUaCombReData
                        })
                    else $error("Not this kind of uop!     %p", ma);

                        $error("-------- shudlnt");


                    if (getBlockBaseD(entries[i].tr.padr) === getBlockBaseD(AbstractCore.dataCache.dataFillEngine.notifiedTr.padr)) begin
                        entries[i].ready = 1;
                    end
                end

                // Uncached access: response
                ES_UNCACHED_2: begin

                    assert (ma inside {
                            M_loadUncGet, M_storeUncCheck
                        })
                    else $error("Not this kind of uop!     %p", ma);

                        $error("-------- shudlnt");


                    if (AbstractCore.dataCache.uncachedSubsystem.uncachedReads[0].ready || isStoreMemUop(decUname(entries[i].uid))) begin
                        entries[i].ready = 1;
                    end
                end






                default: begin
                        $error("Unknown RQ reason\n%p", entries[i].p);


                    if (entries[i].used && entries[i].p.active && entries[i].readyCnt > 0) begin
                        entries[i].readyCnt--;
                        entries[i].ready = (entries[i].readyCnt == 0);
                    end
                end
            endcase
        end

    endtask


    task automatic issue();
        UopPacket newPacket = EMPTY_UOP_PACKET;
        issued0 <= EMPTY_UOP_PACKET;
        
        foreach (entries[i]) begin
            if (entries[i].used && entries[i].ready && !entries[i].issued) begin                
                entries[i].issued = 1;

                putMilestone(entries[i].uid, InstructionMap::RqIssue);
                issued0 <= tickP(entries[i].p);
                break;
            end
        end
    endtask


    task automatic flush();
        foreach (entries[i]) begin
            if (shouldFlushId(U2M(entries[i].uid))) begin
                if (entries[i].used) putMilestone(entries[i].uid, InstructionMap::RqFlush);
                entries[i] = TMP_EMPTY_ENTRY;
            end
        end
    endtask


    function automatic int getNumUsed();
        int res = 0;
        foreach (entries[i]) if (entries[i].used) res++;
        return res;
    endfunction


    task automatic removeCanceled();
        foreach (entries[i]) begin
            if (0) ;
            else if (entries[i].outCnt == 2) begin
                entries[i] = TMP_EMPTY_ENTRY;
                putMilestone(entries[i].uid, InstructionMap::RqExit);
            end
            else if (entries[i].used && entries[i].cancel) entries[i].outCnt++;
        end    
    endtask


    function automatic InputLocs getInputLocs();
        InputLocs res = '{default: -1};
        int nFound = 0;

        foreach (entries[i])
            if (!entries[i].used) res[nFound++] = i;

        return res;
    endfunction


    assign accept = (numUsed <= SIZE - N_MEM_PORTS);
    always_comb outPacket = effP(issued0);

endmodule
