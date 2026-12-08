
package UopList;

    import Base::*;
    import InsDefs::*;


    typedef enum {        
         // Per mnemonic
         UOP_none,
         
         UOP_ctrl_undef,
            UOP_ctrl_fetchError,
            UOP_ctrl_fp_disabled,

         UOP_int_and,
         UOP_int_or,
         UOP_int_xor,
        
         UOP_int_addc,
         UOP_int_addh,
        
         UOP_int_add,
         UOP_int_sub,
        
            UOP_int_cgtu,
            UOP_int_cgts,
        
            UOP_int_shl,

         UOP_int_shlc,
         UOP_int_shac,
         UOP_int_rotc,
        
         UOP_int_mul,
         UOP_int_mulhs,
         UOP_int_mulhu,
         UOP_int_divs, 
         UOP_int_divu,
         UOP_int_rems,
         UOP_int_remu,
        
         UOP_fp_move,
         UOP_fp_xor,
         UOP_fp_and,
         UOP_fp_or,
         UOP_fp_addi,
            UOP_fp_muli,
            UOP_fp_divi,
            UOP_fp_inv,
            UOP_fp_ov,

            UOP_fp_add32,
            UOP_fp_sub32,
            UOP_fp_mul32,
            UOP_fp_div32,
            UOP_fp_cmpeq32,
            UOP_fp_cmpge32,
            UOP_fp_cmpgt32,

                UOP_fp_move32,
                UOP_fp_neg32,
                UOP_fp_abs32,
                UOP_fp_cpys32,

            UOP_fp_add64,
            UOP_fp_sub64,
            UOP_fp_mul64,
            UOP_fp_div64,
            UOP_fp_cmpeq64,
            UOP_fp_cmpge64,
            UOP_fp_cmpgt64,

                UOP_fp_move64,
                UOP_fp_neg64,
                UOP_fp_abs64,
                UOP_fp_cpys64,


                UOP_fp_itof_u32_f32,


         UOP_mem_ldi,
         UOP_mem_sti,

            UOP_mem_ldib,
            UOP_mem_stib,

         UOP_mem_ldf,
         UOP_mem_stf,

            UOP_mem_ldid,
            UOP_mem_stid,

            UOP_mem_ldfd,
            UOP_mem_stfd,


            UOP_mem_lda,
            UOP_mem_stc,

            UOP_mem_mb_ld_b,
            UOP_mem_mb_ld_f,
            UOP_mem_mb_ld_bf,
            UOP_mem_mb_st_b,
            UOP_mem_mb_st_f,
            UOP_mem_mb_st_bf,


            UOP_mem_translate,
                UOP_mem_prefData,
                UOP_mem_prefIns,

            UOP_mem_invData,
            UOP_mem_invDataAll,
            UOP_mem_invIns,
            UOP_mem_invInsAll,
            UOP_mem_invTlbAsid,
            UOP_memInvTlbVadr,
            UOP_memInvTlbAsidVadr,
            UOP_mem_invTlbAll,

         UOP_mem_lds,
         UOP_mem_sts,
        
            UOP_int_link,
        
         UOP_bc_z,
         UOP_bc_nz,
         UOP_br_z,
         UOP_br_nz,
         UOP_bc_a,
         UOP_bc_l,
        
            // Store data
            UOP_data_int,
            UOP_data_fp,
        

            UOP_i2f,
            UOP_f2i,


         UOP_ctrl_rete,
         UOP_ctrl_reti,
         UOP_ctrl_halt,
         UOP_ctrl_sync,
         UOP_ctrl_refetch,
         UOP_ctrl_error,
         UOP_ctrl_call,
         UOP_ctrl_send,
            UOP_ctrl_dbcall
    
    } UopName;


    const UopName OP_DECODING_TABLE[string] = '{
        //default:      UOP_ctrl_undef,
        
        "unknown":    UOP_ctrl_undef,
        
        "undef":      UOP_ctrl_undef,
    
        "and_r":      UOP_int_and,
        "or_r":       UOP_int_or,
        "xor_r":      UOP_int_xor,

        "add_i":      UOP_int_addc,
        "add_h":      UOP_int_addh,

        "add_r":      UOP_int_add,
        "sub_r":      UOP_int_sub,

            "cgt_u":   UOP_int_cgtu,
            "cgt_s":   UOP_int_cgts,

            "shl_r":  UOP_int_shl,
        "shl_i":      UOP_int_shlc,
        "sha_i":      UOP_int_shac,
        "rot_i":      UOP_int_rotc,
        
        "mult":       UOP_int_mul,
        "mulh_s":     UOP_int_mulhs,
        "mulh_u":     UOP_int_mulhu,

        "div_s":      UOP_int_divs, 
        "div_u":      UOP_int_divu,
        "rem_s":      UOP_int_rems,
        "rem_u":      UOP_int_remu,
        
       // "mov_f":      UOP_fp_move,
        "xor_f":      UOP_fp_xor,
        "and_f":      UOP_fp_and,
        "or_f":       UOP_fp_or,
        "addi_f":     UOP_fp_addi,
        "muli_f":     UOP_fp_muli,
        "divi_f":     UOP_fp_divi,
        "inv_f":      UOP_fp_inv,
        "ov_f":       UOP_fp_ov,
            "addf32":       UOP_fp_add32,
            "subf32":       UOP_fp_sub32,
            "mulf32":       UOP_fp_mul32,
            "divf32":       UOP_fp_div32,
            "cmpeqf32":     UOP_fp_cmpeq32,
            "cmpgef32":     UOP_fp_cmpge32,
            "cmpgtf32":     UOP_fp_cmpgt32,
        
            "move_f32":    UOP_fp_move32,
            "neg_f32":     UOP_fp_neg32,
            "abs_f32":     UOP_fp_abs32,
            "cpys_f32":    UOP_fp_cpys32,


            "addf64":       UOP_fp_add64,
            "subf64":       UOP_fp_sub64,
            "mulf64":       UOP_fp_mul64,
            "divf64":       UOP_fp_div64,
            "cmpeqf64":     UOP_fp_cmpeq64,
            "cmpgef64":     UOP_fp_cmpge64,
            "cmpgtf64":     UOP_fp_cmpgt64,
        
            "move_f64":    UOP_fp_move64,
            "neg_f64":     UOP_fp_neg64,
            "abs_f64":     UOP_fp_abs64,
            "cpys_f64":    UOP_fp_cpys64,

            "u32tof32":     UOP_fp_itof_u32_f32,


        "ldi_i":      UOP_mem_ldi,
        "sti_i":      UOP_mem_sti,
        
        "ldf_i":      UOP_mem_ldf,
        "stf_i":      UOP_mem_stf,

        "ldi_d":      UOP_mem_ldid,
        "sti_d":      UOP_mem_stid,
        
        "ldf_d":      UOP_mem_ldfd,
        "stf_d":      UOP_mem_stfd,

            "ld_b":    UOP_mem_ldib,
            "st_b":    UOP_mem_stib,

            "ldaq":   UOP_mem_lda,
            "stc":    UOP_mem_stc,

            "mb_ld_b":  UOP_mem_mb_ld_b,
            "mb_ld_f":  UOP_mem_mb_ld_f,
            "mb_ld_bf": UOP_mem_mb_ld_bf,
            "mb_st_b":  UOP_mem_mb_st_b,
            "mb_st_f":  UOP_mem_mb_st_f,
            "mb_st_bf": UOP_mem_mb_st_bf,


        "m2f":      UOP_i2f,
        "m2i":      UOP_f2i,

            "tr": UOP_mem_translate,
            "prefd": UOP_mem_prefData,
            "prefi": UOP_mem_prefIns,


            "invd": UOP_mem_invData,
            "invd_a": UOP_mem_invDataAll,
            "invi": UOP_mem_invIns,
            "invi_a": UOP_mem_invInsAll,
            "invt_i": UOP_mem_invTlbAsid,
            "invt_v": UOP_memInvTlbVadr,
            "invt_iv": UOP_memInvTlbAsidVadr,
            "invt_a": UOP_mem_invTlbAll,


        "lds":        UOP_mem_lds,
        "sts":        UOP_mem_sts,
        
        "jz_i":       UOP_bc_z,
        "jz_r":       UOP_br_z,
        "jnz_i":      UOP_bc_nz,
        "jnz_r":      UOP_br_nz,
        "ja":         UOP_bc_a,
        "jl":         UOP_bc_l,
        
        "sys_rete":   UOP_ctrl_rete,
        "sys_reti":   UOP_ctrl_reti,
        "sys_halt":   UOP_ctrl_halt,
        "sys_sync":   UOP_ctrl_sync,
        "sys_replay": UOP_ctrl_refetch,
        "sys_error":  UOP_ctrl_error,
        "sys_call":   UOP_ctrl_call,
        "sys_send":   UOP_ctrl_send,
            "sys_dbcall":   UOP_ctrl_dbcall,
            "sys_undef": UOP_ctrl_undef
        
    }; 



