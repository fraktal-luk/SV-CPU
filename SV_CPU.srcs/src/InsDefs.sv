
package InsDefs;

    import Base::*;

    typedef Dword Mword;

    localparam int MWORD_SIZE = $size(Mword);


    function automatic Mword w2m(Word w);
        return $signed(w);
    endfunction


    typedef Mword Mword3[3];
    typedef Mword Mword4[4];

    localparam int PAGE_SIZE = 4096;

        localparam Mword HANDLER_BASE = 4*PAGE_SIZE; // TMP

    // Handler addresses
    localparam Mword IP_ERROR     = HANDLER_BASE + 'h00000100;
    localparam Mword IP_CALL      = HANDLER_BASE + 'h00000180;
    localparam Mword IP_RESET     = HANDLER_BASE + 'h00000200;
    localparam Mword IP_INT       = HANDLER_BASE + 'h00000280;
    localparam Mword IP_EXC       = HANDLER_BASE + 'h00000300;
    localparam Mword IP_FETCH_EXC = HANDLER_BASE + 'h00000380;
    localparam Mword IP_MEM_EXC   = HANDLER_BASE + 'h00000400;
    localparam Mword IP_DB_CALL   = HANDLER_BASE + 'h00000480;
    localparam Mword IP_DB_BREAK  = HANDLER_BASE + 'h00000500;
    localparam Mword IP_ARITH_EXC = HANDLER_BASE + 'h00000580;


    typedef enum {
        F_none,
        F_noRegs,
        F_jumpLong, F_jumpLink, F_jumpCond,
        F_intImm16, F_intImm10,
        F_intStore16, F_intStore10, F_floatLoad10, F_floatLoad16, F_floatStore10, F_floatStore16,
        F_sysLoad, F_sysStore,
        F_int1R, F_int2R, F_int3R, 
        F_float1R, F_float2R, F_float3R,
        F_floatToInt, F_intToFloat,
            F_floatCmpToInt // 2 FP sources, Int dest
    } InstructionFormat;


    typedef enum {
        P_intAlu = 0,
        P_floatOp = 1,
        P_intMem = 2,
        P_floatMem = 3,
        P_sysMem = 4,
        P_intAluImm = 5,
        
        P_sysControl = 7,

        P_ja = 8,
        P_jl = 9,
        P_jz = 10,
        P_jnz = 11,

        P_addI = 16,
        P_addH = 17, 
   
        P_intLoadW16 = 20,
        P_intStoreW16 = 21,
        P_floatLoadW16 = 22,
        P_floatStoreW16 = 23,
            
            P_intLoadB16 = 24,
            P_intStoreB16 = 25,

            P_intLoadD16 = 26,
            P_intStoreD16 = 27,

            P_floatLoadD16 = 28,
            P_floatStoreD16 = 29,


            P_f2i = 30,
            P_i2f = 31,

        P_none = -1
    } Primary;


    typedef enum {
        // P_intAlu          
        S_intLogic = 64*P_intAlu + 0,
        S_intArith = 64*P_intAlu + 1,
        S_jumpReg  = 64*P_intAlu + 2,
        S_intMul   = 64*P_intAlu + 3,
         
        // P_intAluImm
        S_intShiftLogical = 64*P_intAluImm + 0,
        S_intShiftArith   = 64*P_intAluImm + 1,
        S_intRotate       = 64*P_intAluImm + 2,
         
        // P_floatOp
        S_floatMove   = 64*P_floatOp + 0, // TMP
        S_floatArith  = 64*P_floatOp + 1, // TMP
            S_floatMoveFP = 64*P_floatOp + 3, // FP move, sign ops, with FP dest  
            S_floatMoveInt = 64*P_floatOp + 4, // FP move with Int dest
            
            S_floatArith2_f32  = 64*P_floatOp + 5, // 
            S_floatCmpFP_f32 = 64*P_floatOp + 6, // FP cmp with FP dest
            S_floatCmpInt_f32 = 64*P_floatOp + 7, // FP cmp with Int dest
            S_floatClassFP_f32 = 64*P_floatOp + 8,
            S_floatClassInt_f32 = 64*P_floatOp + 9,
            
            S_floatConvFP       = 64*P_floatOp + 10,
            S_floatConvFromInt = 64*P_floatOp + 11,
            S_floatConvToIntFP = 64*P_floatOp + 12,
            S_floatConvToIntInt = 64*P_floatOp + 13,
            S_floatIntegerOp  = 64*P_floatOp + 14,

            S_floatArith2_f64  = 64*P_floatOp + 15, // 
            S_floatCmpFP_f64 = 64*P_floatOp + 16, // FP cmp with FP dest
            S_floatCmpInt_f64 = 64*P_floatOp + 17, // FP cmp with Int dest
            S_floatClassFP_f64 = 64*P_floatOp + 18,
            S_floatClassInt_f64 = 64*P_floatOp + 19,

            // FMA:  xA + yBC, xy is 1 of 4 combinations of +- 

            S_fma32pp         = 64*P_floatOp + 56,
            S_fma32pm         = 64*P_floatOp + 57,
            S_fma32mp         = 64*P_floatOp + 58,
            S_fma32mm         = 64*P_floatOp + 59,

            S_fma64pp         = 64*P_floatOp + 60,
            S_fma64pm         = 64*P_floatOp + 61,
            S_fma64mp         = 64*P_floatOp + 62,
            S_fma64mm         = 64*P_floatOp + 63,


        // P_intMem
        S_mbLoadB = 64*P_intMem + 0,
        S_mbStoreB = 64*P_intMem + 1,
        S_mbLoadF = 64*P_intMem + 2,
        S_mbStoreF = 64*P_intMem + 3,
        S_mbLoadBF = 64*P_intMem + 4,
        S_mbStoreBF = 64*P_intMem + 5,
        S_loadAq   = 64*P_intMem + 6,
        S_storeRel   = 64*P_intMem + 7,

            S_translate = 64*P_intMem + 8,
            S_invData = 64*P_intMem + 9,
            S_invIns = 64*P_intMem + 10,
            S_invTlb = 64*P_intMem + 11,
            S_prefData = 64*P_intMem + 12,
            S_prefIns = 64*P_intMem + 13,


        // P_floatMem
        // ???
         
        // P_sysMem
        S_sysLoad   = 64*P_sysMem + 0,
        S_sysStore  = 64*P_sysMem + 32,
         
            S_f2i   = 64*P_f2i + 0,
            S_i2f   = 64*P_i2f + 0,

        // P_sysControl                 
        S_sysUndef   = 64*P_sysControl + 0,
        S_sysError   = 64*P_sysControl + 1,
        S_sysCall    = 64*P_sysControl + 2,
        S_sysSync    = 64*P_sysControl + 3,
        S_sysReplay  = 64*P_sysControl + 4,
        S_sysHalt    = 64*P_sysControl + 5,
        S_sysSend    = 64*P_sysControl + 6,
        S_sysRetE    = 64*P_sysControl + 7,
        S_sysRetI    = 64*P_sysControl + 8,
            S_sysDbCall    = 64*P_sysControl + 9,
           
        S_none = -1               
    } Secondary;


    typedef enum {
        T_intAnd   = 32*S_intLogic + 0,
        T_intOr    = 32*S_intLogic + 1,
        T_intXor   = 32*S_intLogic + 2,

        T_intAdd   = 32*S_intArith + 0,
        T_intSub   = 32*S_intArith + 1,

            T_intCmpGtU = 32*S_intArith + 2,
            T_intCmpGtS = 32*S_intArith + 3,

            T_intShl   = 32*S_intArith + 4,


        T_intMul   = 32*S_intMul + 0,
        T_intMulHU = 32*S_intMul + 1,
        T_intMulHS = 32*S_intMul + 2,
        T_intDivU  = 32*S_intMul + 8,
        T_intDivS  = 32*S_intMul + 9,
        T_intRemU  = 32*S_intMul + 10,
        T_intRemS  = 32*S_intMul + 11,

        T_floatMove = 32*S_floatMove + 0,

        T_floatOr     = 32*S_floatArith + 0,
        T_floatAddInt = 32*S_floatArith + 1,
        T_floatMulInt = 32*S_floatArith + 2,
        T_floatDivInt = 32*S_floatArith + 3,
        T_floatGenInv = 32*S_floatArith + 4,
        T_floatGenOv  = 32*S_floatArith + 5,
        T_floatXor    = 32*S_floatArith + 6,
        T_floatAnd    = 32*S_floatArith + 7,
            T_floatAdd32 = 32*S_floatArith + 8,
            T_floatSub32 = 32*S_floatArith + 9,
            T_floatMul32 = 32*S_floatArith + 10,
            T_floatDiv32 = 32*S_floatArith + 11,
            T_floatCmpEq32 = 32*S_floatArith + 12,
            T_floatCmpGe32 = 32*S_floatArith + 13,
            T_floatCmpGt32 = 32*S_floatArith + 14,

            T_floatAdd64 = 32*S_floatArith + 16,
            T_floatSub64 = 32*S_floatArith + 17,
            T_floatMul64 = 32*S_floatArith + 18,
            T_floatDiv64 = 32*S_floatArith + 19,
            T_floatCmpEq64 = 32*S_floatArith + 20,
            T_floatCmpGe64 = 32*S_floatArith + 21,
            T_floatCmpGt64 = 32*S_floatArith + 22,

            T_floatMove32 = 32*S_floatMoveFP + 0,
            T_floatNeg32 = 32*S_floatMoveFP + 1,
            T_floatAbs32 = 32*S_floatMoveFP + 2,
            T_floatCpys32 = 32*S_floatMoveFP + 3,

            T_floatMove64 = 32*S_floatMoveFP + 4,
            T_floatNeg64 = 32*S_floatMoveFP + 5,
            T_floatAbs64 = 32*S_floatMoveFP + 6,
            T_floatCpys64 = 32*S_floatMoveFP + 7,


            T_floatConv32toU32 = 32*S_floatConvToIntFP + 0,
            T_floatConv32toS32 = 32*S_floatConvToIntFP + 1,
            T_floatConv32toU64 = 32*S_floatConvToIntFP + 2,
            T_floatConv32toS64 = 32*S_floatConvToIntFP + 3,
            T_floatConv64toU32 = 32*S_floatConvToIntFP + 4,
            T_floatConv64toS32 = 32*S_floatConvToIntFP + 5,
            T_floatConv64toU64 = 32*S_floatConvToIntFP + 6,
            T_floatConv64toS64 = 32*S_floatConvToIntFP + 7,

            T_floatConv32fromU32 = 32*S_floatConvFromInt + 0,
            T_floatConv32fromS32 = 32*S_floatConvFromInt + 1,
            T_floatConv32fromU64 = 32*S_floatConvFromInt + 2,
            T_floatConv32fromS64 = 32*S_floatConvFromInt + 3,
            T_floatConv64fromU32 = 32*S_floatConvFromInt + 4,
            T_floatConv64fromS32 = 32*S_floatConvFromInt + 5,
            T_floatConv64fromU64 = 32*S_floatConvFromInt + 6,
            T_floatConv64fromS64 = 32*S_floatConvFromInt + 7,

                T_translate = 32*S_translate + 0,

                T_invDataAdr = 32*S_invData + 0,
                T_invDataAll = 32*S_invData + 1,
                T_invInsAdr = 32*S_invIns + 0,
                T_invInsAll = 32*S_invIns + 1,
                T_invTlbAsid = 32*S_invTlb + 0,
                T_invTlbAdr = 32*S_invTlb + 1,
                T_invTlbAsidAdr = 32*S_invTlb + 2,
                T_invTlbAll = 32*S_invTlb + 3,

                T_prefData = 32*S_prefData,
                T_prefIns = 32*S_prefIns,

            T_f2i = 32*S_f2i + 0,
            T_i2f = 32*S_i2f+ 0,

        T_jumpRegZ  = 32*S_jumpReg + 0,
        T_jumpRegNZ = 32*S_jumpReg + 1,

        T_none = -1

    } Ternary;


    function automatic Primary toPrimary(input int n);
        Primary p;
        p = p.first();
        
        forever begin
            if (p == n) return p; 
            
            if (p == p.last()) break;
            p = p.next();
        end
        
        return P_none;
    endfunction;

    function automatic Secondary toSecondary(input int n, input Primary p);
        Secondary s;
        s = s.first();
        
        forever begin
            if (s == 64*p + n) return s; 
            
            if (s == s.last()) break;
            s = s.next();
        end
        
        return S_none;
     endfunction;
    
    function automatic Ternary toTernary(input int n, input Primary p, input Secondary s);
        Ternary t;
        t = t.first();
        
        forever begin
            if (t == 32*s + n) return t;
            if (t == t.last()) break;
            t = t.next();
        end
        
        return T_none;
    endfunction;


    typedef enum {
            O_fail, // When mnemonic not known

        O_undef,
            O_fetchError,
            O_fpDisabled,

        O_call,
            O_dbcall,
        O_sync,
        O_retE,
        O_retI,
        O_replay,
        O_error,
        O_halt,
        O_send,
        
        O_jump,
        
        O_intAnd, O_intOr, O_intXor,
        O_intAdd, O_intSub,
        O_intAddH,
            O_intCmpGtU, O_intCmpGtS,
        
        O_intMul, O_intMulHU, O_intMulHS,
        O_intDivU, O_intDivS,
        O_intRemU, O_intRemS,
        
        O_intShiftLogical, O_intShiftArith, O_intRotate,
        
            O_floatMove, // Deprec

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


            O_floatConv32toU32, O_floatConv32toS32,
            O_floatConv32toU64, O_floatConv32toS64,
            O_floatConv64toU32, O_floatConv64toS32,
            O_floatConv64toU64, O_floatConv64toS64,

            O_floatConv32fromU32, O_floatConv32fromS32,
            O_floatConv32fromU64, O_floatConv32fromS64,
            O_floatConv64fromU32, O_floatConv64fromS32,
            O_floatConv64fromU64, O_floatConv64fromS64,


        O_intLoadW, O_intStoreW,
        O_intLoadD, O_intStoreD,
        O_intLoadB, O_intStoreB,


        O_floatLoadW, O_floatStoreW,
        O_floatLoadD, O_floatStoreD,


        O_intLoadAqW, O_intStoreRelW,

            O_invData, O_invDataAll, O_invInstruction, O_invInstructionAll,
            O_invTlbAsid, O_invTlbVadr, O_invTlbAsidVadr, O_invTlbAll,

            O_adrTranslate,

            O_prefData, O_prefIns,


        O_mbLoadB, O_mbLoadF, O_mbLoadBF, O_mbStoreB, O_mbStoreF, O_mbStoreBF,

        O_sysLoad, O_sysStore,

        O_f2i,
        O_i2f

    } Operation;


    typedef struct {
        InstructionFormat f;
        Primary p;
        Secondary s;
        Ternary t;
        Operation o;
    } InstructionDef;


    const InstructionDef defMap[string] = '{
        "undef":      '{F_none,  P_none, S_none, T_none, O_undef},
    
        "and_r":      '{F_int2R, P_intAlu, S_intLogic, T_intAnd, O_intAnd}, //int2R,
        "or_r":       '{F_int2R, P_intAlu, S_intLogic, T_intOr, O_intOr}, //int2R,
        "xor_r":      '{F_int2R, P_intAlu, S_intLogic, T_intXor, O_intXor}, //int2R,
        
        "add_i":      '{F_intImm16, P_addI, S_none, T_none, O_intAdd},//intImm16,
        "add_h":      '{F_intImm16, P_addH, S_none, T_none, O_intAddH},//intImm16,
        "add_r":      '{F_int2R, P_intAlu, S_intArith, T_intAdd, O_intAdd},//int2R,
        "sub_r":      '{F_int2R, P_intAlu, S_intArith, T_intSub, O_intSub},//int2R,

        "cgt_u":  '{F_int2R, P_intAlu, S_intArith, T_intCmpGtU, O_intCmpGtU},//int2R,
        "cgt_s":  '{F_int2R, P_intAlu, S_intArith, T_intCmpGtS, O_intCmpGtS},//int2R,
            
        "shl_r":       '{F_int2R, P_intAlu, S_intArith, T_intShl, O_intShiftLogical},

        "shl_i":      '{F_intImm10, P_intAluImm, S_intShiftLogical, T_none, O_intShiftLogical},//intImm10, 
        "sha_i":      '{F_intImm10, P_intAluImm, S_intShiftArith, T_none, O_intShiftArith},//intImm10, 
        "rot_i":      '{F_intImm10, P_intAluImm, S_intRotate, T_none, O_intRotate},//intImm10, 

        "mult":       '{F_int2R, P_intAlu, S_intMul, T_intMul, O_intMul},//int2R, 
        "mulh_s":     '{F_int2R, P_intAlu, S_intMul, T_intMulHU, O_intMulHS},//int2R, 
        "mulh_u":     '{F_int2R, P_intAlu, S_intMul, T_intMulHS, O_intMulHU},//int2R, 

        "div_s":      '{F_int2R, P_intAlu, S_intMul, T_intDivS, O_intDivS},//int2R, 
        "div_u":      '{F_int2R, P_intAlu, S_intMul, T_intDivU, O_intDivU},//int2R, 
        "rem_s":      '{F_int2R, P_intAlu, S_intMul, T_intRemS, O_intRemS},//int2R, 
        "rem_u":      '{F_int2R, P_intAlu, S_intMul, T_intRemU, O_intRemU},//int2R, 


