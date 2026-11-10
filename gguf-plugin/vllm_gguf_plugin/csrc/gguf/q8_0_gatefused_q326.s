	.amdgcn_target "amdgcn-amd-amdhsa--gfx90a"
	.amdhsa_code_object_version 6
	.text
	.protected	q294                    ; -- Begin function q294
	.globl	q294
	.p2align	8
	.type	q294,@function
q294:                                   ; @q294
; %bb.0:
	s_load_dwordx2 s[0:1], s[4:5], 0x0
	v_and_b32_e32 v3, 63, v0
	v_lshrrev_b32_e32 v5, 6, v0
	v_mul_u32_u24_e32 v4, 0xa0, v5
	v_cmp_gt_u32_e32 vcc, 40, v3
	s_and_saveexec_b64 s[2:3], vcc
	s_cbranch_execz .LBB0_2
; %bb.1:
	s_load_dwordx2 s[8:9], s[4:5], 0x8
	v_mul_u32_u24_e32 v1, 40, v5
	v_add_lshl_u32 v1, v1, v3, 4
	v_lshlrev_b32_e32 v2, 4, v3
	s_waitcnt lgkmcnt(0)
	global_load_dwordx4 v[6:9], v1, s[8:9]
	v_lshlrev_b32_e32 v1, 2, v4
	v_add3_u32 v1, 0, v1, v2
	s_waitcnt vmcnt(0)
	ds_write_b128 v1, v[6:9]
