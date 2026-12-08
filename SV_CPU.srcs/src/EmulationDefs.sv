
// Definitions needed for emulation and analysis of processor state, independent of implementation

package EmulationDefs;
    import Base::*;
    import InsDefs::*;
    import Asm::*;

    import ControlRegisters::*;
    
    import Arith::*;
    import Arith64::*;




    // (arch)
    // Not including memory
    function automatic logic isFloatCalcIns(input AbstractInstruction ins);
        return ins.def.o inside {
            O_floatMove32,
            O_floatNeg32,
            O_floatAbs32,
            O_floatCpys32,

            O_floatMove64,
            O_floatNeg64,
            O_floatAbs64,
            O_floatCpys64,

            O_floatXor,
            O_floatAnd,
            O_floatOr,
            O_floatAddInt,
            O_floatMulInt,
            O_floatDivInt,

            O_floatGenInv,
            O_floatGenOv,

            O_floatAdd32,
            O_floatSub32,
            O_floatMul32,
            O_floatDiv32,

            O_floatCmpEq32,
            O_floatCmpGe32,
            O_floatCmpGt32,

            O_floatAdd64,
            O_floatSub64,
            O_floatMul64,
            O_floatDiv64,

            O_floatCmpEq64,
            O_floatCmpGe64,
            O_floatCmpGt64,


                O_floatConv32fromU32

        };
    endfunction

    // (arch)
    function automatic logic requiresFP(input AbstractInstruction ins);
        return ins.mnemonic inside {
            "xor_f",
            "and_f",
            "or_f",
            "addi_f",
            "muli_f",
            "divi_f",
            "inv_f",
            "ov_f",

            "addf32",
            "subf32",
            "mulf32",
            "divf32",
            "cmpeqf32",
            "cmpgef32",
            "cmpgtf32",

            "addf64",
            "subf64",
            "mulf64",
            "divf64",
            "cmpeqf64",
            "cmpgef64",
            "cmpgtf64",

            "ldf_i",
            "stf_i",
            "ldf_d",
            "stf_d",

            "move_f32",
            "neg_f32",
            "abs_f32",
            "cpys_f32",

                "u32tof32"

        };
    endfunction


    function automatic logic isBranchIns(input AbstractInstruction ins);
        return ins.def.o inside {O_jump};
    endfunction

    function automatic logic isBranchImmIns(input AbstractInstruction ins);
        return ins.mnemonic inside {"ja", "jl", "jz_i", "jnz_i"};
    endfunction

    function automatic logic isBranchAlwaysIns(input AbstractInstruction ins);
        return ins.mnemonic inside {"ja", "jl"};
    endfunction

    function automatic logic isBranchRegIns(input AbstractInstruction ins);
        return ins.mnemonic inside {"jz_r", "jnz_r"};
    endfunction       

    function automatic logic isMemIns(input AbstractInstruction ins);
        return ins.def.o inside {
                O_intLoadW, O_intStoreW, 
                O_intLoadD, O_intStoreD,
                O_floatLoadW, O_floatStoreW,
                O_floatLoadD, O_floatStoreD,
                O_intLoadB,  O_intStoreB,
                O_intLoadAqW, O_intStoreRelW,

                O_mbLoadB, O_mbLoadF, O_mbLoadBF, O_mbStoreB, O_mbStoreF, O_mbStoreBF,

                O_adrTranslate,
                O_prefData, O_prefIns,

                O_invData, O_invDataAll, O_invInstruction, O_invInstructionAll,
                O_invTlbAsid, O_invTlbVadr, O_invTlbAsidVadr, O_invTlbAll

                };
    endfunction

    function automatic logic isMemBarrierIns(input AbstractInstruction ins);
        return ins.def.o inside {
                O_mbLoadB, O_mbLoadF, O_mbLoadBF, O_mbStoreB, O_mbStoreF, O_mbStoreBF,    O_intLoadAqW
            };
    endfunction

    function automatic logic isMemBarrierFwIns(input AbstractInstruction ins);
        return ins.def.o inside {
                    O_mbLoadF, O_mbLoadBF, O_mbStoreF, O_mbStoreBF,         O_intLoadAqW
                };
    endfunction

    function automatic isCacheInvIns(input AbstractInstruction ins);
        return ins.def.o inside {O_invData, O_invDataAll, O_invInstruction, O_invInstructionAll,
                                 O_invTlbAsid, O_invTlbVadr, O_invTlbAsidVadr, O_invTlbAll};
    endfunction


    function automatic isNoAccessIns(input AbstractInstruction ins);
        return ins.def.o inside {O_adrTranslate, O_prefData, O_prefIns};
    endfunction

    function automatic logic isSysIns(input AbstractInstruction ins); // excluding sys load
        return ins.def.o inside {O_fetchError, O_fpDisabled,    O_undef,   O_error,  O_call,  O_dbcall, O_sync, O_retE, O_retI, O_replay, O_halt, O_send,     O_sysStore};
    endfunction

    function automatic logic isStaticEventIns(input AbstractInstruction ins); // excluding sys load
        return ins.def.o inside {O_fetchError,  O_fpDisabled,   O_undef,   O_error,  O_call,  O_dbcall, O_sync, O_retE, O_retI, O_replay, O_send};
    endfunction

    function automatic logic isSilentEventIns(input AbstractInstruction ins); // excluding sys load
        return ins.def.o inside {O_sync, O_retE, O_retI, O_replay, O_send};
    endfunction

    function automatic logic isLoadIns(input AbstractInstruction ins);
        return isLoadMemIns(ins) || isLoadSysIns(ins);
    endfunction

    function automatic logic isLoadSysIns(input AbstractInstruction ins);
        return (ins.def.o inside {O_sysLoad});
    endfunction

    function automatic logic isLoadAqIns(input AbstractInstruction ins);
        return (ins.def.o inside {O_intLoadAqW});
    endfunction

    function automatic logic isLoadMemIns(input AbstractInstruction ins);
        return (ins.def.o inside {O_intLoadW, O_intLoadD, O_floatLoadW,  O_floatLoadD,  O_intLoadB,   O_intLoadAqW});
    endfunction

    function automatic logic isStoreMemIns(input AbstractInstruction ins);
        return ins.def.o inside {O_intStoreW, O_intStoreD, O_floatStoreW,  O_floatStoreD,  O_intStoreB,   O_intStoreRelW};
    endfunction