//        "mov_f":      '{F_float1R, P_floatOp, S_floatMove, T_floatMove, O_floatMove},//float1R,

        "move_f32": '{F_float1R, P_floatOp, S_floatMoveFP, T_floatMove32, O_floatMove32},
        "neg_f32": '{F_float1R, P_floatOp, S_floatMoveFP, T_floatNeg32, O_floatNeg32},
        "abs_f32": '{F_float1R, P_floatOp, S_floatMoveFP, T_floatAbs32, O_floatAbs32},
        "cpys_f32": '{F_float2R, P_floatOp, S_floatMoveFP, T_floatCpys32, O_floatCpys32},

        "move_f64": '{F_float1R, P_floatOp, S_floatMoveFP, T_floatMove64, O_floatMove64},
        "neg_f64": '{F_float1R, P_floatOp, S_floatMoveFP, T_floatNeg64, O_floatNeg64},
        "abs_f64": '{F_float1R, P_floatOp, S_floatMoveFP, T_floatAbs64, O_floatAbs64},
        "cpys_f64": '{F_float2R, P_floatOp, S_floatMoveFP, T_floatCpys64, O_floatCpys64},


        "xor_f":      '{F_float2R, P_floatOp, S_floatArith, T_floatXor, O_floatXor},  // -- Float operations
        "and_f":      '{F_float2R, P_floatOp, S_floatArith, T_floatAnd, O_floatAnd},  // -- Float operations
        "or_f":       '{F_float2R, P_floatOp, S_floatArith, T_floatOr, O_floatOr},  // -- Float operations
        "addi_f":     '{F_float2R, P_floatOp, S_floatArith, T_floatAddInt, O_floatAddInt},  // -- Float operations
        "muli_f":     '{F_float2R, P_floatOp, S_floatArith, T_floatMulInt, O_floatMulInt},  // -- Float operations
        "divi_f":     '{F_float2R, P_floatOp, S_floatArith, T_floatDivInt, O_floatDivInt},  // -- Float operations

        "inv_f":      '{F_float2R, P_floatOp, S_floatArith, T_floatGenInv, O_floatGenInv},  // -- Float operations
        "ov_f":       '{F_float2R, P_floatOp, S_floatArith, T_floatGenOv,  O_floatGenOv},  // -- Float operations

        /*
                S_floatConvFP       = 64*P_floatOp + 10,
                S_floatConvFromInt = 64*P_floatOp + 11,
                S_floatConvToIntFP = 64*P_floatOp + 12,
                S_floatConvToIntInt = 64*P_floatOp + 13,
                S_floatIntegerOp  = 64*P_floatOp + 14,
        */

            // I32 -> F32
            "u32tof32":     '{F_float1R, P_floatOp, S_floatConvFromInt, T_floatConv32fromU32, O_floatConv32fromU32},
            // "s32tof32":
            // // I32 -> F64
            // "u32tof64":
            // "s32tof64":
            // // I64 -> F32
            // "u64tof32":
            // "s64tof32":
            // // I64 -> F64
            // "u64tof64":
            // "s64tof64":

            // // F32 -> I32
            // "f32tou32":     '{F_float1R, P_floatOp, S_floatConvToIntFP,              T_floatGenInv, O_floatGenInv},
            // "f32tos32":
            // // F64 -> I32
            // "f64tou32":
            // "f64tos32":
            // // F32 -> I64
            // "f32tou64":
            // "f32tos64":
            // // F64 -> I64
            // "f64tou64":
            // "f64tos64":
        
 

            "addf32":   '{F_float2R, P_floatOp, S_floatArith, T_floatAdd32, O_floatAdd32},
            "subf32":   '{F_float2R, P_floatOp, S_floatArith, T_floatSub32, O_floatSub32},
            "mulf32":   '{F_float2R, P_floatOp, S_floatArith, T_floatMul32, O_floatMul32},
            "divf32":   '{F_float2R, P_floatOp, S_floatArith, T_floatDiv32, O_floatDiv32},
            "cmpeqf32":   '{F_float2R, P_floatOp, S_floatArith, T_floatCmpEq32, O_floatCmpEq32},
            "cmpgef32":   '{F_float2R, P_floatOp, S_floatArith, T_floatCmpGe32, O_floatCmpGe32},
            "cmpgtf32":   '{F_float2R, P_floatOp, S_floatArith, T_floatCmpGt32, O_floatCmpGt32},

            "addf64":   '{F_float2R, P_floatOp, S_floatArith, T_floatAdd64, O_floatAdd64},
            "subf64":   '{F_float2R, P_floatOp, S_floatArith, T_floatSub64, O_floatSub64},
            "mulf64":   '{F_float2R, P_floatOp, S_floatArith, T_floatMul64, O_floatMul64},
            "divf64":   '{F_float2R, P_floatOp, S_floatArith, T_floatDiv64, O_floatDiv64},
            "cmpeqf64":   '{F_float2R, P_floatOp, S_floatArith, T_floatCmpEq64, O_floatCmpEq64},
            "cmpgef64":   '{F_float2R, P_floatOp, S_floatArith, T_floatCmpGe64, O_floatCmpGe64},
            "cmpgtf64":   '{F_float2R, P_floatOp, S_floatArith, T_floatCmpGt64, O_floatCmpGt64},



        "ldi_i":      '{F_intImm16,   P_intLoadW16,  S_none, T_none, O_intLoadW},
        "sti_i":      '{F_intStore16, P_intStoreW16, S_none, T_none, O_intStoreW},
        

        "ldi_d":      '{F_intImm16,   P_intLoadD16,  S_none, T_none, O_intLoadD},
        "sti_d":      '{F_intStore16, P_intStoreD16, S_none, T_none, O_intStoreD},


        "ld_b":    '{F_intImm16,   P_intLoadB16, S_none, T_none, O_intLoadB},
        "st_b":    '{F_intStore16, P_intStoreB16, S_none, T_none, O_intStoreB},



        "ldf_i":      '{F_floatLoad16,  P_floatLoadW16,  S_none, T_none, O_floatLoadW},
        "stf_i":      '{F_floatStore16, P_floatStoreW16,  S_none, T_none, O_floatStoreW},


        "ldf_d":      '{F_floatLoad16,  P_floatLoadD16,  S_none, T_none, O_floatLoadD},
        "stf_d":      '{F_floatStore16, P_floatStoreD16,  S_none, T_none, O_floatStoreD},


        "ldaq":  '{F_intImm10, P_intMem,   S_loadAq,   T_none, O_intLoadAqW},
        "stc":   '{F_intStore10, P_intMem, S_storeRel, T_none, O_intStoreRelW},                           


        "mb_ld_b":    '{F_noRegs, P_intMem, S_mbLoadB, T_none, O_mbLoadB},
        "mb_ld_f":    '{F_noRegs, P_intMem, S_mbLoadF, T_none, O_mbLoadF},
        "mb_ld_bf":    '{F_noRegs, P_intMem, S_mbLoadBF, T_none, O_mbLoadBF},
        "mb_st_b":    '{F_noRegs, P_intMem, S_mbStoreB, T_none, O_mbStoreB},
        "mb_st_f":    '{F_noRegs, P_intMem, S_mbStoreF, T_none, O_mbStoreF},
        "mb_st_bf":    '{F_noRegs, P_intMem, S_mbStoreBF, T_none, O_mbStoreBF},


        "invd":        '{F_int1R, P_intMem, S_invData, T_invDataAdr, O_invData},
        "invd_a":      '{F_noRegs, P_intMem, S_invData, T_invDataAll, O_invDataAll},
        "invi":        '{F_int1R, P_intMem, S_invIns, T_invInsAdr, O_invInstruction},
        "invi_a":      '{F_noRegs, P_intMem, S_invIns, T_invInsAll, O_invInstructionAll},

        "invt_i":       '{F_int1R, P_intMem, S_invTlb, T_invTlbAsid, O_invTlbAsid},
        "invt_v":       '{F_int1R, P_intMem, S_invTlb, T_invTlbAdr, O_invTlbVadr},
        "invt_iv":      '{F_int1R, P_intMem, S_invTlb, T_invTlbAsidAdr, O_invTlbAsidVadr},
        "invt_a":       '{F_noRegs, P_intMem, S_invTlb, T_invTlbAll, O_invTlbAll},

        "tr":           '{F_int1R, P_intMem, S_translate, T_translate, O_adrTranslate},

        "prefd":        '{F_int1R, P_intMem, S_prefData, T_prefData, O_prefData},

        "prefi":        '{F_int1R, P_intMem, S_prefIns, T_prefIns, O_prefIns},


        "lds":        '{F_sysLoad,  P_sysMem,  S_sysLoad, T_none, O_sysLoad},
        "sts":        '{F_sysStore, P_sysMem,  S_sysStore, T_none, O_sysStore},
        
            "m2i":      '{F_floatToInt, P_f2i, S_f2i, T_f2i, O_f2i},
            "m2f":      '{F_intToFloat, P_i2f, S_i2f, T_i2f, O_i2f},


        "jz_i":       '{F_jumpCond, P_jz, S_none, T_none, O_jump},
        "jz_r":       '{F_int2R, P_intAlu, S_jumpReg, T_jumpRegZ, O_jump},
        "jnz_i":      '{F_jumpCond, P_jnz, S_none, T_none, O_jump},
        "jnz_r":      '{F_int2R, P_intAlu, S_jumpReg, T_jumpRegNZ, O_jump},
        "ja":         '{F_jumpLong, P_ja, S_none, T_none, O_jump},
        "jl":         '{F_jumpLink, P_jl, S_none, T_none, O_jump},
        
        "sys_rete":   '{F_noRegs, P_sysControl, S_sysRetE, T_none, O_retE},
        "sys_reti":   '{F_noRegs, P_sysControl, S_sysRetI, T_none, O_retI},
        "sys_halt":   '{F_noRegs, P_sysControl, S_sysHalt, T_none, O_halt},
        "sys_sync":   '{F_noRegs, P_sysControl, S_sysSync, T_none, O_sync},
        "sys_replay": '{F_noRegs, P_sysControl, S_sysReplay, T_none, O_replay},
        "sys_error":  '{F_noRegs, P_sysControl, S_sysError, T_none, O_error},
        "sys_call":   '{F_noRegs, P_sysControl, S_sysCall, T_none, O_call},
        "sys_send":   '{F_noRegs, P_sysControl, S_sysSend, T_none, O_send},
        "sys_dbcall":   '{F_noRegs, P_sysControl, S_sysDbCall, T_none, O_dbcall},
        "sys_undef":    '{F_none,  P_none, S_none, T_none, O_undef}
    };


    typedef struct {
        string asmForm;
        string decoding;
        string typeSpec;
    } FormatSpec;

    const FormatSpec parsingMap[InstructionFormat] = '{
        F_none:          '{"    ", "0,000", "0,000"},
    
        F_noRegs :       '{"    ", "0,000", "0,000"},
    
        F_jumpLong :     '{"1   ", "0,0L0", "i,ic0"},
        F_jumpLink :     '{"d1  ", "a,0J0", "i,ic0"},
        F_jumpCond :     '{"01  ", "0,aJ0", "i,ic0"},
        
        F_intImm16 :     '{"d01 ", "a,bH0", "i,ic0"},
        F_intImm10 :     '{"d01 ", "a,bX0", "i,ic0"},
        
        F_intStore16 :   '{"201 ", "0,bHa", "i,ici"},
        F_intStore10 :   '{"201 ", "0,bXa", "i,ici"},
        
        F_floatLoad16 :  '{"d01 ", "a,bH0", "f,ic0"},
        F_floatLoad10 :  '{"d01 ", "a,bX0", "f,ic0"},
        
        F_floatStore16 : '{"201 ", "0,bHa", "i,icf"},
        F_floatStore10 : '{"201 ", "0,bXa", "i,icf"},
    
        F_sysLoad :      '{"d01 ", "a,bX0", "i,ic0"},

        F_sysStore :     '{"201 ", "0,bXa", "0,ici"},
    
        F_int3R :        '{"d012", "a,bcd", "i,iii"},
        F_int2R :        '{"d01 ", "a,bc0", "i,ii0"},
        F_int1R :        '{"d0  ", "a,b00", "i,i00"},
    
        F_float3R :      '{"d012", "a,bcd", "f,fff"},
        F_float2R :      '{"d01 ", "a,bc0", "f,ff0"},
        F_float1R :      '{"d0  ", "a,b00", "f,f00"},
        
        F_floatToInt :   '{"d0  ", "a,b00", "i,f00"},
        F_intToFloat :   '{"d0  ", "a,b00", "f,i00"},
        F_floatCmpToInt: '{"d0  ", "a,bc0", "i,ff0"}
    };


    function automatic logic matchDefinition(input InstructionDef pattern, candidate);
        return (candidate.p == pattern.p) && (candidate.s inside {S_none, pattern.s}) && (candidate.t inside {T_none, pattern.t});
    endfunction

    function automatic InstructionDef getDef(input string s);
        if (defMap.exists(s)) return defMap[s];

        //$error("Unrecognized mnemonic encountered: %s", s);
        return '{F_none, P_none, S_none, T_none, O_fail};
    endfunction

    function automatic string findMnemonic(input InstructionDef def);
        string found[$] = defMap.find_first_index with (matchDefinition(def, item));
        
        if (found.size() == 0) return "undef";        
        assert (found.size() == 1) else $fatal("No single definition for %p, %d", def, found.size());

        return found[0];               
    endfunction