// Classification

    // Not including memory
    function automatic logic isFloatCalcUop(input UopName name);
        return name inside {
             UOP_fp_move,
             UOP_fp_xor,
             UOP_fp_and,
             UOP_fp_or,
             UOP_fp_addi,
                UOP_fp_muli,
                UOP_fp_divi,
                UOP_fp_inv,
                UOP_fp_ov,
                
                UOP_fp_add32,
                UOP_fp_sub32,
                UOP_fp_mul32,
                UOP_fp_div32,
                
                UOP_fp_cmpeq32,
                UOP_fp_cmpge32,
                UOP_fp_cmpgt32,

                UOP_fp_move32,
                UOP_fp_neg32,
                UOP_fp_abs32,
                UOP_fp_cpys32,


                UOP_fp_add64,
                UOP_fp_sub64,
                UOP_fp_mul64,
                UOP_fp_div64,
                
                UOP_fp_cmpeq64,
                UOP_fp_cmpge64,
                UOP_fp_cmpgt64,

                UOP_fp_move64,
                UOP_fp_neg64,
                UOP_fp_abs64,
                UOP_fp_cpys64,

                    UOP_fp_itof_u32_f32
              };
    endfunction    

    function automatic logic isControlUop(input UopName name);
        return name inside {
            UOP_ctrl_undef,
                UOP_ctrl_fetchError,
            
                UOP_ctrl_fp_disabled,

            UOP_ctrl_rete,
            UOP_ctrl_reti,
            UOP_ctrl_halt,
            UOP_ctrl_sync,
            UOP_ctrl_refetch,
            UOP_ctrl_error,
            UOP_ctrl_call,
            UOP_ctrl_send,
                UOP_ctrl_dbcall
        };
    endfunction

    function automatic logic isStoreDataUop(input UopName name);
        return name inside {
            UOP_data_int,
            UOP_data_fp
        };
    endfunction


    function automatic logic isBranchUop(input UopName name);
        return name inside {UOP_bc_z, UOP_br_z, UOP_bc_nz, UOP_br_nz, UOP_bc_a, UOP_bc_l};
    endfunction

    function automatic logic isBranchRegUop(input UopName name);
        return name inside {UOP_br_z, UOP_br_nz};
    endfunction

    function automatic logic isIntMultiplierUop(input UopName name);
        return name inside {UOP_int_mul, UOP_int_mulhs, UOP_int_mulhu};
    endfunction

  
    function automatic logic isIntDividerUop(input UopName name);
        return name inside {UOP_int_divs, UOP_int_divu, UOP_int_rems, UOP_int_remu};
    endfunction

    function automatic logic isFloatDividerUop(input UopName name);
        return name inside { UOP_fp_divi, UOP_fp_div32 };
    endfunction

    function automatic logic isMemBarrierUop(input UopName name);
        return name inside {UOP_mem_mb_ld_b, UOP_mem_mb_ld_f, UOP_mem_mb_ld_bf, UOP_mem_mb_st_b, UOP_mem_mb_st_f, UOP_mem_mb_st_bf,    UOP_mem_lda};
    endfunction


    function automatic logic isCacheInvUop(input UopName name);
        return name inside {UOP_mem_invData, UOP_mem_invDataAll, UOP_mem_invIns, UOP_mem_invInsAll,
                            UOP_mem_invTlbAsid, UOP_memInvTlbVadr, UOP_memInvTlbAsidVadr, UOP_mem_invTlbAll};
    endfunction

    function automatic logic isNoAccessUop(input UopName name);
        return name inside {UOP_mem_translate, UOP_mem_prefData, UOP_mem_prefIns};
    endfunction

    function automatic logic isMemUop(input UopName name);
        return isLoadMemUop(name) || isStoreMemUop(name) || isMemBarrierUop(name) ||
            (name inside {UOP_mem_translate, UOP_mem_prefData, UOP_mem_prefIns}) ||
            isCacheInvUop(name);
    endfunction

    function automatic logic isStoreUop(input UopName name);
        return isStoreMemUop(name) || isStoreSysUop(name);
    endfunction

    function automatic logic isLoadUop(input UopName name);
        return isLoadMemUop(name) || isLoadSysUop(name);
    endfunction

    function automatic logic isLoadSysUop(input UopName name);
        return name inside {UOP_mem_lds};
    endfunction

    function automatic logic isLoadMemUop(input UopName name);
        return name inside {UOP_mem_ldi,  UOP_mem_ldid,  UOP_mem_ldf, UOP_mem_ldfd,   UOP_mem_ldib,   UOP_mem_lda};
    endfunction

    function automatic logic isStoreMemUop(input UopName name);
        return name inside {UOP_mem_sti, UOP_mem_stid,   UOP_mem_stf, UOP_mem_stfd,   UOP_mem_stib,  UOP_mem_stc};
    endfunction

    function automatic logic isStoreSysUop(input UopName name);
        return name inside {UOP_mem_sts};
    endfunction

    function automatic logic isLoadAqUop(input UopName name);
        return name inside {UOP_mem_lda};
    endfunction

    function automatic logic isStoreRelUop(input UopName name);
        return name inside {UOP_mem_stc};
    endfunction


    function automatic logic isLoadFwBarrierUop(input UopName uname);
        return uname inside {UOP_mem_mb_ld_f, UOP_mem_mb_ld_bf};
    endfunction

    function automatic logic isStoreFwBarrierUop(input UopName uname);
        return uname inside {UOP_mem_mb_st_f, UOP_mem_mb_st_bf};
    endfunction

    function automatic logic isMemFwBarrierUop(input UopName uname);
        // CAREFUL: includes lda
        return uname inside {UOP_mem_mb_ld_f, UOP_mem_mb_ld_bf, UOP_mem_mb_st_f, UOP_mem_mb_st_bf , UOP_mem_lda};
    endfunction



    function automatic logic isStaticEventUop(input UopName name);
        return name inside {UOP_ctrl_fetchError, 
                UOP_ctrl_error,
                UOP_ctrl_undef,
                UOP_ctrl_call,
                UOP_ctrl_dbcall,
                UOP_ctrl_rete,
                UOP_ctrl_reti,

                UOP_ctrl_refetch,
                UOP_ctrl_sync,
                UOP_ctrl_send
            };
    endfunction

    function automatic logic isSilentEventUop(input UopName name);
        return name inside { 
                UOP_ctrl_rete,
                UOP_ctrl_reti,

                UOP_ctrl_refetch,
                UOP_ctrl_sync,
                UOP_ctrl_send
            };
    endfunction


    function automatic logic uopHasIntDest(input UopName name);
        return name inside {
         UOP_int_and,
         UOP_int_or,
         UOP_int_xor,
        
         UOP_int_addc,
         UOP_int_addh,
        
         UOP_int_add,
         UOP_int_sub,
        
            UOP_int_cgtu,
            UOP_int_cgts,
        
            UOP_int_shl,

         UOP_int_shlc,
         UOP_int_shac,
         UOP_int_rotc,
        
         UOP_int_mul,
         UOP_int_mulhs,
         UOP_int_mulhu,
         UOP_int_divs, 
         UOP_int_divu,
         UOP_int_rems,
         UOP_int_remu,
        
         UOP_mem_ldi,
         UOP_mem_ldid,
            UOP_mem_ldib,
            
         UOP_mem_lda,
         UOP_mem_stc,

            UOP_f2i,

            UOP_mem_translate,

         UOP_mem_lds,
        
        
         UOP_int_link
        };
    endfunction


    function automatic logic uopHasFloatDest(input UopName name);
        return name inside {
             UOP_fp_move,
             UOP_fp_xor,
             UOP_fp_and,
             UOP_fp_or,
             UOP_fp_addi,
                UOP_fp_muli,
                UOP_fp_divi,
                UOP_fp_inv,
                UOP_fp_ov,
                
                UOP_fp_add32,
                UOP_fp_sub32,
                UOP_fp_mul32,
                UOP_fp_div32,
                
                UOP_fp_cmpeq32,
                UOP_fp_cmpge32,
                UOP_fp_cmpgt32,

                UOP_fp_move32,
                UOP_fp_neg32,
                UOP_fp_abs32,
                UOP_fp_cpys32,



                UOP_fp_add64,
                UOP_fp_sub64,
                UOP_fp_mul64,
                UOP_fp_div64,
                
                UOP_fp_cmpeq64,
                UOP_fp_cmpge64,
                UOP_fp_cmpgt64,

                UOP_fp_move64,
                UOP_fp_neg64,
                UOP_fp_abs64,
                UOP_fp_cpys64,

                    UOP_fp_itof_u32_f32,

             UOP_mem_ldf,
             UOP_mem_ldfd,

                UOP_i2f
        };
    endfunction

    localparam int N_UOP_MAX = 2; // Biggest number for uops for any instruction


    function automatic ProgramEvent eventFromUop(input UopName uname);
        case (uname)
            UOP_ctrl_fetchError: $fatal(2, "Should be handled outside this function");
                UOP_ctrl_fp_disabled: return PE_SYS_DISABLED_INSTRUCTION;

            UOP_ctrl_error: return PE_SYS_ERROR;
            UOP_ctrl_undef: return PE_SYS_UNDEFINED_INSTRUCTION;
            UOP_ctrl_call:  return PE_SYS_CALL;
            UOP_ctrl_dbcall:  return PE_SYS_DBCALL;

            // ret
            UOP_ctrl_rete:  return PE_HW_RETE;
            UOP_ctrl_reti:  return PE_HW_RETI;

            // Static refetch: does it make sense?
            UOP_ctrl_refetch: return PE_HW_REFETCH;

            // sync
            UOP_ctrl_sync:  return PE_HW_SYNC;
            UOP_ctrl_send:  return PE_HW_SEND;

            default: return PE_NONE;
        endcase
    endfunction 


endpackage