//    function automatic logic isFloatLoadMemIns(input AbstractInstruction ins);
//        return (ins.def.o inside {O_floatLoadW});
//    endfunction

//    function automatic logic isFloatStoreMemIns(input AbstractInstruction ins);
//        return ins.def.o inside {O_floatStoreW};
//    endfunction

    function automatic logic isStoreRelIns(input AbstractInstruction ins);
        return (ins.def.o inside {O_intStoreRelW});
    endfunction

    function automatic logic isStoreSysIns(input AbstractInstruction ins);
        return ins.def.o inside {O_sysStore};
    endfunction

    function automatic logic isStoreIns(input AbstractInstruction ins);
        return isStoreMemIns(ins) || isStoreSysIns(ins);
    endfunction

 
    function automatic bit hasIntDest(input AbstractInstruction ins);
        return ins.def.o inside {
            O_jump,
            
            O_intAnd,
            O_intOr,
            O_intXor,
            
            O_intAdd,
            O_intSub,
            O_intAddH,
            
            O_intCmpGtU,
            O_intCmpGtS,
            
            O_intMul,
            O_intMulHU,
            O_intMulHS,
            O_intDivU,
            O_intDivS,
            O_intRemU,
            O_intRemS,
            
            O_intShiftLogical,
            O_intShiftArith,
            O_intRotate,
            
            O_intLoadW,
            O_intLoadD,
                
            O_intLoadB,
            
            O_intLoadAqW,
            O_intStoreRelW,
            
                O_adrTranslate,

            O_sysLoad,

            O_f2i
        };
    endfunction

    function automatic bit hasFloatDest(input AbstractInstruction ins);
        return ins.def.o inside {
            O_floatMove,

            O_floatXor,
            O_floatAnd,
            O_floatOr,

            O_floatAddInt,
            O_floatMulInt, O_floatDivInt,
            O_floatGenInv, O_floatGenOv,
                O_floatAdd32, O_floatSub32, O_floatMul32, O_floatDiv32, O_floatCmpEq32,O_floatCmpGe32, O_floatCmpGt32,
                O_floatAdd64, O_floatSub64, O_floatMul64, O_floatDiv64, O_floatCmpEq64,O_floatCmpGe64, O_floatCmpGt64,
                
                O_floatMove32, O_floatNeg32, O_floatAbs32, O_floatCpys32,
                O_floatMove64, O_floatNeg64, O_floatAbs64, O_floatCpys64,

                O_floatConv32fromU32,

            O_floatLoadW,
            O_floatLoadD,

            O_i2f
        };
    endfunction



    typedef struct {
        logic allowed;
        logic canRead;
        logic canWrite;
        logic canExec;
        logic cached;
    } DataLineDesc;

    localparam DataLineDesc DEFAULT_DATA_LINE_DESC = '{0, 0, 0, 0, 0};

    typedef struct {
        logic present; // TLB hit
        int asid;
        Mword vadr;
        DataLineDesc desc;
        Dword padr;
    } Translation;

    localparam Translation DEFAULT_TRANSLATION = '{
        present: 0,
        asid: 0,
        vadr: 'x,
        desc: DEFAULT_DATA_LINE_DESC,
        padr: 'x
    };



    // (emul) specific
    function automatic Mword getArgValue(input Mword intRegs[32], input Mword floatRegs[32], input int src, input byte spec);
        case (spec)
           "i": return (intRegs[src]);
           "f": return (floatRegs[src]);
           "c": return Mword'(src);
           "0": return 0;
           default: $fatal("Wrong arg spec");    
        endcase;
    endfunction

    function automatic Mword3 getArgs(input Mword intRegs[32], input Mword floatRegs[32], input int sources[3], input string typeSpec);
        Mword3 res;        
        foreach (sources[i]) res[i] = getArgValue(intRegs, floatRegs, sources[i], typeSpec[i+2]);

        return res;
    endfunction



    function automatic Mword calculateResult(input AbstractInstruction ins, input Mword3 vals, input Mword ip);
        Mword result;

        case (ins.def.o)            
            O_intAnd:  result = vals[0] & vals[1];
            O_intOr:   result = vals[0] | vals[1];
            O_intXor:  result = vals[0] ^ vals[1];
            
            O_intAdd:  result = vals[0] + vals[1];
            O_intSub:  result = vals[0] - vals[1];
            O_intAddH: result = vals[0] + (vals[1] << 16);

            O_intCmpGtU:  result = $unsigned(vals[0]) > $unsigned(vals[1]);
            O_intCmpGtS:  result = $signed(vals[0]) > $signed(vals[1]);

            O_intMul:   result = w2m( multiplyW(vals[0], vals[1]) ); 
            O_intMulHU: result = w2m( multiplyHighUnsignedW(vals[0], vals[1]) );
            O_intMulHS: result = w2m( multiplyHighSignedW(vals[0], vals[1]) );
            O_intDivU:  result = w2m( divUnsignedW(vals[0], vals[1]) );
            O_intDivS:  result = w2m( divSignedW(vals[0], vals[1]) );
            O_intRemU:  result = w2m( remUnsignedW(vals[0], vals[1]) );
            O_intRemS:  result = w2m( remSignedW(vals[0], vals[1]) );
            
            O_intShiftLogical: begin                
                if ($signed(vals[1]) >= 0) result = $unsigned(vals[0]) << vals[1];
                else                       result = $unsigned(vals[0]) >> -vals[1];
            end
            O_intShiftArith: begin                
                if ($signed(vals[1]) >= 0) result = $signed(vals[0]) << vals[1];
                else                       result = $signed(vals[0]) >> -vals[1];
            end
            O_intRotate: begin
                if ($signed(vals[1]) >= 0) result = {vals[0], vals[0]} << vals[1];
                else                       result = {vals[0], vals[0]} >> -vals[1];
            end

                // TODO: move Int<->FP transfers elsewhere? 
                O_i2f, O_f2i: result = vals[0];

            default: $fatal(2, "Unknown operation %p", ins.def.o);
        endcase
        
        // Some operations may have undefined cases but must not cause problems for the CPU
        if ((ins.def.o inside {O_intDivU, O_intDivS, O_intRemU, O_intRemS}) && $isunknown(result)) result = -1;
        
        return result;
    endfunction


    function automatic FpResult64 calculateResultFP(input AbstractInstruction ins, input Mword3 vals, input Mword ip, input logic[1:0] rm);
        FpResult64 result;
        Rounding rd = convertRM(RoundingMode'(rm));

        case (ins.def.o)
            O_floatMove32: result = '{NO_EXCEPTION, Word'(vals[0])};
            O_floatNeg32: result = '{NO_EXCEPTION,  Word'(vals[0] ^ 'h80000000)};
            O_floatAbs32: result = '{NO_EXCEPTION, Word'(vals[0] & 'h7FFFFFFF)};
            O_floatCpys32: result = '{NO_EXCEPTION, Word'( (vals[0] & 'h7FFFFFFF) | (vals[1] & 'h80000000) )}; 

            O_floatMove64: result = '{NO_EXCEPTION, Dword'(vals[0])};
            O_floatNeg64: result = '{NO_EXCEPTION,  Dword'(vals[0] ^ 'h8000000000000000)};
            O_floatAbs64: result = '{NO_EXCEPTION, Dword'(vals[0] & 'h7FFFFFFFFFFFFFFF)};
            O_floatCpys64: result = '{NO_EXCEPTION, Dword'( (vals[0] & 'h7FFFFFFFFFFFFFFF) | (vals[1] & 'h8000000000000000) )}; 


            O_floatXor:   result = '{NO_EXCEPTION, vals[0] ^ vals[1]};
            O_floatAnd:   result = '{NO_EXCEPTION, vals[0] & vals[1]};
            O_floatOr:   result = '{NO_EXCEPTION, vals[0] | vals[1]};
            O_floatAddInt: result = '{NO_EXCEPTION, vals[0] + vals[1]};
            O_floatMulInt: result = '{NO_EXCEPTION, vals[0] * vals[1]};
            O_floatDivInt: result = '{NO_EXCEPTION, vals[0] / vals[1]};

            O_floatGenInv: result = '{'{invalid: 1, default: 0}, 1};
            O_floatGenOv: result = '{'{overflow: 1, default: 0}, 1};


            O_floatAdd32: result = widenFP(TMP_addF32(vals[0], vals[1], rd));
            O_floatSub32: result = widenFP(TMP_subF32(vals[0], vals[1], rd));
                                    //'{NO_EXCEPTION, $shortrealtobits($bitstoshortreal(vals[0]) - $bitstoshortreal(vals[1]))};

            O_floatMul32: result = widenFP(TMP_mulF32(vals[0], vals[1], rd));
                                    //'{NO_EXCEPTION, $shortrealtobits($bitstoshortreal(vals[0]) * $bitstoshortreal(vals[1]))};
            O_floatDiv32: result = widenFP(TMP_div(vals[0], vals[1], rm));
                                    //'{NO_EXCEPTION, $shortrealtobits($bitstoshortreal(vals[0]) / $bitstoshortreal(vals[1]))};

            O_floatCmpEq32: result = widenFP(TMP_cmpF32(vals[0], vals[1], CMP_EQ, 0));
            O_floatCmpGe32: result = widenFP(TMP_cmpF32(vals[0], vals[1], CMP_GE, 0));
            O_floatCmpGt32: result = widenFP(TMP_cmpF32(vals[0], vals[1], CMP_GT, 0));

            //O_floatCmpGe32: result = '{NO_EXCEPTION, ($bitstoshortreal(vals[0]) >= $bitstoshortreal(vals[1]))};
            //O_floatCmpGt32: result = '{NO_EXCEPTION, ($bitstoshortreal(vals[0]) > $bitstoshortreal(vals[1]))};

            O_floatAdd64: result = TMP_addF64(vals[0], vals[1], rd);
            O_floatSub64: result = TMP_subF64(vals[0], vals[1], rd);
                                    //'{NO_EXCEPTION, $realtobits($bitstoreal(vals[0]) - $bitstoreal(vals[1]))};

            O_floatMul64: result = '{NO_EXCEPTION, $realtobits($bitstoreal(vals[0]) * $bitstoreal(vals[1]))};
            O_floatDiv64: result = '{NO_EXCEPTION, $realtobits($bitstoreal(vals[0]) / $bitstoreal(vals[1]))};
            
            O_floatCmpEq64: result = '{NO_EXCEPTION, ($bitstoreal(vals[0]) == $bitstoreal(vals[1]))};
            O_floatCmpGe64: result = '{NO_EXCEPTION, ($bitstoreal(vals[0]) >= $bitstoreal(vals[1]))};
            O_floatCmpGt64: result = '{NO_EXCEPTION, ($bitstoreal(vals[0]) > $bitstoreal(vals[1]))};


            O_floatConv32fromU32:  result = widenFP(TMP_int64toFP32(Word'(vals[0]), 0, rd));

            default: $fatal(2, "Unknown operation %p", ins.def.o);
        endcase

        return result;
    endfunction



    function automatic Mword calculateEffectiveAddress(input AbstractInstruction ins, input Mword3 vals);
        if (isMemBarrierIns(ins) && !isLoadMemIns(ins)) return 'x;
        return (ins.def.o inside {O_sysLoad, O_sysStore}) ? vals[1] : vals[0] + vals[1];
    endfunction


    typedef struct {
       Mword target;
       logic redirect;
    } ExecEvent;

    // 1 use
    function automatic ExecEvent resolveBranch(input AbstractInstruction abs, input Mword adr, input Mword3 vals);
        Mword3 args = vals;
        logic redirect = 0;
        Mword brTarget = (abs.mnemonic inside {"jz_r", "jnz_r"}) ? args[1] : adr + args[1];

        case (abs.mnemonic)
            "ja", "jl": redirect = 1;
            "jz_i": redirect = (args[0] == 0);
            "jnz_i": redirect = (args[0] != 0);
            "jz_r": redirect = (args[0] == 0);
            "jnz_r": redirect = (args[0] != 0);
            default: ;
        endcase

        return '{brTarget, redirect};
    endfunction


    typedef struct {
        logic send;
        logic exceptionRaised;
        logic dbEventPending;
        logic arithException;
        
        ProgramEvent eventType;        
    } CoreStatus;

    localparam CoreStatus DEFAULT_CORE_STATUS = '{eventType: PE_NONE, default: 0};


    typedef struct {
        Mword intRegs[32], floatRegs[32], sysRegs[32];
        Mword target;
    } CpuState;

    const Mword SYS_REGS_INITIAL[32] = '{0: -1, 1: 1, default: 0};


    function automatic CpuState initialState(input Mword trg);
        return '{intRegs: '{default: 0}, floatRegs: '{default: 0}, sysRegs: SYS_REGS_INITIAL, target: trg};
    endfunction


    // (emul specific)
    // Use in 1 function Emulation
    typedef struct {
        bit active;
        Mword vadr;
        Dword padr;
        Mword value;
        int size; // in bytes
    } MemoryWrite;

    const MemoryWrite DEFAULT_MEM_WRITE = '{active: 0, vadr: 'x, padr: 'x, value: 'x, size: -1};


    function automatic void writeIntReg(ref CpuState state, input int regNum, input Mword value);
        if (regNum == 0) return;
        assert (!$isunknown(value)) else $error("Writing unknown value! reg %d", regNum);
        state.intRegs[regNum] = value;
    endfunction

    function automatic void writeFloatReg(ref CpuState state, input int regNum, input Mword value);
        assert (!$isunknown(value)) else $error("Writing unknown value!");
        state.floatRegs[regNum] = value;
    endfunction


    function automatic void writeSysReg(ref CpuState state, input int regNum, input Mword value);
        // SR_SET
        state.sysRegs[regNum] = value;        
    endfunction

    function automatic void performLink(ref CpuState state, input AbstractInstruction ins, input Mword adr);
        writeIntReg(state, ins.dest, adr + 4);
    endfunction


    function automatic int getAccessSize(input AbstractInstruction ins);
        case (ins.def.o)
            O_intLoadW, O_intStoreW: return 4;
            O_intLoadD, O_intStoreD: return 8;
            O_intLoadB, O_intStoreB: return 1;

            O_floatLoadW, O_floatStoreW: return 4;
            O_floatLoadD, O_floatStoreD: return 8;

            O_intLoadAqW, O_intStoreRelW: return 4;

//            O_mbLoadB, O_mbLoadF, O_mbLoadBF, O_mbStoreB, O_mbStoreF, O_mbStoreBF,

            default: return -1;
        endcase
    endfunction



    function automatic void setStatusFromRegs(ref CoreStatus status, Mword sysRegs[32]);
        // syndrome
        status.eventType = ProgramEvent'(sysRegs[6]); // TODO: look also to sysRegs[7] (int syndrome) or refactor it?
    endfunction

    function automatic AbstractInstruction suppressDisabledInstruction(input AbstractInstruction ins, input logic fpEnabled);
        if (!fpEnabled && requiresFP(ins))
            return FP_DISABLED_INS;
        else 
            return ins;
    endfunction

    function automatic Rounding convertRM(input RoundingMode rm);
        case (rm)
            RM_Even: return RoundNearestEven;
            RM_Up: return RoundPlusInf;
            RM_Down: return RoundMinusInf;
            RM_Zero: return RoundZero; 
        endcase
    endfunction

endpackage
