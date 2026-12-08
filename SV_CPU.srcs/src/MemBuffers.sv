
import Base::*;
import InsDefs::*;
import Asm::*;
import Emulation::*;

import AbstractSim::*;
import Insmap::*;

import Queues::*;

import MemoryLogic::*;


module StoreQueue
#(
    parameter logic IS_LOAD_QUEUE = 0,
    parameter logic IS_BRANCH_QUEUE = 0,

    parameter int SIZE = 32,
    
    type HELPER = QueueHelper
)
(
    ref InstructionMap insMap,
    ref MemTracker memTracker,
    input EventInfo branchEventInfo,
    input EventInfo lateEventInfo,
    input FrontStage inGroup
);

    localparam logic IS_STORE_QUEUE = !IS_LOAD_QUEUE && !IS_BRANCH_QUEUE;

    localparam InstructionMap::Milestone QUEUE_ENTER = HELPER::QUEUE_ENTER;
    localparam InstructionMap::Milestone QUEUE_FLUSH = HELPER::QUEUE_FLUSH;
    localparam InstructionMap::Milestone QUEUE_EXIT = HELPER::QUEUE_EXIT;


    localparam logic SQ_RETAIN = 1;

    typedef HELPER::Entry QEntry;
    localparam QEntry EMPTY_QENTRY = HELPER::EMPTY_QENTRY;

    int drainPointer = 0, startPointer = 0, scanPointer = 0, endPointer = 0;

    int size;
    logic allow;

    UopMemPacket responseE1[N_MEM_PORTS], responseE1d_N[N_MEM_PORTS];;

    QEntry content[SIZE] = '{default: EMPTY_QENTRY};

    assign size = (endPointer - drainPointer + 2*SIZE) % (2*SIZE);
    assign allow = (size < SIZE - N_RENAME_STAGES * RENAME_WIDTH); // Must account for N_RENAME_STAGES stages possibly full of applicable ops 


    always @(posedge AbstractCore.clk) begin    
        advance();

        if (lateEventInfo.redirect)
            flushAll();
        else if (branchEventInfo.redirect)
            flushPartial(); 
        else
            writeInput(inGroup);
            
        submod.updateMain();
        submod.readImpl();
    end

    always @(negedge AbstractCore.clk) begin
        
        submod.readHalfCycle();
    end


    task automatic flushAll();
        foreach (content[i]) begin
            InsId thisId = content[i].mid;        
            if (submod.isCommitted(content[i])) continue; 
            if (thisId != -1) putMilestoneM(thisId, QUEUE_FLUSH);            
            content[i] = EMPTY_QENTRY;
        end
        endPointer = startPointer;
        scanPointer = startPointer;
    endtask


    task automatic flushPartial();
        int p = startPointer;

        endPointer = startPointer;
        for (int i = 0; i < SIZE; i++) begin
            InsId thisId = content[p % SIZE].mid;        
            if (thisId > branchEventInfo.eventMid) begin
                putMilestoneM(thisId, QUEUE_FLUSH);
                content[p % SIZE] = EMPTY_QENTRY;
            end
            else if (thisId == -1) break;
            else endPointer = (p+1) % (2*SIZE);   
            p++;
        end
    endtask


    function automatic logic isCommittable(input InsId id);
        return id != -1 && id <= AbstractCore.theRob.prevReadId;
    endfunction


    function automatic logic appliesU(input UopName uname);        
        return (
            (IS_STORE_QUEUE && (isStoreUop(uname) || isMemBarrierUop(uname)) || isCacheInvUop(uname) || (uname inside {UOP_i2f, UOP_f2i}))  
         || (IS_LOAD_QUEUE && (isLoadUop(uname) || isNoAccessUop(uname))) 
         || (IS_BRANCH_QUEUE && isBranchUop(uname)) 
        );
    endfunction


    function automatic void setEmpty(ref QEntry entry);
        entry = EMPTY_QENTRY;
    endfunction

    task automatic checkOnCommit();
        QEntry startEntry = content[startPointer % SIZE];
        submod.verify(startEntry);
    endtask

    function automatic void commitEntry(ref QEntry entry);
        if (SQ_RETAIN && IS_STORE_QUEUE) begin
            submod.setCommitted(entry);
        end
        else if (IS_BRANCH_QUEUE) begin
            submod.setCommitted(entry);
            setEmpty(entry);    
        end
        else begin
            setEmpty(entry);
        end
    endfunction


    task automatic advance();
        while (isCommittable(content[startPointer % SIZE].mid)) begin
            InsId thisId = content[startPointer % SIZE].mid;

            putMilestoneM(thisId, QUEUE_EXIT);
            checkOnCommit();
            commitEntry(content[startPointer % SIZE]);
            startPointer = (startPointer+1) % (2*SIZE);
        end

        if (SQ_RETAIN && IS_STORE_QUEUE) begin
            if (AbstractCore.writeBuffer.drainHead.mid != -1) begin
                //if (!(decMainUop(content[drainPointer % SIZE].mid) inside {UOP_i2f, UOP_f2i})) begin
                    assert (AbstractCore.writeBuffer.drainHead.mid == content[drainPointer % SIZE].mid) else $error("Not matching n id drain %d/%d", AbstractCore.writeBuffer.drainHead.mid, content[drainPointer % SIZE].mid);            
                //end
                content[drainPointer % SIZE] = EMPTY_QENTRY;
                drainPointer = (drainPointer+1) % (2*SIZE);
            end
        end
        else
            drainPointer = startPointer;
    endtask


    function automatic int findIndex(input UopId uid);
        int found[$] = content.find_first_index with (item.mid == U2M(uid));
        assert (found.size() == 1) else $fatal(2, "id %d not found in queue", U2M(uid));
        return found[0];
    endfunction


    function automatic QEntry newEntry(input int i, input InsId mid, input FrontStage fs);
        return submod.getNewEntry(i, mid, fs);
    endfunction


    // .active, .mid
    //task automatic writeInput(input OpSlotAB inGroup);
    task automatic writeInput(input FrontStage inGroup);
        if (!anyActiveB(inGroup.arr)) return;

        foreach (inGroup.arr[i]) begin
            InsId thisMid = inGroup.arr[i].mid;

            if (appliesU(decMainUop(thisMid))) begin
                content[endPointer % SIZE] = newEntry(i, thisMid, inGroup);
                putMilestoneM(thisMid, QUEUE_ENTER);
                endPointer = (endPointer+1) % (2*SIZE);
            end
        end
    endtask