.LBB0_2:
	s_or_b64 exec, exec, s[2:3]
	s_lshl_b32 s3, s6, 2
	s_and_b32 s2, s6, 3
	s_and_b32 s3, s3, -16
	v_and_b32_e32 v1, 3, v0
	s_or_b32 s2, s3, s2
	v_lshrrev_b32_e32 v8, 3, v3
	v_lshl_or_b32 v2, v1, 2, s2
	s_movk_i32 s2, 0x2a8
	s_waitcnt lgkmcnt(0)
	v_pk_mov_b32 v[6:7], s[0:1], s[0:1] op_sel:[0,1]
	v_mul_u32_u24_e32 v12, 10, v5
	v_mad_u32_u24 v5, v5, 10, v8
	v_lshrrev_b32_e32 v9, 5, v3
	v_mad_i64_i32 v[6:7], s[0:1], v2, s2, v[6:7]
	v_mul_u32_u24_e32 v5, 34, v5
	v_add_co_u32_e32 v10, vcc, v6, v5
	v_or_b32_e32 v8, v12, v9
	v_mov_b32_e32 v9, 0x110
	v_addc_co_u32_e32 v11, vcc, 0, v7, vcc
	v_mad_u32_u24 v8, v8, 34, v9
	v_add_co_u32_e32 v12, vcc, v6, v8
	v_addc_co_u32_e32 v13, vcc, 0, v7, vcc
	v_and_b32_e32 v6, 28, v0
	v_lshlrev_b32_e32 v5, 2, v3
	v_add_co_u32_e32 v6, vcc, v12, v6
	v_and_b32_e32 v5, 16, v5
	v_addc_co_u32_e32 v7, vcc, 0, v13, vcc
	s_barrier
	global_load_dword v16, v[6:7], off offset:2
	v_add_co_u32_e32 v14, vcc, v10, v5
	v_addc_co_u32_e32 v15, vcc, 0, v11, vcc
	global_load_dwordx4 v[6:9], v[14:15], off offset:2
	global_load_ushort v17, v[12:13], off
	global_load_ushort v18, v[10:11], off
	v_lshrrev_b32_e32 v3, 2, v3
	v_lshl_add_u32 v4, v4, 2, 0
	v_lshl_add_u32 v10, v3, 5, v4
	v_lshl_add_u32 v3, v3, 3, v4
	ds_read_b64 v[4:5], v3 offset:512
	ds_read_b128 v[32:35], v10
	ds_read_b128 v[36:39], v10 offset:16
	v_cmp_eq_u32_e32 vcc, 1, v1
	v_cmp_eq_u32_e64 s[0:1], 2, v1
	v_cmp_eq_u32_e64 s[2:3], 3, v1
	v_ashrrev_i32_e32 v3, 31, v2
	s_waitcnt vmcnt(3)
	v_cvt_f32_i32_sdwa v10, sext(v16) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_2
	v_cvt_f32_i32_sdwa v11, sext(v16) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_1
	v_cvt_f32_i32_sdwa v12, sext(v16) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_3
	v_cvt_f32_i32_sdwa v13, sext(v16) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_0
	s_waitcnt vmcnt(2)
	v_cvt_f32_i32_sdwa v15, sext(v6) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_1
	v_cvt_f32_i32_sdwa v16, sext(v6) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_3
	v_cvt_f32_i32_sdwa v14, sext(v6) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_2
	v_cvt_f32_i32_sdwa v19, sext(v6) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_0
	v_cvt_f32_i32_sdwa v20, sext(v7) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_2
	v_cvt_f32_i32_sdwa v6, sext(v7) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_1
	v_cvt_f32_i32_sdwa v21, sext(v7) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_3
	v_cvt_f32_i32_sdwa v22, sext(v7) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_0
	v_cvt_f32_i32_sdwa v23, sext(v8) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_2
	v_cvt_f32_i32_sdwa v7, sext(v8) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_1
	v_cvt_f32_i32_sdwa v24, sext(v8) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_3
	v_cvt_f32_i32_sdwa v25, sext(v8) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_0
	v_cvt_f32_i32_sdwa v8, sext(v9) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_1
	v_cvt_f32_i32_sdwa v26, sext(v9) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_2
	v_cvt_f32_i32_sdwa v27, sext(v9) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_3
	v_cvt_f32_i32_sdwa v28, sext(v9) dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:BYTE_0
	v_and_b32_e32 v9, 0xffff0000, v11
	v_and_b32_e32 v11, 0xffff0000, v12
	v_and_b32_e32 v12, 0xffff0000, v15
	v_and_b32_e32 v15, 0xffff0000, v16
	v_and_b32_e32 v16, 0xffff0000, v6
	v_and_b32_e32 v30, 0xffff0000, v8
	v_or_b32_sdwa v6, v9, v13 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:DWORD src1_sel:WORD_1
	v_or_b32_sdwa v9, v14, v15 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or_b32_sdwa v8, v12, v19 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:DWORD src1_sel:WORD_1
	v_and_b32_e32 v21, 0xffff0000, v21
	v_and_b32_e32 v29, 0xffff0000, v7
	v_or_b32_sdwa v7, v10, v11 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or_b32_sdwa v11, v20, v21 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or_b32_sdwa v10, v16, v22 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:DWORD src1_sel:WORD_1
	v_and_b32_e32 v24, 0xffff0000, v24
	v_or_b32_sdwa v13, v23, v24 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or_b32_sdwa v12, v29, v25 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:DWORD src1_sel:WORD_1
	v_and_b32_e32 v27, 0xffff0000, v27
	s_waitcnt lgkmcnt(1)
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[8:9], v[32:33], 0
	v_or_b32_sdwa v9, v26, v27 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or_b32_sdwa v8, v30, v28 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:DWORD src1_sel:WORD_1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[10:11], v[34:35], a[0:3]
	s_waitcnt lgkmcnt(0)
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[12:13], v[36:37], a[0:3]
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[8:9], v[38:39], a[0:3]
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[6:7], v[4:5], 0
	s_waitcnt vmcnt(0)
	v_cvt_f32_f16_e32 v4, v18
	v_cvt_f32_f16_e32 v5, v17
	s_nop 0
	v_accvgpr_read_b32 v6, a1
	v_accvgpr_read_b32 v7, a0
	v_accvgpr_read_b32 v8, a2
	v_cndmask_b32_e32 v6, v7, v6, vcc
	v_accvgpr_read_b32 v9, a3
	v_cndmask_b32_e64 v6, v6, v8, s[0:1]
	v_cndmask_b32_e64 v6, v6, v9, s[2:3]
	v_mul_f32_e32 v4, v6, v4
	v_accvgpr_read_b32 v6, a5
	v_accvgpr_read_b32 v7, a4
	v_cndmask_b32_e32 v6, v7, v6, vcc
	v_accvgpr_read_b32 v7, a6
	v_cndmask_b32_e64 v6, v6, v7, s[0:1]
	v_accvgpr_read_b32 v7, a7
	v_cndmask_b32_e64 v6, v6, v7, s[2:3]
	v_mul_f32_e32 v5, v6, v5
	v_add_f32_e32 v4, v4, v5
	v_add_f32_e32 v4, 0, v4
	v_and_b32_e32 v5, 12, v0
	v_cmp_eq_u32_e32 vcc, 12, v5
	;;#ASMSTART
	s_nop 2
	v_mov_b32_dpp v5, v4, row_shr:4 row_mask:15 bank_mask:15 bound_ctrl:1
	;;#ASMEND
	v_add_f32_e32 v4, v4, v5
	;;#ASMSTART
	s_nop 2
	v_mov_b32_dpp v5, v4, row_shr:8 row_mask:15 bank_mask:15 bound_ctrl:1
	;;#ASMEND
	s_and_saveexec_b64 s[0:1], vcc
	s_cbranch_execz .LBB0_4
