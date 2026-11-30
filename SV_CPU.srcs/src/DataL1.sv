
import Base::*;
import InsDefs::*;
import Asm::*;
import Emulation::*;
import EmulationDefs::*;

import AbstractSim::*;
import Insmap::*;
import ExecDefs::*;

import CacheDefs::*;


module DataL1(
            input logic clk,
            input MemWriteInfo writeReqs[2],
            output Translation translationsOut[N_MEM_PORTS],
            output DataCacheOutput cacheReadOut[N_MEM_PORTS],
            output DataCacheOutput uncachedReadOut[N_MEM_PORTS]
);

    typedef logic LogicA[N_MEM_PORTS];

    LogicA dataFillEnA, tlbFillEnA;

    UncachedDataUnit uncachedSubsystem(clk, writeReqs);

    DataTlb tlb(clk, mn.adE0, tlbFillEngine.notifyFill, tlbFillEngine.notifiedTr);
    DataCacheArray#(.N_WAYS(N_WAYS_DATA)) dataArray(clk, writeReqs);

    DataFillEngine#(N_MEM_PORTS, DATA_ARRAY_FILL_DELAY) dataFillEngine(clk, dataFillEnA, mn.trE1);
    DataFillEngine#(N_MEM_PORTS, DATA_TLB_FILL_DELAY) tlbFillEngine(clk, tlbFillEnA, mn.trE1);


    assign uncachedReadOut = uncachedSubsystem.uncachedResults;

    always_comb dataFillEnA = dataFillEnables();
    always_comb tlbFillEnA = tlbFillEnables();

    always @(posedge clk) begin
        handleReads();
    end

    assign translationsOut = tlb.translationsH;


    function automatic DataCacheOutput doReadAccess(input Translation tr, input AccessDesc aDesc, input ReadResult readRes);
        DataCacheOutput res = EMPTY_DATA_CACHE_OUTPUT;        

        // Actions from replay or sys read (access checks don't apply, no need to lookup TLB) - they are not handled by cache
        if (0) begin end
        // sys regs
        else if (aDesc.sys) begin end

        // uncached access
        else if (aDesc.uncachedReq) begin end
        else if (aDesc.uncachedCollect) begin end
        else if (aDesc.uncachedStore) begin end

        // Otherwise check translation
        else if (!virtualAddressValid(aDesc.info.vadr))
            res = '{1, CR_INVALID, 'x, 'x}; // Invalid virtual adr
        else if (!tr.present)
            res = '{1, CR_TLB_MISS, 'x, 'x}; // TLB miss
        else if (!tr.desc.canRead)
            res = '{1, CR_NOT_ALLOWED, 'x, 'x};
        else if (aDesc.store && !tr.desc.canWrite)
            res = '{1, CR_NOT_ALLOWED, 'x, 'x};
        else if (!tr.desc.cached)
            res = '{1, CR_UNCACHED, 'x, 'x}; // Just detected uncached access, tr.desc indicates uncached

        else if (aDesc.noAlloc) 
            res = '{1, CR_HIT, readRes.locked, tr.padr};
        // If translation correct and content is cacheable, look at cache results
        else if (!readRes.valid) // If doesn't actually read cache, miss is allowed
            res = '{1, CR_TAG_MISS, 'x, 'x};
        else
            res = '{1, CR_HIT, readRes.locked, readRes.value};

        return res;
    endfunction


    task automatic handleSingleRead(input int p);
        AccessDesc aDesc = mn.adE0[p];

        //cacheResults[p] <= '{0, -1, 'x, 'x, 'x};
        cacheReadOut[p] <= EMPTY_DATA_CACHE_OUTPUT;

        if (!aDesc.active || $isunknown(aDesc.info.vadr)) return;
        else begin
            Translation tr = tlb.translationsH[p];
            ReadResult selectedResult;

            if (p == 0) selectedResult = selectWayResultArray(tr, dataArray.rdInterface[0].aResults);
            else if (p == 1) selectedResult = selectWayResultArray(tr, dataArray.rdInterface[1].aResults);
            else if (p == 2) selectedResult = selectWayResultArray(tr, dataArray.rdInterface[2].aResults);
            else if (p == 3) selectedResult = selectWayResultArray(tr, dataArray.rdInterface[3].aResults);

            //cacheResults[p] <= selectedResult;
            cacheReadOut[p] <= doReadAccess(tr, aDesc, selectedResult);
        end
    endtask


    task automatic handleReads();
        foreach (mn.adE0[p]) begin
            handleSingleRead(p);
        end
    endtask

    function automatic LogicA dataFillEnables();
        LogicA res = '{default: 0};
        foreach (cacheReadOut[p])
            res[p] = (cacheReadOut[p].status == CR_TAG_MISS);
        return res;
    endfunction

    function automatic LogicA tlbFillEnables();
        LogicA res = '{default: 0};
        foreach (cacheReadOut[p])
            res[p] = (cacheReadOut[p].status == CR_TLB_MISS);
        return res;
    endfunction


    /////////////////
    // Init and DB

    task automatic reset();
        cacheReadOut <= '{default: EMPTY_DATA_CACHE_OUTPUT};

        uncachedSubsystem.UNC_reset();

        dataFillEngine.resetBlockFills();
        tlbFillEngine.resetBlockFills();

        tlb.resetTlb();
        dataArray.resetArray();
    endtask

    function automatic void preloadForTest();
        tlb.preloadTlbForTest(AbstractCore.globalParams.preloadedDataTlbL1, AbstractCore.globalParams.preloadedDataTlbL2);
        dataArray.preloadArrayForTest();
    endfunction

endmodule