endmodule



module TmpSubSq();
    UopPacket storeDataD0 = EMPTY_UOP_PACKET, storeDataD1 = EMPTY_UOP_PACKET, storeDataD2 = EMPTY_UOP_PACKET;
    UopPacket storeDataD0_E, storeDataD1_E, storeDataD2_E;

    task automatic verify(input SqEntry entry);
        if (decMainUop(entry.mid) inside {UOP_i2f, UOP_f2i})
            return;

        checkStore(entry.mid, entry.accessDesc.info.vadr, entry.val);
    endtask


    task automatic readImpl();
    endtask

    task automatic readHalfCycle();
        foreach (mn.uopE1[p]) begin
            UopMemPacket loadOp = mn.uopE1[p];
            AccessDesc ad = mn.adE1[p];
            Translation tr = mn.trE1[p];

            StoreQueue.responseE1d_N[p] <= EMPTY_UOP_PACKET;

            if (decUname(loadOp.uid) inside {UOP_i2f, UOP_f2i}) begin
                int index = findIndex(loadOp.uid);
                if (StoreQueue.content[index].valReady)
                    StoreQueue.responseE1d_N[p] <= '{1, loadOp.uid, MC_NONE, ES_OK, EMPTY_POISON, StoreQueue.content[index].val};
                else
                    StoreQueue.responseE1d_N[p] <= '{1, loadOp.uid, MC_NONE, ES_SQ_MISS, EMPTY_POISON, 'x};
            end
            else if (loadOp.active && isLoadMemUop(decUname(loadOp.uid)))
                StoreQueue.responseE1d_N[p] <= scanStoreQueue(StoreQueue.content, U2M(loadOp.uid), tr, ad);
        end
    endtask


    task automatic updateMain();
        UopMemPacket packetsE0[N_MEM_PORTS] = mn.uopE0;
        UopMemPacket packetsE1[N_MEM_PORTS] = mn.uopE1;
        UopMemPacket packetsE2[N_MEM_PORTS] = mn.uopE2;

        foreach (packetsE0[p]) begin
            UopMemPacket packet = packetsE0[p];
            UopName uname = decUname(packet.uid);
            if (!packet.active || !appliesU(uname)) continue;

            begin
               int index = findIndex(packet.uid);
               updateEntry(StoreQueue.content[index], packet, mn.trE0d[p], mn.adE0[p]);
               putMilestone(packet.uid, InstructionMap::WriteStoreAddress);
            end
        end

        foreach (packetsE1[p]) begin
            UopMemPacket packet = packetsE1[p];
            UopName uname = decUname(packet.uid);
            if (!packet.active || !appliesU(uname)) continue;

            begin
               DataCacheOutput dcOut = mn.cacheOutE1[p];
               int index = findIndex(packet.uid);

               // On first run of StoreRel we find out whether the store succeeds
               if (isStoreRelUop(uname) && packet.status != ES_BEGIN) begin
                    StoreQueue.content[index].waitCond = 0;
                    if (dcOut.lock == 1)
                        StoreQueue.content[index].suppress = 0;
                    else
                        StoreQueue.content[index].suppress = 1;
               end
            end
        end

        foreach (packetsE2[p]) begin
            UopMemPacket packet = packetsE2[p];
            UopName uname = decUname(packet.uid);
            if (!packet.active || !appliesU(uname)) continue;

            if (!(packet.status inside {ES_REFETCH, ES_ILLEGAL, ES_INVALID})) continue;

            begin
               int index = findIndex(packet.uid);
               if (packet.status == ES_REFETCH) StoreQueue.content[index].refetch = 1;
               else if (packet.status inside {ES_ILLEGAL, ES_INVALID}) StoreQueue.content[index].error = 1;            
            end
        end
        
        updateStoreData();

    endtask


    function automatic UopPacket scanStoreQueue(ref SqEntry entries[SQ_SIZE], input InsId id, input Translation tr, input AccessDesc aDesc);
        AccessSize loadSize = aDesc.info.size;
        UopPacket res;
        SqEntry found[$] = entries.find with ( item.mid != -1 && item.mid < id 
                                            && item.translation.present && !item.accessDesc.sys && !item.suppress && !item.invalidate // NOTE: suppress means failed st cond
                                            && memOverlap(item.translation.padr, item.accessDesc.info.size, tr.padr, loadSize));
        SqEntry fwEntry;

        if (found.size() == 0)
            return EMPTY_UOP_PACKET;
        else begin // Youngest older overlapping store:
            SqEntry vmax[$] = found.max with (item.mid);
            fwEntry = vmax[0];
        end

        if ((loadSize != fwEntry.accessDesc.info.size) || !memInside(tr.padr, loadSize, fwEntry.translation.padr, fwEntry.accessDesc.info.size)) // don't allow FW of different size because shifting would be needed
            res = '{1, FIRST_U(fwEntry.mid), MC_NONE, ES_CANT_FORWARD,   EMPTY_POISON, 'x};
        else if (!fwEntry.valReady)         // Covers, not has data -> to RQ (or store conditional not executed)
            res = '{1, FIRST_U(fwEntry.mid), MC_NONE, ES_SQ_MISS,   EMPTY_POISON, 'x};
        else if (fwEntry.waitCond)
            res = '{1, FIRST_U(fwEntry.mid), MC_NONE, ES_INSTANT_REPLAY,   EMPTY_POISON, 'x};
        else                                // Covers and has data -> OK
            res = '{1, FIRST_U(fwEntry.mid), MC_NONE, ES_OK,        EMPTY_POISON, fwEntry.val};

        if (res.active) checkSqResp(id, res, StoreQueue.memTracker.findStoreAll(U2M(res.uid)), fwEntry.accessDesc.info.size, tr.padr, loadSize);

        return res;
    endfunction


    function automatic void checkSqResp(input InsId mid, input UopPacket sr, input Transaction tr, input AccessSize trSize, input Dword padr, input AccessSize esize);
        Transaction latestOverlap = StoreQueue.memTracker.checkTransactionOverlap(mid);
        logic isInside = memInside(padr, (esize), tr.padr, (trSize));

        // If sr source is not latestOverlap, denote this fact somewhere (so far printing an error, hasn't happened yet).
        // On Retire, if the load has taken its value from FW but not latestOverlap, raise an error.
        assert (latestOverlap.owner == U2M(sr.uid)) else $error("not the same Tr:\n%p\n%p", latestOverlap, tr);
        assert (tr.owner != -1) else $error("Forwarded store unknown by memTracker! %d", U2M(sr.uid));

        if (sr.status == ES_CANT_FORWARD) begin
            logic isOverlapping = memOverlap(padr, esize, tr.padr, trSize);
            assert (isOverlapping && ((esize != trSize) || !isInside) ) else $error("Adr (same size and inside) or not overlapping");
        end
        else begin
            assert (isInside) else $error("Adr not inside");
        end
    endfunction


    function automatic void checkStore(input InsId mid, input Mword adr, input Mword value);
        Transaction tr[$] = AbstractCore.memTracker.stores.find_first with (item.owner == mid); // removal from tracker is unordered w.r.t. this...
        if (tr.size() == 0) tr = AbstractCore.memTracker.committedStores.find_first with (item.owner == mid); // ... so may be already here

        if (decMainUop(mid) == UOP_mem_sts) return; // Not checking sys stores

        if (isMemBarrierUop(decMainUop(mid))) return;

        if (isCacheInvUop(decMainUop(mid))) return;

        assert (tr[0].adr === adr && tr[0].val === value) else $error("Wrong store: Mop %d, %d@%d\n%p\n%p", mid, value, adr, tr[0],  StoreQueue.insMap.get(mid));
    endfunction

    function automatic void updateEntry(ref SqEntry entry, input UopPacket p, input Translation tr, input AccessDesc desc);
        UopName uname = decUname(p.uid);

        if (isStoreUop(uname)  || isCacheInvUop(uname)) begin
            entry.accessDesc = desc;
            entry.translation = tr;
        end
        else if (isMemBarrierUop(uname) || (uname inside {UOP_i2f, UOP_f2i})) begin
        end
        else $fatal(2, "This op is not. it is %p", uname);
    endfunction


    task automatic updateStoreData();
        UopPacket dataUop = theExecBlock.storeDataE0_E;
        if (dataUop.active && isStoreDataUop(decUname(dataUop.uid))) begin
            int dataFound[$] = StoreQueue.content.find_first_index with (item.mid == U2M(dataUop.uid));
            assert (dataFound.size() == 1) else $fatal(2, "Not found SQ entry");

                    if (decMainUop(U2M(dataUop.uid)) inside {UOP_i2f, UOP_i2f}) begin
                        $error("---Store data\n%p", dataUop);
                    end

            updateStoreDataImpl(StoreQueue.content[dataFound[0]], dataUop);
            dataUop.result = StoreQueue.content[dataFound[0]].translation.padr; // This may be used in the future for waking up RQ when missed on store forwarding
            putMilestone(dataUop.uid, InstructionMap::WriteStoreValue);
        end

        storeDataD0 <= tickP(dataUop);
        storeDataD1 <= tickP(storeDataD0);
        storeDataD2 <= tickP(storeDataD1);
    endtask


    function automatic void updateStoreDataImpl(ref SqEntry entry, input UopPacket p);
        UopName uname = decUname(p.uid);

        if (p.status == ES_UNCACHED_1) return;
        assert (isStoreDataUop(uname)) else $fatal(2, "Wrong uop for store data!!!!  %p", uname);

        entry.valReady = 1;
        entry.val = p.result;
    endfunction


    function automatic logic isCommitted(input SqEntry entry);
        return entry.committed;
    endfunction
    
    function automatic void setCommitted(ref SqEntry entry);
        entry.committed = 1;
    endfunction

    function automatic SqEntry getNewEntry(input int i, input InsId mid, input FrontStage fs);
        return  '{
            mid: mid,
            valReady: 0,
            val: 'x,
            accessDesc: DEFAULT_ACCESS_DESC,
            translation: DEFAULT_TRANSLATION,
            
            barrierFw: isMemBarrierUop(decMainUop(mid)),
            waitCond: isStoreRelUop(decMainUop(mid)),
            suppress: 0,

            invalidate: isCacheInvUop(decMainUop(mid)),

            committed: 0,
            error: 0,
            refetch: 0
        };
    endfunction

    always_comb storeDataD0_E = effP(storeDataD0); 
    always_comb storeDataD1_E = effP(storeDataD1); 
    always_comb storeDataD2_E = effP(storeDataD2); 