; %bb.3:
	v_and_b32_e32 v6, 64, v0
	v_add_u32_e32 v6, 0, v6
	v_and_b32_e32 v7, 48, v0
	v_lshlrev_b32_e32 v8, 2, v1
	v_add3_u32 v6, v6, v7, v8
	v_add_f32_e32 v4, v4, v5
	ds_write_b32 v6, v4 offset:1280
.LBB0_4:
	s_or_b64 exec, exec, s[0:1]
	s_movk_i32 s2, 0xa00
	v_and_b32_e32 v4, 0x4c, v0
	v_cmp_gt_u32_e64 s[0:1], 16, v0
	v_cmp_gt_i32_e64 s[2:3], s2, v2
	v_cmp_eq_u32_e32 vcc, 12, v4
	s_and_b64 s[0:1], s[0:1], s[2:3]
	s_and_b64 s[2:3], vcc, s[0:1]
	s_waitcnt lgkmcnt(0)
	s_barrier
	s_and_saveexec_b64 s[0:1], s[2:3]
	s_cbranch_execz .LBB0_6
; %bb.5:
	s_load_dwordx2 s[2:3], s[4:5], 0x20
	s_load_dwordx2 s[6:7], s[4:5], 0x10
	v_lshl_add_u32 v0, v1, 2, 0
	v_mov_b32_e32 v10, 0xbfb8aa3b
	v_add_u32_e32 v8, 0x400, v0
	s_waitcnt lgkmcnt(0)
	s_load_dword s2, s[2:3], 0x800
	ds_read2_b32 v[0:1], v8 offset0:64 offset1:68
	ds_read2_b32 v[4:5], v8 offset0:72 offset1:76
	ds_read2_b32 v[6:7], v8 offset0:80 offset1:84
	ds_read2_b32 v[8:9], v8 offset0:88 offset1:92
	s_waitcnt lgkmcnt(0)
	v_add_f32_e32 v0, 0, v0
	v_add_f32_e32 v0, v0, v1
	v_mul_f32_e32 v10, s2, v10
	v_exp_f32_e32 v10, v10
	v_add_f32_e32 v0, v0, v4
	v_add_f32_e32 v0, v0, v5
	v_add_f32_e32 v0, v0, v6
	v_add_f32_e32 v1, 1.0, v10
	v_rcp_f32_e32 v1, v1
	v_add_f32_e32 v0, v0, v7
	v_add_f32_e32 v0, v0, v8
	v_add_f32_e32 v0, v0, v9
	v_mul_f32_e32 v0, v1, v0
	v_bfe_u32 v1, v0, 16, 1
	s_movk_i32 s2, 0x7fff
	v_add3_u32 v4, v0, v1, s2
	v_lshlrev_b64 v[0:1], 1, v[2:3]
	v_mov_b32_e32 v2, s7
	v_add_co_u32_e32 v0, vcc, s6, v0
	v_addc_co_u32_e32 v1, vcc, v2, v1, vcc
	global_store_short_d16_hi v[0:1], v4, off
.LBB0_6:
	s_or_b64 exec, exec, s[0:1]
	s_barrier
	s_endpgm
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel q294
		.amdhsa_group_segment_fixed_size 0
		.amdhsa_private_segment_fixed_size 0
		.amdhsa_kernarg_size 40
		.amdhsa_user_sgpr_count 6
		.amdhsa_user_sgpr_private_segment_buffer 1
		.amdhsa_user_sgpr_dispatch_ptr 0
		.amdhsa_user_sgpr_queue_ptr 0
		.amdhsa_user_sgpr_kernarg_segment_ptr 1
		.amdhsa_user_sgpr_dispatch_id 0
		.amdhsa_user_sgpr_flat_scratch_init 0
		.amdhsa_user_sgpr_kernarg_preload_length 0
		.amdhsa_user_sgpr_kernarg_preload_offset 0
		.amdhsa_user_sgpr_private_segment_size 0
		.amdhsa_uses_dynamic_stack 0
		.amdhsa_system_sgpr_private_segment_wavefront_offset 0
		.amdhsa_system_sgpr_workgroup_id_x 1
		.amdhsa_system_sgpr_workgroup_id_y 0
		.amdhsa_system_sgpr_workgroup_id_z 0
		.amdhsa_system_sgpr_workgroup_info 0
		.amdhsa_system_vgpr_workitem_id 0
		.amdhsa_next_free_vgpr 48
		.amdhsa_next_free_sgpr 10
		.amdhsa_accum_offset 40
		.amdhsa_reserve_vcc 1
		.amdhsa_reserve_flat_scratch 0
		.amdhsa_float_round_mode_32 0
		.amdhsa_float_round_mode_16_64 0
		.amdhsa_float_denorm_mode_32 3
		.amdhsa_float_denorm_mode_16_64 3
		.amdhsa_dx10_clamp 1
		.amdhsa_ieee_mode 1
		.amdhsa_fp16_overflow 0
		.amdhsa_tg_split 0
		.amdhsa_exception_fp_ieee_invalid_op 0
		.amdhsa_exception_fp_denorm_src 0
		.amdhsa_exception_fp_ieee_div_zero 0
		.amdhsa_exception_fp_ieee_overflow 0
		.amdhsa_exception_fp_ieee_underflow 0
		.amdhsa_exception_fp_ieee_inexact 0
		.amdhsa_exception_int_div_zero 0
	.end_amdhsa_kernel
	.text
