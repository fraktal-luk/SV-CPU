`timescale 1ns / 1fs

import Base::*;
import InsDefs::*;
import ControlRegisters::*;
import Asm::*;
import EmulationDefs::*;
import Emulation::*;
import AbstractSim::*;
import Insmap::*;

import Testing::*;


module ArchDesc0();
    localparam logic RUN_EMUL_TESTS = 1;
    localparam logic RUN_SIM_TESTS = 1;

    localparam time DELAY = 1;
    localparam int ITERATION_LIMIT = 2000;

    localparam time CYCLE = 10;


    squeue devTestsUnc = '{
        "Tests_DEV_unc",
        "Tests_DEV_basic"
    };

    squeue testsDevCached = '{
        "Tests_events",

        "Tests_fp32",
        "Tests_fp64",

        "Tests_misc",
        "Tests_barriers",
        "Tests_mem_simple",
        "Tests_mem_align",
        "Tests_mem_advanced",
        "Tests_sys_transfers",

        "Tests_fetch",
        "Tests_DEV_basic"
    };


    EmulTest emulTest(); // Checks basic behaviors

    string emulTestName, simTestName;

    CodeSecArr handlers;

    Emulator mainEmul = new();

    logic clk = 1;

    always #(CYCLE/2) clk = ~clk; 


    class EmulRunner extends TestRunner;        
        task automatic runTest(input string suiteName, input string name);
            runTestEmul(suiteName, name, mainEmul, gp);
            #DELAY;
        endtask
    endclass

    class SimRunner extends TestRunner;
        task automatic runTest(input string suiteName, input string name);            
            runTestSim(suiteName, name, gp);
        endtask
    endclass


    task automatic runIntTestEmul(ref Emulator emul, input string name);
        GlobalParams gp = Test_fillGpCached();

        CodeSecArr testSections = processFile({codeDir, name, ".txt"});

        $display("Emulation event/int tests");

        emulTestName = name;

        resetAll(emul);

        setTestMemories_N(testSections, emul.progMem, emul.dataMem, handlers);

        emul.initCore(gp.initialCregs, gp.insPageMap, gp.dataPageMap);

        for (int iter = 0; 1; iter++) begin
            if (iter == 3) begin 
                emul.interrupt();
                #DELAY;
            end

            emul.executeStep();
            if (isErrorStatus(emul)) $fatal(2, ">>>> Emulation in error state\nTest name: events_int");
            if (iter >= ITERATION_LIMIT) $fatal(2, "Exceeded max iterations in test %s", "events_int");
            if (isSendingStatus(emul)) break;
            emul.drain();
            emul.catchDbTrap();
            #DELAY;
        end

        #DELAY;
    endtask


    task automatic runTestEmul(input string suiteName, input string name, ref Emulator emul, input GlobalParams gp);
        string prefix = {"dir_", suiteName, "/"};
        CodeSecArr testSections = processFile({codeDir, prefix, name, ".txt"});

        //emulTestName = name;
            announceEmul(name);

        resetAll(emul);
        emul.progMem = new();
        emul.dataMem = new();
        setTestMemories_N(testSections, emul.progMem, emul.dataMem, handlers);

        emul.initCore(gp.initialCregs, gp.insPageMap, gp.dataPageMap);
        emul.resetSignal();

        performEmul(emul);
        checkOutput(emul.dataMem, testSections);
    endtask


    task automatic performEmul(ref Emulator emul);
        for (int iter = 0; 1; iter++) begin
            emul.executeStep();
            if (isErrorStatus(emul)) begin
                emul.getBasicDbView();
                $fatal(2, ">>>> Emulation in error state\nTest name: %s\n%p", emulTestName, emul);
            end
            if (iter >= ITERATION_LIMIT) $fatal(2, "Exceeded max iterations in test %s", emulTestName);
            if (isSendingStatus(emul)) break;
            emul.drain();
            emul.catchDbTrap();
            #DELAY;
        end
    endtask


    /* Core sim */
    logic reset = 0, int0 = 0, done, wrong;
    Mword fetchAdr;

    AbstractCore core(
        .clk(clk),
        .interrupt(int0),
        .reset(reset),
        .sigOut(done)
        //.wrong(wrong) // UNUSED
    );

    assign fetchAdr = core.dbSignals.insAdr; 


    task automatic runTestSim(input string suiteName, input string name, input GlobalParams gp);
        string prefix = {"dir_", suiteName, "/"};

        CodeSecArr testSections = processFile({codeDir, prefix, name, ".txt"});
        WordArray outputWay;

        #CYCLE announce(name);
        core.resetForTest();
        setTestMemories_N(testSections, core.programMem, core.dataMem, handlers);
        core.globalParams = gp;
        core.preloadForTest();

        startSim();
        awaitResult();

        // Compare outputs if cache enabled
        if (gp.initialCregs.memControl == 0) begin
            checkOutput(core.dataMem, testSections);
            return;
        end

        outputWay = core.dataCache.dataArray.readWholeWay(4);
        checkOutputWA(outputWay, testSections);
    endtask


    task automatic runIntTestSim(input string name);
        CodeSecArr testSections = processFile({codeDir, name, ".txt"});
        WordArray outputWay;

        GlobalParams gp = Test_fillGpCached();
        gp.initialCregs.memControl = 7;

        #CYCLE announce(name);
        core.resetForTest();
        setTestMemories_N(testSections, core.programMem, core.dataMem, handlers);
        core.globalParams = gp;
        core.preloadForTest();

        startSim();

        // The part that differs from regular sim test
        #(10*CYCLE); // FUTURE: should be wait for clock instead of delay?
        pulseInt0();
        awaitResult();

        outputWay = core.dataCache.dataArray.readWholeWay(4);
        checkOutputWA(outputWay, testSections);
    endtask


    task automatic simMain();
        EmulRunner emRunner = new();
        TestRunner trEm = emRunner;

        SimRunner runner = new();
        TestRunner trSim = runner;

        handlers = processFile({codeDir, "common_code/handlers.txt"});

        if (RUN_EMUL_TESTS) begin
            runIntTestEmul(mainEmul, "dir_interrupts/events_int");

            trEm.gp = Test_fillGpCached();
            trEm.gp.initialCregs.memControl = 7; // enable all
            trEm.gp.initialCregs.fpStatus = 'h8000; // enable FP
            #CYCLE $display("\n>>>>>> Em  Dev tests\n");
            trEm.runSuites(testsDevCached);

            trEm.gp.initialCregs.memControl = 0;
            trEm.gp.initialCregs.fpStatus = 0;
            #CYCLE $display("\n>>>>>> Em  Dev tests unc\n");
            trEm.runSuites(devTestsUnc);

            @(posedge clk);
        end

        if (RUN_SIM_TESTS) begin
            trSim.gp = Test_fillGpCached();
            trSim.gp.initialCregs.memControl = 0;
            trSim.gp.initialCregs.fpStatus = 0;

            #CYCLE $display("\n>>>>>> Sim  Dev tests unc\n");
            trSim.runSuites(devTestsUnc);


            trSim.gp = Test_fillGpCached();
            trSim.gp.initialCregs.memControl = 7; // enable all
            trSim.gp.initialCregs.fpStatus = 'h8000; // enable FP 

            #CYCLE $display("\n>>>>>> Sim  Dev tests\n");
            trSim.runSuites(testsDevCached);

            // TODO: Make another section with whitebox tests
            //core.insMap.assertReissue();

            #CYCLE $display("\n>>>>>> Event/int tests\n");
            runIntTestSim("dir_interrupts/events_int");
            runIntTestSim("dir_interrupts/events_int2");


            #CYCLE $display("\n>>>>>> Sim  Whitebox tests\n");
            runWhiteboxTests();
        end

        $display(
            "\n----------------------------------------------\n       ALL TESTS DONE\n----------------------------------------------\n");
        $stop(2);
    endtask

    initial simMain();


    task automatic runWhiteboxTests();
        InsId foundIds[$];

        core.insMap.startSaving();

        core.insMap.clearSaved();
        runWhiteboxTest("dir_Tests_mem_simple/sf_deps1");

        // Verify that specific op was pulled back
        begin
            InstructionInfo info;
            Unum unum = -1;
            InstructionMap::UopRecord urecord;

            foundIds = core.insMap.savedMinfos.find_index with (item.basicData.adr == 'h2c);
            
            foreach (foundIds[i]) begin
                int pullbackIndex[$];

                // TODO: assert that everything is retired?

                info = core.insMap.savedMinfos[foundIds[i]];
                urecord = core.insMap.savedRecordsU[info.firstUop];
                pullbackIndex = urecord.tags.find_index with (item.kind == InstructionMap::IqPullback);

                assert (pullbackIndex.size() > 0) else $error("MOP %p not found pullback", info.id);
            end
        end

        core.insMap.clearSaved();
        //////////////////////////////////////////



        core.insMap.clearSaved();
        runWhiteboxTest("dir_Tests_DEV_basic/loop2");

        // Verify that specific op was pulled back
        begin
            InstructionInfo info;
            UopInfo uinfo;
            Unum unum = -1;
            InstructionMap::UopRecord urecord, producerUrecord;

            foundIds = core.insMap.savedMinfos.find_index with (item.basicData.adr == 'h1c);
            
            foreach (foundIds[i]) begin
                int issueIndexP[$], issueIndexC[$];
                
                Unum firstU, producerU;

                // TODO: assert that everything is retired?

                info = core.insMap.savedMinfos[foundIds[i]];

                firstU = info.firstUop;

                    uinfo = core.insMap.savedUinfos[info.firstUop];
                urecord = core.insMap.savedRecordsU[info.firstUop];

                   // $error("%p", urecord);

                producerU = core.insMap.savedMinfos[U2M(uinfo.deps.producers[0])].firstUop;

                producerUrecord = core.insMap.savedRecordsU[producerU];


                   // $error("%p", producerUrecord);

                issueIndexC = urecord.tags.find_first_index with (item.kind == InstructionMap::IqIssue);
                issueIndexP = producerUrecord.tags.find_first_index with (item.kind == InstructionMap::IqIssue);

                assert (urecord.tags[issueIndexC[0]].cycle == producerUrecord.tags[issueIndexP[0]].cycle + 1) else $error("Wrog cycles!");

                break;
            end
        end

        core.insMap.clearSaved();
    endtask


    task automatic runWhiteboxTest(input string name);
        CodeSecArr testSections = processFile({codeDir, name, ".txt"});
        WordArray outputWay;

        GlobalParams gp = Test_fillGpCached();
        gp.initialCregs.memControl = 7;

        #CYCLE announce({"whitebox - ", name});
        core.resetForTest();
        setTestMemories_N(testSections, core.programMem, core.dataMem, handlers);
        core.globalParams = gp;
        core.preloadForTest();

        startSim();

        // // The part that differs from regular sim test
        // #(10*CYCLE); // FUTURE: should be wait for clock instead of delay?
        // pulseInt0();
        awaitResult();

        // outputWay = core.dataCache.dataArray.readWholeWay(4);
        // checkOutputWA(outputWay, testSections);
    endtask


    task automatic startSim();
        //#CYCLE 
               reset <= 1;
        #CYCLE reset <= 0;
        #CYCLE;
    endtask

    task automatic awaitResult(); 
        wait (done);
        #CYCLE;
            #CYCLE;
    endtask


    task announceEmul(input string name);
        emulTestName = name;
        $display("> RUN: %s", name);
    endtask

    task announce(input string name);
        simTestName = name;
        $display("> RUN: %s", name);
    endtask

    task pulseInt0();
        int0 <= 1;
        #CYCLE;
        int0 <= 0;
        #CYCLE;
    endtask

endmodule