endmodule



module TmpSubLq();

        SovDesc sovTable[$];

    LqEntry oldestRefetchEntry = LoadQueueHelper::EMPTY_QENTRY;
    InsId oldestSovId = -1;

    task automatic verify(input LqEntry entry);
        int found[$] = sovTable.find_first_index with (item.loadMid == entry.mid);

        if (found.size() > 0) begin
            SovDesc desc = sovTable[found[0]];

            desc.storeMid = -1; // CAREFUL: it will serve as barrier, so must be cleared

            //$error("Committing SOV: [%d] %p", found[0], sovTable[found[0]]);
            
            AbstractCore.sovPredictor.add(desc);

            sovTable.delete(found[0]);
        end
    endtask

    task automatic readImpl();
        // Scan triggering ST uop enters at E1 and result is ready at E2
        // So loads performed in previous cycle, which stored .valRedy at E2 1 cycle earlier, are ready to be scanned
        foreach (mn.uopE1[p]) begin
            UopMemPacket storeUop = mn.uopE1[p];
            if (!storeUop.active || !isStoreMemUop(decUname(storeUop.uid))) continue;
            void'(scanLoadQueue(StoreQueue.content, U2M(storeUop.uid), mn.trE1[p].padr, mn.adE1[p].info.size));
        end
    endtask

    task automatic readHalfCycle();
    endtask

    task automatic updateMain();
        UopMemPacket packetsE0[N_MEM_PORTS] = mn.uopE0;
        UopMemPacket packetsE1[N_MEM_PORTS] = mn.uopE1;
        UopMemPacket packetsE2[N_MEM_PORTS] = mn.uopE2;

        foreach (packetsE0[p]) begin
            UopMemPacket packet = packetsE0[p];
            UopName uname = decUname(packet.uid);
            if (!packet.active || !appliesU(uname)) continue;

            begin
               int index = findIndex(packet.uid);
               updateEntry(StoreQueue.content[index], packet, mn.trE0d[p], mn.adE0[p]);
               putMilestone(packet.uid, InstructionMap::WriteLoadAddress);
            end
        end

        foreach (packetsE1[p]) begin
            UopMemPacket packet = packetsE1[p];
            UopName uname = decUname(packet.uid);
            if (!packet.active || !appliesU(uname)) continue;

            begin
               int index = findIndex(packet.uid);
            end
        end

        foreach (packetsE2[p]) begin
            UopMemPacket packet = packetsE2[p];
            UopName uname = decUname(packet.uid);
            if (!packet.active || !appliesU(uname)) continue;

            begin
               int index = findIndex(packet.uid);
               if (packet.status == ES_REFETCH) StoreQueue.content[index].refetch = 1;
               else if (packet.status inside {ES_ILLEGAL, ES_INVALID}) StoreQueue.content[index].error = 1;
               else if (packet.status == ES_OK) StoreQueue.content[index].valReady = 1;  // CAREFUL: this is critical because needed to find order violations
            end
        end

        handleSOV();
    endtask


    function automatic void handleSOV(); // store order violation
        LqEntry found[$] = StoreQueue.content.find with (item.mid != -1 && item.refetch);
        LqEntry oldestFound[$] = found.min with (item.mid);

        InsId mid = -1;

        if (oldestFound.size() > 0) oldestRefetchEntry <= oldestFound[0];
        else oldestRefetchEntry <= LoadQueueHelper::EMPTY_QENTRY;

            if (oldestFound.size() > 0) mid = oldestFound[0].mid;

        oldestSovId <= mid;

    endfunction



    function automatic UopPacket scanLoadQueue(ref LqEntry entries[LQ_SIZE], input InsId id, input Dword padr, input AccessSize trSize);
        // We search for all matching entries
        int found[$] = entries.find_index with (item.mid > id && item.translation.present && item.valReady && memOverlap(item.translation.padr, item.accessDesc.info.size, padr, trSize));

        if (found.size() == 0) return EMPTY_UOP_PACKET;

        foreach (found[i]) begin
            Mword sAdr = AbstractCore.insMap.get(id).basicData.adr;
            Mword lAdr = AbstractCore.insMap.get(entries[found[i]].mid).basicData.adr;
            SovDesc desc = '{id, sAdr, entries[found[i]].mid, lAdr, 'x};

            sovTable.push_back(desc);

            entries[found[i]].refetch = 1; // Mark which entries have a sotre order violation
        end

        begin // 'active' indicates that some match has happened without further details
            int oldestFound[$] = found.min with (entries[item].mid);
            StoreQueue.insMap.setRefetch(entries[oldestFound[0]].mid);
        end

        return '{1, FIRST_U(id), MC_NONE, ES_OK, EMPTY_POISON, 'x};
    endfunction


    function automatic void updateEntry(ref LqEntry entry, input UopPacket p, input Translation tr, input AccessDesc desc);
        entry.accessDesc = desc;
        entry.translation = tr;
    endfunction

    function automatic logic isCommitted(input LqEntry entry);
        return 0;
    endfunction
    
    function automatic void setCommitted(ref LqEntry entry);
    endfunction

    function automatic LqEntry getNewEntry(input int i, input InsId mid, input FrontStage fs);
        return '{
            mid: mid,
            valReady: 'x,
            val: 'x,
            accessDesc: DEFAULT_ACCESS_DESC,
            translation: DEFAULT_TRANSLATION,
            
            barrierFw: 0,
            waitCond: 0,
            suppress: 0,
            invalidate: 0,

            committed: 0,
            error: 0,
            refetch: 0
        };
    endfunction



    function automatic void clearSovTable();
        sovTable.delete();
    endfunction