/*
    System registers
    
    0: device ID (readonly)
    1: status (RW)
    2: exception adr
    3: interrupt adr
    4: exc saved status
    5: int saved status
    6: exc syndrome?
    7: int syndrome>     
    8:   exc mem access
    9: FP status
    a: mem control
    b: page table base 0
    c: page table base 1
    d: 
    e:
    f: 
    
*/

/*
    needed:
      Registers:
        page table base
        ?(page table base user)
        ?(page table base kernel)
        timer .....
        syndrome (different regs for exc/int/db?)
        mem adr (address where mem instruction tried to do something wrong)
        
      Fields: (# denotes params not in status reg)
        privilege level
        (interrupt level?)
        int mask
        #mmu enable
        #cache enable (different ones?)
        step mode
        (other db flags: adr breakpoint, data breakpoint?)
        FP enable (other ISA subset enables?)

      Notes:
        In User mode MMU must not be disabled
        Access to any sys reg is forbidden in user mode?
            !!What about FP control?
        Returns (retE, retI, ...?) are special because they transfer the value of some specified register to status reg
          This reg holds: privilege level, step mode?, int mask?, FP enable?
          Those fields are a subset of state that needs to be changed on typical task switches (and can fit in a single register)
          MMU enable and cache enable are not in it - they are disabled on reset, and after setup they are expected to be on. We don't have user processes without MMU or caching 
          The fields in status reg are conceptually modified at the same time when either an event (exception, int, syscall, dbcall) happens or a return happens
        Registers are either readonly or RW 


        Status reg fields:
                privilege level - 2/3 bits?
                int level       - 2/3 bits?
            OR:
               priv level: 4b [3] - 1000 interrupt?, 0001 - SV, 0000 - user
            int mask level  - 4 bits?
            dbstep - 1 b
            FP en - 1 b
        
        Status reg layout:
        ... 31 | 30 | 29 | 28 | 27 | 26 | 25 | 24 | 23 | 22 | 21 | 20 | 19 | 18 | 17 | 16 | 15 | 14 | 13 | 12 | 11 | 10 | 09 | 08 | 07 | 06 | 05 | 04 | 03 | 02 | 01 | 00 |
        
        
        Mem control reg:
            MMU en
            icache en
            cache en
        
            DEV: bits 2:0 either 000 - physical uncached mode or 111 - virtual cached mode
        
        FP status reg:
        
        
*/

    typedef enum {
        PE_NONE = 0,
        
        PE_FETCH_INVALID_ADDRESS = 16 + 0,
        PE_FETCH_UNALIGNED_ADDRESS = 16 + 1,
        PE_FETCH_TLB_MISS = 16 + 2, // HW
        PE_FETCH_UNMAPPED_ADDRESS = 16 + 3,
        PE_FETCH_DISALLOWED_ACCESS = 16 + 4,
        PE_FETCH_UNCACHED = 16 + 5, // HW
        PE_FETCH_CACHE_MISS = 16 + 6, // HW
        PE_FETCH_NONEXISTENT_ADDRESS = 16 + 7,

        PE_MEM_INVALID_ADDRESS = 3*16 + 0,
        PE_MEM_UNALIGNED_ADDRESS = 3*16 + 1, // when crossing blocks/pages
        PE_MEM_TLB_MISS = 3*16 + 2, // HW
        PE_MEM_UNMAPPED_ADDRESS = 3*16 + 3,
        PE_MEM_DISALLOWED_ACCESS = 3*16 + 4,
        PE_MEM_UNCACHED = 3*16 + 5, // HW
        PE_MEM_CACHE_MISS = 3*16 + 6, // HW
        PE_MEM_NONEXISTENT_ADDRESS = 3*16 + 7,
        
        PE_ARITH_EXCEPTION = 4*16 + 0,
        
        PE_SYS_INVALID_ADDRESS = 5*16 + 0,
        PE_SYS_DISALLOWED_ACCESS = 5*16 + 1,
        PE_SYS_UNDEFINED_INSTRUCTION = 5*16 + 2,
        PE_SYS_ERROR = 5*16 + 3,
        PE_SYS_CALL = 5*16 + 4,
        PE_SYS_DISABLED_INSTRUCTION = 5*16 + 5, // FP op when SIMD off, etc
            PE_SYS_DBCALL = 5*16 + 6,

        PE_EXT_INTERRUPT = 6*16 + 0,
        PE_EXT_RESET = 6*16 + 1,
        PE_EXT_DEBUG = 6*16 + 2,

        // Internal, used by HW for control
        PE_HW_SYNC = 8*16 + 0,
        PE_HW_REFETCH = 8*16 + 1,
        PE_HW_RETE = 8*16 + 2,
        PE_HW_RETI = 8*16 + 3,
        PE_HW_SEND = 8*16 + 4

    } ProgramEvent;


    function automatic Mword programEvent2trg(input ProgramEvent evType);
        case (evType) inside
            [PE_FETCH_INVALID_ADDRESS : PE_FETCH_NONEXISTENT_ADDRESS]:
                return IP_FETCH_EXC;
            [PE_MEM_INVALID_ADDRESS : PE_MEM_NONEXISTENT_ADDRESS]:
                return IP_MEM_EXC;
            
            PE_ARITH_EXCEPTION:
                return IP_ARITH_EXC;
                
            PE_SYS_INVALID_ADDRESS:
                return IP_EXC;
            
            PE_SYS_ERROR:
                return IP_ERROR;

            PE_SYS_UNDEFINED_INSTRUCTION, PE_SYS_DISABLED_INSTRUCTION:
                return IP_EXC;

            PE_SYS_CALL:
                return IP_CALL;

            PE_SYS_DBCALL:
                return IP_DB_CALL;


            PE_EXT_DEBUG:
                return IP_DB_BREAK;

            PE_EXT_INTERRUPT:
                return IP_INT;

            PE_EXT_RESET:
                return IP_RESET;
                
            default: return 'x;
        endcase
    endfunction


    localparam Mword EXEC_LEVEL_EXC = 1;
    localparam Mword EXEC_LEVEL_INT = 16;




    localparam int V_INDEX_BITS = 12;


    //                            byte:  7766554433221100    
    localparam Mword VADR_LIMIT_LOW =  'h0001000000000000;  // 48b range 
    localparam Mword VADR_LIMIT_HIGH = 'hffff000000000000;

    localparam Dword PADR_LIMIT = 'h10000000000; // 40b range 





    function automatic logic isValidSysReg(Mword adr);
        return adr >= 0 && adr <= 31;    
    endfunction       


    // For fetch
    function automatic logic virtualAddressValid(input Mword vadr);
        return !$isunknown(vadr) && ($signed(vadr) < $signed(VADR_LIMIT_LOW)) && ($signed(vadr) >= $signed(VADR_LIMIT_HIGH));
    endfunction

    function automatic logic physicalAddressValid(input Dword padr);
        return !$isunknown(padr) && ($unsigned(padr) < $unsigned(PADR_LIMIT));
    endfunction


    function automatic Dword getPageBaseD(input Dword adr);
        Dword res = adr;
        res[V_INDEX_BITS-1:0] = 0;
        return res;
    endfunction

    function automatic Mword getPageBaseM(input Mword adr);
        Mword res = adr;
        res[V_INDEX_BITS-1:0] = 0;
        return res;
    endfunction

    // function automatic Dword adrLowD(input Dword adr);
    //     Dword res = adr;
    //     res[63:V_INDEX_BITS] = 0;
    //     return res;
    // endfunction

endpackage
