
package Insmap;

    import Base::*;
    import InsDefs::*;
    import Asm::*;
    import EmulationDefs::*;
    import Emulation::*;
    
    import UopList::*;

    import AbstractSim::*;

    
    typedef int Unum;


    // 
    typedef struct {
        Mword adr;
        Word bits;
        Mword target;
        AbstractInstruction dec;
    } InsBasicData;


    // What should be in base
    typedef struct {
        UopId id;
        
        UopName name;
        
        int vDest;
        int physDest;
        
        InsDependencies deps;
        
        InsId barrier;
        InsId memoryDep;

        Mword argsE[3]; // Args from emulation
        Mword argsA[3]; // Actual args read from regs and bypass
        Mword resultE;  // Result according to emulation
        Mword resultA;  // Actual result
        
        logic argError;    // DB
        logic resultError; // DB
        
        logic exception;   // Execution event from actual uarch
    } UopInfo;
    
    typedef UopInfo UopInfoQ[$];

    //localparam UopInfo DEFAULT_UOP_INFO = '{id: '{-1, -1}, vDest: -1,  physDest: -1, deps: DEFAULT_INS_DEPS,  barrier: -1, argsE: '{default}};

    typedef struct {
        InsId id;            
        InsBasicData basicData;

        UopName mainUop; // For 1 uop Mops is equal to the uop
        Unum firstUop;
        int nUops;

        IndexSet inds;

        logic firstInGroup;
        logic frontBranch;
        logic takenBranch;

            logic emulException;

        logic exception;
            logic dynamicEvt; // event detected in Exec
            logic staticEvt; // event known at decode
            logic silentEvt; // HW control, not calling any handler
        logic refetch;
            ProgramEvent hwEventType;

        ProgramEvent eventType;
    } InstructionInfo;


    function automatic InstructionInfo initInsInfo(input InsId id, input Mword adr, input Word bits, input AbstractInstruction ins, input logic isFirst);
        InstructionInfo res;
        res.id = id;
            res.mainUop = decodeUop(ins);
        res.basicData = '{adr: adr, bits: bits, target: 'x, dec: ins};
        res.firstInGroup = isFirst;
        res.frontBranch = 'x;
        res.takenBranch = 'x;
        res.emulException = 0;
        res.exception = 0;
            res.staticEvt = 0;
            res.dynamicEvt = 0;
            res.silentEvt = 0;
        res.refetch = 0;

        res.hwEventType = PE_NONE;
        res.eventType = PE_NONE;

        return res;
    endfunction



    // class InstructionBase;
    //     InstructionInfo minfos[InsId];
    //     UopInfo uinfos[Unum];
    //     InsId mids[$];
    //     Unum uids[$];

    //     InsId lastM = -1;
    //     Unum lastU = -1;

    //     InsId retired = -1;
    //     InsId retiredPrev = -1;

    //     InsId retiredM = -1;
    //     InsId retiredPrevM = -1;


    //     function automatic void setRenamedNew(input InsId id, input InstructionInfo argII, input UopInfo argUI[$]);
    //         assert (lastU + 1 == argII.firstUop) else $error(" uuuuuuuuuuuuuu!!!!! "); 

    //         lastM++;
    //         mids.push_back(lastM);
    //         minfos[id] = argII;

    //         for (int u = 0; u < argII.nUops; u++) begin                    
    //             lastU++;
    //             uids.push_back(lastU);
    //             uinfos[lastU] = argUI.pop_front();
    //         end

    //     endfunction

    //     function automatic void retireUpToM(input InsId id);
    //         retired = id;
    //         retiredM = id;
    //     endfunction

    // endclass


    class InstructionMap;

        localparam int RECORD_ARRAY_SIZE = 24;

        //InstructionBase insBase = new();        

        typedef enum {
            ___,

            // Front
                GenAddress,
                FlushFront,
 
            // Mops
            Rename,
            RobEnter, RobComplete, RobFlush, RobExit,
            BqEnter, BqFlush, BqExit,
            SqEnter, SqFlush, SqExit,            
            LqEnter, LqFlush, LqExit,

              ExecBranchResolve,
              ExecRedirect,            

            FlushOOO,

            FlushCommit,

            Retire,
            RetireException,
            RetireRefetch,

                FireDbEvent,

            WqEnter, 

                WqExit, // committed write queue

                MemFwProduce,

            // Uops
            MemFwConsume, // U
            
            FlushExec, // U
            FlushPoison, // U
            

                BarrierSet, BarrierUnset,
                MemDepSet, MemDepUnset,
            IqEnter,
            IqWakeup0, IqWakeup1, IqWakeup2,
            IqWakeupComplete,
            IqCancelWakeup0, IqCancelWakeup1, IqCancelWakeup2,
            IqIssue,
            IqPullback,
            IqFlush,
            IqExit,
    
            RqEnter, RqFlush, RqIssue, RqExit,
    
              ReadArg, // FUTURE: by source type
                
                // UNUSED
                ReadMem,
                ReadSysReg,
                ReadSQ,
            
            WriteLoadAddress, // U
            WriteStoreAddress, // U
            WriteStoreValue,   // U
            
            // FUTURE: MQ related: Miss (by type? or types handled separately by mem tracking?), write to MQ, activate, issue
                MemConfirmed,
                MemMissed,
            
            WriteResult // U

        } Milestone;
    
    
        typedef struct {
            Milestone kind;
            int cycle;
        } MilestoneTag;
    
        class MopRecord;
            MilestoneTag tags[$:RECORD_ARRAY_SIZE];
        endclass

        typedef MopRecord UopRecord;
        






        InsId mids[$];
        Unum uids[$];

        InstructionInfo minfos[InsId];
        UopInfo uinfos[Unum];

        MopRecord records[InsId];
        UopRecord recordsU[Unum];

        InsId lastRetired = -1;

       // string lastRetiredStr;


        InsId lastM = -1;
        Unum lastU = -1;

        InsId retired = -1;
        InsId retiredPrev = -1;

        InsId retiredM = -1;
        InsId retiredPrevM = -1;


            InstructionInfo savedMinfos[InsId];
            UopInfo savedUinfos[Unum];

            MopRecord savedRecords[InsId];
            UopRecord savedRecordsU[Unum];

            InsId reissuedId = -1;
            logic saveOnCommit = 0;


        function automatic void setRenamedNew(input InsId id, input InstructionInfo argII, input UopInfo argUI[$]);
            assert (lastU + 1 == argII.firstUop) else $error(" uuuuuuuuuuuuuu!!!!! "); 

            lastM++;
            mids.push_back(lastM);
            minfos[id] = argII;

            for (int u = 0; u < argII.nUops; u++) begin                    
                lastU++;
                uids.push_back(lastU);
                uinfos[lastU] = argUI.pop_front();
            end

        endfunction

        function automatic void retireUpToM(input InsId id);
            retired = id;
            retiredM = id;
        endfunction



        // ins info
        function automatic logic hasM(input InsId id);
            return minfos.exists(id);
        endfunction

        function automatic InstructionInfo get(input InsId id);
            assert (minfos.exists(id)) else $fatal(2, "wrong id %d", id);
            return minfos[id];
        endfunction


        function automatic UopInfo getU(input UopId uid);
            Unum uIndex = uid2unum(uid);
            assert (uinfos.exists(uIndex)) else $fatal(2, "wrong id %p", uid);
            return uinfos[uIndex];
        endfunction

        // ins info
        //  Used anywhere?
        function automatic int size();
            return minfos.size();
        endfunction


        function automatic void allocate(input InsId id, input InstructionInfo argII, input UopInfo argUI[$]);
            setRenamedNew(id, argII, argUI);

            records[id] = new();
            for (int u = 0; u < argII.nUops; u++) recordsU[argII.firstUop + u] = new();
        endfunction


        function automatic Unum uid2unum(input UopId uid);
            InstructionInfo ii = minfos[U2M(uid)];
            assert (ii.nUops > 0) else $fatal("Mop %d ha 0 uops!\n%p", U2M(uid), ii);
            return ii.firstUop + uid.s;
        endfunction


        function automatic void setActualResult(input UopId uid, input Mword res);
            uinfos[uid2unum(uid)].resultA = res;
        endfunction

        function automatic void setActualArgs(input UopId uid, input Mword args[3]);
            Mword3 argsM = getU(uid).argsE;
            uinfos[uid2unum(uid)].argsA = args;
            
            setArgError(uid, (args !== argsM));
        endfunction

        function automatic void setArgError(input UopId uid, input logic value);
            uinfos[uid2unum(uid)].argError = value;
        endfunction
        
        
        function automatic void setException(input InsId id, input ProgramEvent evtType);
            minfos[id].exception = 1;
                minfos[id].dynamicEvt = 1;
            minfos[id].eventType = evtType;
                minfos[id].hwEventType = evtType;
        endfunction
        
        function automatic void setRefetch(input InsId id);
            minfos[id].refetch = 1;
            minfos[id].hwEventType = PE_HW_REFETCH;
        endfunction

        function automatic void setBranchDir(input InsId id, input logic dir);
            minfos[id].takenBranch = dir;
        endfunction

        ////////////


        // milestones
        
        // DEPREC - may be reused in future
        function automatic void putMilestoneF(input InsId id, input Milestone kind, input int cycle);
        endfunction
        
        // For Mops
        function automatic void putMilestoneM(input InsId id, input Milestone kind, input int cycle);
            if (id != -1) records[id].tags.push_back('{kind, cycle});   
        endfunction
        
        // For uops
        function automatic void putMilestone(input UopId uid, input Milestone kind, input int cycle);
            if (uid != UID_NONE) recordsU[ minfos[uid.m].firstUop + uid.s ].tags.push_back('{kind, cycle});            
        endfunction
        
        // For committed
        function automatic void putMilestoneC(input InsId id, input Milestone kind, input int cycle);
            if (id == -1) return;
        endfunction

        function automatic void commitCheck();        
            while (mids.size() > 0 && mids[0] <= retiredPrev) begin
                // FUTURE: remove mids and uids as queues because range [first, last] is enough?
                InsId removedId = mids.pop_front();
            
                Unum firstUop = minfos[removedId].firstUop;
                int nU = minfos[removedId].nUops;
            
                logic isFinished = has(records[removedId].tags, Retire);

                void'(checkOk(removedId, firstUop, nU));
                
                if (isFinished)
                    saveMop(removedId);

                records.delete(removedId);
                minfos.delete(removedId);

                for (int u = 0; u < nU; u++) begin
                    if (isFinished)
                        saveUop(firstUop + u);

                    recordsU.delete(firstUop + u);
                    uinfos.delete(firstUop + u);
                    
                    assert (uids[0] == firstUop + u) else $error("not match");
                    void'(uids.pop_front());
                end
            end

            retiredPrev = retired;
            retiredPrevM = retiredM;
        endfunction 


            function automatic void startSaving();
                saveOnCommit = 1;
            endfunction

            function automatic void clearSaved();
                savedMinfos.delete();
                savedUinfos.delete();

                savedRecords.delete();
                savedRecordsU.delete();
            endfunction

            function automatic void saveMop(input InsId id);
                if (!saveOnCommit) return;

                savedMinfos[id] = minfos[id];
                savedRecords[id] = records[id]; 
            endfunction

            function automatic void saveUop(input Unum unum);
                if (!saveOnCommit) return;

                savedUinfos[unum] = uinfos[unum];
                savedRecordsU[unum] = recordsU[unum];
            endfunction 


        // all
        function automatic void setRetired(input InsId id);
            assert (id != -1) else $fatal(2, "retired -1");
            lastRetired = id;
            retireUpToM(id);
        endfunction


        // all
        function automatic void newCycle();
        endfunction

        // CHECKS

        // Different area: checking

        // 3(*) main categories:
        // DEPREC: a. Killed in Front
        // b. Killed in OOO
        // c. Retired
        typedef enum { EC_KilledFront, EC_KilledOOO, EC_KilledCommit, EC_Retired } ExecClass;

        function automatic ExecClass determineClass(input MilestoneTag tags[$]);
            MilestoneTag retirement[$] = tags.find with (item.kind inside {Retire, RetireRefetch, RetireException});
            MilestoneTag commitKill[$] = tags.find with (item.kind == FlushCommit);

            if (commitKill.size() > 0) return EC_KilledCommit;
            if (retirement.size() > 0) return EC_Retired;
            return EC_KilledOOO;            
        endfunction
        

        function automatic logic checkKilledOOO(input InsId id, input MilestoneTag tags[$], input MilestoneTag tagsU[$][$]);
            AbstractInstruction dec = get(id).basicData.dec;

            MilestoneTag tag = tags.pop_front();
            assert (tag.kind == Rename) else $error(" where rename? k:   %p", tag);

            // Has it entered the ROB or killed right after Rename?
            if (!has(tags, RobEnter)) begin
                tag = tags.pop_front();
                assert (tag.kind == FlushOOO) else begin
                    $error("ROB not entered but not FlushOOO!");
                    return 0;
                end

                assert (tags.size() == 0) else $error(" strange %d: %p", id, tags);
                return 1;
            end

            if (isStoreIns(dec)) assert (checkKilledStore(tags)) else $error("wrong kStore op");
            if (isLoadIns(dec)) assert (checkKilledLoad(tags)) else $error("wrong kload op");
            if (isBranchIns(dec)) assert (checkKilledBranch(tags)) else $error("wrong kbranch op: %d / %p", id, tags);

            foreach (tagsU[u]) begin
                assert (checkKilledIq(tagsU[u])) else $error("wrong k iq");
            end
            
            return 1;        
        endfunction

        function automatic logic checkKilledCommit(input InsId id, input MilestoneTag tags[$], input MilestoneTag tagsU[$][$]);
            AbstractInstruction dec = get(id).basicData.dec;
      
            MilestoneTag tag = tags.pop_front();
            assert (tag.kind == Rename) else $error(" where rename? k:   %p", tag);
    
            if (isStoreIns(dec)) assert (checkKilledStore(tags)) else $error("wrong kStore op");
            if (isLoadIns(dec)) assert (checkKilledLoad(tags)) else $error("wrong kload op");
            if (isBranchIns(dec)) assert (checkKilledBranch(tags)) else $error("wrong kbranch op: %d / %p", id, tags);
            
            foreach (tagsU[u]) begin
                assert (checkRetiredIq(tagsU[u])) else $error("wrong iq");
            end
            
            return 1;        
        endfunction

        function automatic logic checkRetired(input InsId id, input MilestoneTag tags[$], input MilestoneTag tagsU[$][$]);
            AbstractInstruction dec = get(id).basicData.dec;
        
            MilestoneTag tag = tags.pop_front();
            assert (tag.kind == Rename) else $error(" where rename?:   %p", tag);
                
            assert (!has(tags, FlushOOO)) else $error("22eeee");
            assert (!has(tags, FlushExec)) else $error("333eeee");
            
            assert (has(tags, RobEnter)) else $error("4444eeee");
            assert (has(tags, RobComplete)) else $error("4444eeee");
            assert (!has(tags, RobFlush)) else $error("5544eeee");
            assert (has(tags, RobExit)) else $error("6664eeee");
              
            if (isStoreIns(dec)) assert (checkRetiredStore(tags)) else $error("wrong Store op");
            if (isLoadIns(dec)) assert (checkRetiredLoad(tags)) else $error("wrong load op");
            if (isBranchIns(dec)) assert (checkRetiredBranch(tags)) else $error("wrong branch op: %d / %p", id, tags);
            
            foreach (tagsU[u]) begin
                assert (checkRetiredIq(tagsU[u])) else $error("wrong iq");

                // HACK: if has been pulled back, remember it
                begin
                   // if (has(tagsU[u], IqPullback)) storeReissued(id, tagsU[u]);
                end
            end
            
            return 1;
        endfunction


            function automatic void storeReissued(input InsId id, input MilestoneTag tags[$]);
                if (reissuedId != -1) return;
                        
                   // $error("   Reissued:  %p\n%p", id, minfos[id]);

                begin
                    MilestoneTag issueTags[$] = tags.find with (item.kind == IqIssue);
                    MilestoneTag exitTags[$] = tags.find with (item.kind == IqExit);
                    MilestoneTag pullbackTags[$] = tags.find with (item.kind == IqPullback);
                                        
                    issueTags.sort with (item.cycle);
                    pullbackTags.sort with(item.cycle);
                    
                    assert (exitTags.size() == 1) else $fatal(2, "!!!!!");
                    assert (issueTags[$].cycle < exitTags[0].cycle) else $fatal(2, "!!!!!");
                    assert (pullbackTags[$].cycle < issueTags[$].cycle) else $fatal(2, "!!!!!");
                                                
                    reissuedId = id;
                end
                
            endfunction
                
    
        static function automatic logic checkRetiredStore(input MilestoneTag tags[$]);
            assert (has(tags, SqEnter)) else return 0;
            assert (!has(tags, SqFlush)) else return 0;
            assert (has(tags, SqExit)) else return 0;
            
            return 1;
        endfunction
    
        static function automatic logic checkRetiredLoad(input MilestoneTag tags[$]);
            assert (has(tags, LqEnter)) else return 0;
            assert (!has(tags, LqFlush)) else return 0;
            assert (has(tags, LqExit)) else return 0;
            
            return 1;
        endfunction
    
        static function automatic logic checkRetiredBranch(input MilestoneTag tags[$]);
            assert (has(tags, BqEnter)) else return 0;
            assert (!has(tags, BqFlush)) else return 0;
            assert (has(tags, BqExit)) else return 0;
            
            return 1;
        endfunction
    
        static function automatic logic checkRetiredIq(input MilestoneTag tags[$]);
            assert (has(tags, IqEnter)) else return 0;
            assert (!has(tags, IqFlush)) else return 0;
            assert (has(tags, IqExit)) else return 0;
            
            return 1;
        endfunction
    
        static function automatic logic checkKilledStore(input MilestoneTag tags[$]);
            assert (has(tags, SqEnter)) else return 0;
            assert (has(tags, SqFlush) ^ has(tags, SqExit)) else return 0;
            
            return 1;
        endfunction
    
        static function automatic logic checkKilledLoad(input MilestoneTag tags[$]);
            assert (has(tags, LqEnter)) else return 0;
            assert (has(tags, LqFlush) ^ has(tags, LqExit)) else return 0;
            
            return 1;
        endfunction
    
        static function automatic logic checkKilledBranch(input MilestoneTag tags[$]);
            assert (has(tags, BqEnter)) else return 0;
            assert (has(tags, BqFlush) ^ has(tags, BqExit)) else return 0;
            
            return 1;
        endfunction
    
        static function automatic logic checkKilledIq(input MilestoneTag tags[$]);
            assert (has(tags, IqEnter)) else return 0;
            assert (has(tags, IqFlush) ^ has(tags, IqExit)) else return 0;
            
            return 1;
        endfunction
    
        static function automatic logic has(input MilestoneTag q[$], input Milestone m);
            MilestoneTag found[$] = q.find_first with (item.kind == m);
            return found.size() > 0;
        endfunction


        function automatic logic checkOk(input InsId id, input Unum firstUop, input int nU);
            MilestoneTag tagsU_N[$][$];
            
            MilestoneTag tags[$] = records[id].tags;
            ExecClass eclass = determineClass(tags);

            for (int u = 0; u < nU; u++) begin
                tagsU_N.push_back(recordsU[firstUop + u].tags);
            end

            if (eclass == EC_KilledCommit) return checkKilledCommit(id, tags, tagsU_N);
            else if (eclass == EC_KilledOOO) return checkKilledOOO(id, tags, tagsU_N);
            else return checkRetired(id, tags, tagsU_N);
        endfunction


        // // TODO: find better way to test that reissue happened
        // function automatic void assertReissue();
        //     assert (reissuedId != -1) else $fatal(2, "Not found reissued!");
        // endfunction

    endclass


    
    function automatic UopInfoQ splitUop(input UopInfo uinfo);    
        int nDests = 0;
    
        UopInfoQ res;
        UopInfo current = uinfo;
        current.id.s = 0;
    
        if (isControlUop(current.name)) return res; // 0 uops
        
        // Store ops: split into adr and data
        else if (current.name inside {UOP_mem_sti, UOP_mem_sts,   UOP_mem_stib, UOP_mem_stid,  UOP_mem_stc}) begin
            UopInfo sd;// = DEFAULT_UOP_INFO;
            sd.id = '{current.id.m, 1};
            sd.name = UOP_data_int;
            sd.physDest = -1;
            sd.argsE = '{default: 0};
            sd.deps = DEFAULT_INS_DEPS;

            sd.barrier = -1;
            sd.memoryDep = -1;

            sd.deps.types[2] = current.deps.types[2];
            sd.deps.sources[2] = current.deps.sources[2];
            sd.deps.producers[2] = current.deps.producers[2];
            sd.argsE[2] = current.argsE[2];
            
            current.deps.types[2] = SRC_ZERO;
            current.deps.sources[2] = 0;
            current.deps.producers[2] = UID_NONE;
            current.argsE[2] = 0;
            
            res.push_back(current);
            res.push_back(sd);
        end
        else if (current.name inside {UOP_mem_stf, UOP_mem_stfd}) begin
            UopInfo sd;// = DEFAULT_UOP_INFO;
            sd.id = '{current.id.m, 1};
            sd.name = UOP_data_fp;
            sd.physDest = -1;
            sd.argsE = '{default: 0};
            sd.deps = DEFAULT_INS_DEPS;

            sd.barrier = -1;
            sd.memoryDep = -1;

            sd.deps.types[2] = current.deps.types[2];
            sd.deps.sources[2] = current.deps.sources[2];
            sd.deps.producers[2] = current.deps.producers[2];
            sd.argsE[2] = current.argsE[2];
            
            current.deps.types[2] = SRC_ZERO;
            current.deps.sources[2] = 0;
            current.deps.producers[2] = UID_NONE;
            current.argsE[2] = 0;
            
            res.push_back(current);
            res.push_back(sd);
        end
        // Branches: split into condition, (target if from register), link
        else if (1 && current.name inside {UOP_br_z, UOP_br_nz, UOP_bc_l}) begin
            UopInfo lk;// = DEFAULT_UOP_INFO;
            lk.id = '{current.id.m, 1};
            lk.name = UOP_int_link;
            lk.vDest = current.vDest;
                
            lk.physDest = -1;
            lk.argsE = '{default: 0};
            lk.deps = DEFAULT_INS_DEPS;

            lk.barrier = -1;
            lk.memoryDep = -1;

            lk.resultE = current.resultE;

            current.vDest = -1;

            res.push_back(current);
            res.push_back(lk);
        end
        else if (current.name inside {UOP_i2f}) begin
            UopInfo sd;
            sd.id = '{current.id.m, 1};
            sd.name = UOP_data_int;
            sd.physDest = -1;
            sd.argsE = '{default: 0};
            sd.deps = DEFAULT_INS_DEPS;

            sd.barrier = -1;
            sd.memoryDep = -1;

            sd.deps.types[2] = current.deps.types[0];
            sd.deps.sources[2] = current.deps.sources[0];
            sd.deps.producers[2] = current.deps.producers[0];
            sd.argsE[2] = current.argsE[0];
            
            current.deps.types[0] = SRC_ZERO;
            current.deps.sources[0] = 0;
            current.deps.producers[0] = UID_NONE;
            current.argsE[0] = 0;

            res.push_back(current);
            res.push_back(sd);
        end
        else if (current.name inside {UOP_f2i}) begin
            UopInfo sd;
            sd.id = '{current.id.m, 1};
            sd.name = UOP_data_fp;
            sd.physDest = -1;
            sd.argsE = '{default: 0};
            sd.deps = DEFAULT_INS_DEPS;

            sd.barrier = -1;
            sd.memoryDep = -1;

            sd.deps.types[2] = current.deps.types[0];
            sd.deps.sources[2] = current.deps.sources[0];
            sd.deps.producers[2] = current.deps.producers[0];
            sd.argsE[2] = current.argsE[0];
            
            current.deps.types[0] = SRC_ZERO;
            current.deps.sources[0] = 0;
            current.deps.producers[0] = UID_NONE;
            current.argsE[0] = 0;

            res.push_back(current);
            res.push_back(sd);
        end
        else
            res.push_back(current);
        
        
        foreach (res[i])
            if (uopHasIntDest(res[i].name) || uopHasFloatDest(res[i].name)) nDests++;
        
        assert (nDests <= 1) else $error("Multiple dests for op %p", uinfo.name);
        
        return res;
    endfunction

endpackage