endmodule




module TmpSubBr();
    Mword lookupTarget = 'x, lookupLink = 'x;

    task automatic readImpl();        
        UopPacket p = theExecBlock.branch0.p0_E;

        if (p.active) begin
            int index = findIndex(p.uid);     
            lookupTarget <= StoreQueue.content[index].immTarget;
            lookupLink <= StoreQueue.content[index].linkAdr;
        end
        else begin
            lookupTarget <= 'x;
            lookupLink <= 'x;
        end
    endtask

    task automatic readHalfCycle();
    endtask

    task automatic verify(input BqEntry entry);
        InstructionMap imap = StoreQueue.insMap;
        UopName uname = decUname(FIRST_U(entry.mid));
        Mword target = imap.get(entry.mid).basicData.target;
        Mword actualTarget = 'x;
                    
        if (entry.taken) begin
            if (uname inside {UOP_br_z, UOP_br_nz})
                actualTarget = entry.regTarget;
            else
                actualTarget = entry.immTarget;
        end
        else begin
            actualTarget = entry.linkAdr;
        end
        
        assert (actualTarget === target) else $error("Branch %p committed not matching: %d // %d", uname, actualTarget, target);
        
    endtask


    task automatic updateMain();
        UopMemPacket packetsE0[N_MEM_PORTS] = theExecBlock.toBq;
        
        foreach (packetsE0[p]) begin
            UopMemPacket packet = packetsE0[p];
            UopName uname = decUname(packet.uid);
            if (!packet.active || !appliesU(uname)) continue;

            begin
               int index = findIndex(packet.uid);
               updateEntry(StoreQueue.content[index], packet);
            end
        end

    endtask

    function automatic void updateEntry(ref BqEntry entry, input UopPacket p);            
        UopInfo uInfo = StoreQueue.insMap.getU(p.uid);
        UopName name = uInfo.name;
        Mword trgArg = uInfo.argsA[1];
        
        entry.taken = p.result;
        entry.condReady = 1;
        entry.trgReady = 1;

        if (name inside {UOP_br_z, UOP_br_nz})
            entry.regTarget = trgArg;
    endfunction


    function automatic logic isCommitted(input BqEntry entry);
        return 0;
    endfunction


    function automatic void setCommitted(ref BqEntry entry);
        branchTracker.update(entry);
    endfunction


    function automatic BqEntry getNewEntry(input int i, input InsId mid, input FrontStage fs);
        BqEntry res = BranchQueueHelper::EMPTY_QENTRY;
        InstructionInfo ii = StoreQueue.insMap.get(mid);
        UopInfo ui = StoreQueue.insMap.getU(FIRST_U(mid));
        AbstractInstruction abs = ii.basicData.dec;
        
        res.mid = mid;
        res.slot = i;
        res.predictedTaken = 0;

        res.condReady = 0;
        res.trgReady = isBranchImmIns(abs);
        
        res.linkAdr = ii.basicData.adr + 4;
        
        // If branch immediate, calculate target for taken
        if (ui.name inside {UOP_bc_a, UOP_bc_l, UOP_bc_z, UOP_bc_nz})
            res.immTarget = ii.basicData.adr + ui.argsE[1];

        // Save br hist before this group
        res.histCount = fs.predState.count;
        res.histLen = fs.predState.len;

        return res;
    endfunction
    
endmodule