.Lfunc_end0:
	.size	q294, .Lfunc_end0-q294
                                        ; -- End function
	.set q294.num_vgpr, 40
	.set q294.num_agpr, 8
	.set q294.numbered_sgpr, 10
	.set q294.num_named_barrier, 0
	.set q294.private_seg_size, 0
	.set q294.uses_vcc, 1
	.set q294.uses_flat_scratch, 0
	.set q294.has_dyn_sized_stack, 0
	.set q294.has_recursion, 0
	.set q294.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 1212
; TotalNumSgprs: 14
; NumVgprs: 40
; NumAgprs: 8
; TotalNumVgprs: 48
; ScratchSize: 0
; MemoryBound: 0
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 0 bytes/workgroup (compile time only)
; SGPRBlocks: 1
; VGPRBlocks: 5
; NumSGPRsForWavesPerEU: 14
; NumVGPRsForWavesPerEU: 48
; AccumOffset: 40
; Occupancy: 8
; WaveLimiterHint : 0
; COMPUTE_PGM_RSRC2:SCRATCH_EN: 0
; COMPUTE_PGM_RSRC2:USER_SGPR: 6
; COMPUTE_PGM_RSRC2:TRAP_HANDLER: 0
; COMPUTE_PGM_RSRC2:TGID_X_EN: 1
; COMPUTE_PGM_RSRC2:TGID_Y_EN: 0
; COMPUTE_PGM_RSRC2:TGID_Z_EN: 0
; COMPUTE_PGM_RSRC2:TIDIG_COMP_CNT: 0
; COMPUTE_PGM_RSRC3_GFX90A:ACCUM_OFFSET: 9
; COMPUTE_PGM_RSRC3_GFX90A:TG_SPLIT: 0
	.text
	.p2alignl 6, 3212836864
	.fill 256, 4, 3212836864
	.section	.AMDGPU.gpr_maximums,"",@progbits
	.set amdgpu.max_num_vgpr, 0
	.set amdgpu.max_num_agpr, 0
	.set amdgpu.max_num_sgpr, 0
	.text
	.type	__hip_cuid_9c7371ef287a60f6,@object ; @__hip_cuid_9c7371ef287a60f6
	.section	.bss,"aw",@nobits
	.globl	__hip_cuid_9c7371ef287a60f6
__hip_cuid_9c7371ef287a60f6:
	.byte	0                               ; 0x0
	.size	__hip_cuid_9c7371ef287a60f6, 1

	.ident	"AMD clang version 22.0.0git (https://github.com/RadeonOpenCompute/llvm-project roc-7.2.1 26084 f58b06dce1f9c15707c5f808fd002e18c2accf7e)"
	.section	".note.GNU-stack","",@progbits
	.addrsig
	.addrsig_sym __hip_cuid_9c7371ef287a60f6
	.amdgpu_metadata
---
amdhsa.kernels:
  - .agpr_count:     8
    .args:
      - .actual_access:  read_only
        .address_space:  global
        .offset:         0
        .size:           8
        .value_kind:     global_buffer
      - .actual_access:  read_only
        .address_space:  global
        .offset:         8
        .size:           8
        .value_kind:     global_buffer
      - .actual_access:  write_only
        .address_space:  global
        .offset:         16
        .size:           8
        .value_kind:     global_buffer
      - .offset:         24
        .size:           4
        .value_kind:     by_value
      - .actual_access:  read_only
        .address_space:  global
        .offset:         32
        .size:           8
        .value_kind:     global_buffer
    .group_segment_fixed_size: 0
    .kernarg_segment_align: 8
    .kernarg_segment_size: 40
    .language:       OpenCL C
    .language_version:
      - 2
      - 0
    .max_flat_workgroup_size: 128
    .name:           q294
    .private_segment_fixed_size: 0
    .sgpr_count:     14
    .sgpr_spill_count: 0
    .symbol:         q294.kd
    .uniform_work_group_size: 1
    .uses_dynamic_stack: false
    .vgpr_count:     48
    .vgpr_spill_count: 0
    .wavefront_size: 64
amdhsa.target:   amdgcn-amd-amdhsa--gfx90a
amdhsa.version:
  - 1
  - 2
...

	.end_amdgpu_metadata

