	.amdgcn_target "amdgcn-amd-amdhsa--gfx90a"
	.amdhsa_code_object_version 6
	.text
	.protected	q505_ED                 ; -- Begin function q505_ED
	.globl	q505_ED
	.p2align	8
	.type	q505_ED,@function
q505_ED:                                ; @q505_ED
; %bb.0:
	s_load_dwordx2 s[0:1], s[4:5], 0x20
	s_load_dwordx4 s[8:11], s[4:5], 0x30
	s_mov_b32 s2, s7
	s_ashr_i32 s3, s7, 31
	s_lshl_b64 s[12:13], s[2:3], 2
	s_waitcnt lgkmcnt(0)
	s_add_u32 s0, s0, s12
	s_addc_u32 s1, s1, s13
	s_load_dword s3, s[0:1], 0x0
	s_waitcnt lgkmcnt(0)
	s_cmp_lt_i32 s3, 0
	s_cselect_b64 s[0:1], -1, 0
	s_cmp_ge_i32 s3, s9
	s_cselect_b64 s[12:13], -1, 0
	s_or_b64 s[0:1], s[0:1], s[12:13]
	s_and_b64 vcc, exec, s[0:1]
	s_cbranch_vccnz .LBB0_11
; %bb.1:
	s_load_dwordx2 s[0:1], s[4:5], 0x0
	s_movk_i32 s7, 0x50
	v_cmp_gt_u32_e32 vcc, s7, v0
	s_and_saveexec_b64 s[12:13], vcc
	s_cbranch_execz .LBB0_3
; %bb.2:
	s_load_dwordx2 s[14:15], s[4:5], 0x10
	s_mul_i32 s9, s2, 0x500
	s_mul_hi_i32 s7, s2, 0x500
	v_lshlrev_b32_e32 v1, 4, v0
	s_waitcnt lgkmcnt(0)
	s_add_u32 s14, s14, s9
	s_addc_u32 s15, s15, s7
	global_load_dwordx4 v[2:5], v1, s[14:15]
	s_waitcnt vmcnt(0)
	ds_write_b128 v1, v[2:5]
.LBB0_3:
	s_or_b64 exec, exec, s[12:13]
	s_movk_i32 s7, 0x80
	v_cmp_gt_u32_e32 vcc, s7, v0
	s_ashr_i32 s9, s8, 31
	s_and_saveexec_b64 s[12:13], vcc
	s_cbranch_execz .LBB0_5
; %bb.4:
	s_load_dwordx2 s[14:15], s[4:5], 0x8
	s_mul_i32 s7, s9, s3
	s_mul_hi_u32 s11, s8, s3
	s_add_i32 s7, s11, s7
	s_mul_i32 s11, s8, s3
	s_mul_i32 s7, s7, 40
	s_mul_hi_u32 s16, s11, 40
	s_add_i32 s16, s16, s7
	s_mul_i32 s11, s11, 40
	s_waitcnt lgkmcnt(0)
	s_add_u32 s11, s14, s11
	s_addc_u32 s16, s15, s16
	s_ashr_i32 s7, s6, 31
	s_lshl_b64 s[14:15], s[6:7], 7
	s_add_u32 s7, s11, s14
	v_and_b32_e32 v1, 31, v0
	s_addc_u32 s11, s16, s15
	v_lshlrev_b32_e32 v1, 2, v1
	s_lshr_b64 s[14:15], s[8:9], 1
	v_mov_b32_e32 v2, s11
	v_add_co_u32_e32 v12, vcc, s7, v1
	v_lshrrev_b32_e32 v14, 5, v0
	v_addc_co_u32_e32 v13, vcc, 0, v2, vcc
	v_mad_u64_u32 v[2:3], s[16:17], s14, v14, 0
	v_mov_b32_e32 v4, v3
	s_lshr_b32 s7, s9, 1
	v_mad_u64_u32 v[4:5], s[16:17], s7, v14, v[4:5]
	v_or_b32_e32 v15, 4, v14
	v_mov_b32_e32 v3, v4
	v_mad_u64_u32 v[4:5], s[16:17], s14, v15, 0
	v_mov_b32_e32 v6, v5
	v_mad_u64_u32 v[6:7], s[16:17], s7, v15, v[6:7]
	v_or_b32_e32 v16, 8, v14
	v_mov_b32_e32 v5, v6
	v_mad_u64_u32 v[6:7], s[16:17], s14, v16, 0
	v_lshlrev_b64 v[2:3], 2, v[2:3]
	v_mov_b32_e32 v8, v7
	v_add_co_u32_e32 v2, vcc, v12, v2
	v_mad_u64_u32 v[8:9], s[16:17], s7, v16, v[8:9]
	v_or_b32_e32 v17, 12, v14
	v_addc_co_u32_e32 v3, vcc, v13, v3, vcc
	v_lshlrev_b64 v[4:5], 2, v[4:5]
	v_mov_b32_e32 v7, v8
	v_mad_u64_u32 v[8:9], s[16:17], s14, v17, 0
	v_add_co_u32_e32 v4, vcc, v12, v4
	v_mov_b32_e32 v10, v9
	v_addc_co_u32_e32 v5, vcc, v13, v5, vcc
	v_lshlrev_b64 v[6:7], 2, v[6:7]
	v_mad_u64_u32 v[10:11], s[16:17], s7, v17, v[10:11]
	v_add_co_u32_e32 v6, vcc, v12, v6
	v_mov_b32_e32 v9, v10
	v_addc_co_u32_e32 v7, vcc, v13, v7, vcc
	v_lshlrev_b64 v[8:9], 2, v[8:9]
	v_add_co_u32_e32 v8, vcc, v12, v8
	v_addc_co_u32_e32 v9, vcc, v13, v9, vcc
	global_load_dword v10, v[2:3], off
	global_load_dword v11, v[4:5], off
	global_load_dword v18, v[6:7], off
	global_load_dword v19, v[8:9], off
	v_or_b32_e32 v6, 16, v14
	v_mad_u64_u32 v[2:3], s[14:15], s14, v6, 0
	v_mov_b32_e32 v4, v3
	v_mad_u64_u32 v[4:5], s[14:15], s7, v6, v[4:5]
	v_mov_b32_e32 v3, v4
	v_lshlrev_b64 v[2:3], 2, v[2:3]
	v_add_co_u32_e32 v2, vcc, v12, v2
	v_addc_co_u32_e32 v3, vcc, v13, v3, vcc
	global_load_dword v2, v[2:3], off
	v_lshl_or_b32 v3, v14, 7, v1
	v_lshl_or_b32 v4, v15, 7, v1
	v_lshl_or_b32 v5, v16, 7, v1
	v_lshl_or_b32 v7, v17, 7, v1
	v_lshl_or_b32 v1, v6, 7, v1
	s_waitcnt vmcnt(4)
	ds_write_b32 v3, v10 offset:1280
	s_waitcnt vmcnt(3)
	ds_write_b32 v4, v11 offset:1280
	s_waitcnt vmcnt(2)
	ds_write_b32 v5, v18 offset:1280
	s_waitcnt vmcnt(1)
	ds_write_b32 v7, v19 offset:1280
	s_waitcnt vmcnt(0)
	ds_write_b32 v1, v2 offset:1280
.LBB0_5:
	s_or_b64 exec, exec, s[12:13]
	v_lshrrev_b32_e32 v1, 2, v0
	v_and_b32_e32 v1, 48, v1
	v_lshl_or_b32 v8, s6, 6, v1
	v_ashrrev_i32_e32 v9, 31, v8
	v_mov_b32_e32 v2, s8
	v_mad_u64_u32 v[2:3], s[6:7], s3, v2, v[8:9]
	s_mul_i32 s3, s3, s9
	v_add_u32_e32 v6, s3, v3
	s_movk_i32 s3, 0x140
	s_waitcnt lgkmcnt(0)
	v_pk_mov_b32 v[4:5], s[0:1], s[0:1] op_sel:[0,1]
	v_and_b32_e32 v12, 63, v0
	v_mad_u64_u32 v[2:3], s[0:1], v2, s3, v[4:5]
	v_lshlrev_b32_e32 v7, 4, v12
	v_mov_b32_e32 v4, v3
	v_mad_u64_u32 v[4:5], s[0:1], v6, s3, v[4:5]
	v_add_co_u32_e32 v10, vcc, v2, v7
	v_addc_co_u32_e32 v11, vcc, 0, v4, vcc
	s_barrier
	global_load_dwordx4 v[4:7], v[10:11], off
	v_lshlrev_b32_e32 v13, 2, v12
	v_and_b32_e32 v9, 15, v0
	v_and_b32_e32 v0, 0xc0, v13
	v_lshlrev_b32_e32 v1, 1, v1
	ds_read_b128 v[98:101], v0
	ds_read_b128 v[102:105], v0 offset:16
	ds_read_b128 v[106:109], v0 offset:32
	ds_read_b128 v[110:113], v0 offset:48
	ds_read_b128 v[84:87], v0 offset:256
	ds_read_b128 v[80:83], v0 offset:272
	ds_read_b128 v[76:79], v0 offset:288
	ds_read_b128 v[72:75], v0 offset:304
	ds_read_b128 v[68:71], v0 offset:512
	ds_read_b128 v[64:67], v0 offset:528
	ds_read_b128 v[60:63], v0 offset:544
	ds_read_b128 v[56:59], v0 offset:560
	ds_read_b128 v[52:55], v0 offset:768
	ds_read_b128 v[48:51], v0 offset:784
	ds_read_b128 v[44:47], v0 offset:800
	ds_read_b128 v[40:43], v0 offset:816
	ds_read_b128 v[36:39], v0 offset:1024
	ds_read_b128 v[32:35], v0 offset:1040
	ds_read_b128 v[28:31], v0 offset:1056
	ds_read_b128 v[24:27], v0 offset:1072
	v_add3_u32 v0, v0, v0, v1
	v_lshl_or_b32 v22, v9, 1, v0
	global_load_dwordx4 v[0:3], v[10:11], off offset:1024
	s_or_b32 s3, s10, 0x20b00c44
	s_or_b32 s6, s10, 0x82a6d0fe
	s_or_b32 s7, s10, 0xe2b28a54
	s_or_b32 s9, s10, 0x18c85080
	s_or_b32 s11, s10, 0xc1c1c2c2
	s_or_b32 s12, s10, 0xc2c2c2c2
	s_or_b32 s13, s10, 0x42424242
	s_or_b32 s10, s10, 0x4241413f
	;;#ASMSTART
	v_mov_b32 v14, s3
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v15, s6
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v16, s7
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v18, s9
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v17, s11
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v19, s12
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v20, s13
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v21, s10
	;;#ASMEND
	s_mov_b32 s0, 0x5010400
	s_mov_b32 s1, 0x7030602
	s_movk_i32 s3, 0x1000
	s_waitcnt vmcnt(1)
	v_lshrrev_b32_e32 v88, 1, v4
	v_and_b32_e32 v23, 0x7070707, v4
	v_lshrrev_b32_e32 v90, 1, v5
	v_and_b32_e32 v88, 0x4040404, v88
	v_and_b32_e32 v89, 0x7070707, v5
	v_perm_b32 v91, v14, v15, v23
	v_perm_b32 v92, v16, v18, v23
	v_perm_b32 v93, v17, v19, v23
	v_perm_b32 v23, v20, v21, v23
	v_and_b32_e32 v90, 0x4040404, v90
	v_or_b32_e32 v88, 0x3020100, v88
	v_perm_b32 v94, v14, v15, v89
	v_perm_b32 v95, v16, v18, v89
	v_perm_b32 v96, v17, v19, v89
	v_perm_b32 v89, v20, v21, v89
	v_or_b32_e32 v90, 0x3020100, v90
	v_perm_b32 v91, v92, v91, v88
	v_perm_b32 v23, v23, v93, v88
	v_perm_b32 v93, v89, v96, v90
	v_perm_b32 v88, v23, v91, s0
	v_perm_b32 v89, v23, v91, s1
	v_perm_b32 v92, v95, v94, v90
	v_perm_b32 v90, v93, v92, s0
	s_waitcnt lgkmcnt(14)
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[98:99], v[88:89], 0
	v_lshrrev_b32_e32 v88, 1, v6
	v_perm_b32 v91, v93, v92, s1
	v_and_b32_e32 v23, 0x7070707, v6
	v_and_b32_e32 v88, 0x4040404, v88
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[100:101], v[90:91], a[0:3]
	v_or_b32_e32 v88, 0x3020100, v88
	v_perm_b32 v89, v14, v15, v23
	v_perm_b32 v90, v16, v18, v23
	v_perm_b32 v89, v90, v89, v88
	v_perm_b32 v90, v17, v19, v23
	v_perm_b32 v23, v20, v21, v23
	v_perm_b32 v23, v23, v90, v88
	v_perm_b32 v88, v23, v89, s0
	v_perm_b32 v89, v23, v89, s1
	v_and_b32_e32 v23, 0x7070707, v7
	v_perm_b32 v90, v16, v18, v23
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[102:103], v[88:89], 0
	v_lshrrev_b32_e32 v88, 1, v7
	v_and_b32_e32 v88, 0x4040404, v88
	v_or_b32_e32 v88, 0x3020100, v88
	v_perm_b32 v89, v14, v15, v23
	v_perm_b32 v89, v90, v89, v88
	v_perm_b32 v90, v17, v19, v23
	v_perm_b32 v23, v20, v21, v23
	v_perm_b32 v23, v23, v90, v88
	v_perm_b32 v88, v23, v89, s0
	v_perm_b32 v89, v23, v89, s1
	v_lshrrev_b32_e32 v23, 4, v4
	v_lshrrev_b32_e32 v4, 5, v4
	v_and_b32_e32 v23, 0x7070707, v23
	v_and_b32_e32 v4, 0x4040404, v4
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[104:105], v[88:89], a[2:5]
	v_or_b32_e32 v4, 0x3020100, v4
	v_perm_b32 v88, v14, v15, v23
	v_perm_b32 v89, v16, v18, v23
	v_perm_b32 v89, v89, v88, v4
	v_perm_b32 v88, v17, v19, v23
	v_perm_b32 v23, v20, v21, v23
	v_perm_b32 v4, v23, v88, v4
	v_perm_b32 v88, v4, v89, s0
	v_perm_b32 v89, v4, v89, s1
	v_lshrrev_b32_e32 v4, 4, v5
	v_lshrrev_b32_e32 v5, 5, v5
	v_and_b32_e32 v4, 0x7070707, v4
	v_and_b32_e32 v5, 0x4040404, v5
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[106:107], v[88:89], 0
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v23, v14, v15, v4
	v_perm_b32 v88, v16, v18, v4
	v_perm_b32 v23, v88, v23, v5
	v_perm_b32 v88, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v88, v5
	v_perm_b32 v4, v5, v23, s0
	v_perm_b32 v5, v5, v23, s1
	v_accvgpr_read_b32 v88, a0
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[108:109], v[4:5], a[4:7]
	v_lshrrev_b32_e32 v4, 4, v6
	v_lshrrev_b32_e32 v5, 5, v6
	v_and_b32_e32 v4, 0x7070707, v4
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v6, v14, v15, v4
	v_perm_b32 v23, v16, v18, v4
	v_perm_b32 v6, v23, v6, v5
	v_perm_b32 v23, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v23, v5
	v_perm_b32 v4, v5, v6, s0
	v_perm_b32 v5, v5, v6, s1
	v_accvgpr_read_b32 v23, a2
	v_accvgpr_read_b32 v6, a4
	v_mfma_f32_4x4x4bf16_1k a[6:9], v[110:111], v[4:5], 0
	v_lshrrev_b32_e32 v4, 4, v7
	v_lshrrev_b32_e32 v5, 5, v7
	v_and_b32_e32 v4, 0x7070707, v4
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v7, v14, v15, v4
	v_perm_b32 v89, v16, v18, v4
	v_perm_b32 v7, v89, v7, v5
	v_perm_b32 v89, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v89, v5
	v_perm_b32 v4, v5, v7, s0
	v_perm_b32 v5, v5, v7, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[112:113], v[4:5], a[6:9]
	v_add_f32_e32 v5, v88, v23
	s_nop 3
	v_accvgpr_read_b32 v4, a0
	v_add_f32_e32 v4, v6, v4
	v_add_f32_e32 v4, v5, v4
	ds_read_u16 v5, v22 offset:1280
	ds_read_u16 v6, v22 offset:1792
	ds_read_u16 v7, v22 offset:2304
	ds_read_u16 v88, v22 offset:2816
	ds_read_u16 v89, v22 offset:3328
	s_waitcnt lgkmcnt(4)
	v_fma_mix_f32 v22, v4, v5, 0 op_sel_hi:[0,1,0]
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v5, 1, v0
	v_and_b32_e32 v4, 0x7070707, v0
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v23, v14, v15, v4
	v_perm_b32 v90, v16, v18, v4
	v_perm_b32 v23, v90, v23, v5
	v_perm_b32 v90, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v90, v5
	v_perm_b32 v4, v5, v23, s0
	v_perm_b32 v5, v5, v23, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[84:85], v[4:5], 0
	v_lshrrev_b32_e32 v5, 1, v1
	v_and_b32_e32 v4, 0x7070707, v1
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v23, v14, v15, v4
	v_perm_b32 v84, v16, v18, v4
	v_perm_b32 v23, v84, v23, v5
	v_perm_b32 v84, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v84, v5
	v_perm_b32 v4, v5, v23, s0
	v_perm_b32 v5, v5, v23, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[86:87], v[4:5], a[0:3]
	v_lshrrev_b32_e32 v5, 1, v2
	v_and_b32_e32 v4, 0x7070707, v2
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v23, v14, v15, v4
	v_perm_b32 v84, v16, v18, v4
	v_perm_b32 v23, v84, v23, v5
	v_perm_b32 v84, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v84, v5
	global_load_dwordx4 v[84:87], v[10:11], off offset:2048
	v_perm_b32 v4, v5, v23, s0
	v_perm_b32 v5, v5, v23, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[80:81], v[4:5], 0
	v_lshrrev_b32_e32 v5, 1, v3
	v_and_b32_e32 v4, 0x7070707, v3
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v23, v14, v15, v4
	v_perm_b32 v80, v16, v18, v4
	v_perm_b32 v23, v80, v23, v5
	v_perm_b32 v80, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v80, v5
	v_perm_b32 v4, v5, v23, s0
	v_perm_b32 v5, v5, v23, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[82:83], v[4:5], a[2:5]
	v_lshrrev_b32_e32 v4, 4, v0
	v_lshrrev_b32_e32 v0, 5, v0
	v_and_b32_e32 v4, 0x7070707, v4
	v_and_b32_e32 v0, 0x4040404, v0
	v_or_b32_e32 v0, 0x3020100, v0
	v_perm_b32 v5, v14, v15, v4
	v_perm_b32 v23, v16, v18, v4
	v_perm_b32 v5, v23, v5, v0
	v_perm_b32 v23, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v0, v4, v23, v0
	v_perm_b32 v4, v0, v5, s0
	v_perm_b32 v5, v0, v5, s1
	v_lshrrev_b32_e32 v0, 4, v1
	v_lshrrev_b32_e32 v1, 5, v1
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[76:77], v[4:5], 0
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v4, v14, v15, v0
	v_perm_b32 v5, v16, v18, v0
	v_perm_b32 v4, v5, v4, v1
	v_perm_b32 v5, v17, v19, v0
	v_perm_b32 v0, v20, v21, v0
	v_perm_b32 v1, v0, v5, v1
	v_perm_b32 v0, v1, v4, s0
	v_perm_b32 v1, v1, v4, s1
	v_accvgpr_read_b32 v5, a0
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[78:79], v[0:1], a[4:7]
	v_lshrrev_b32_e32 v0, 4, v2
	v_lshrrev_b32_e32 v1, 5, v2
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v2, v14, v15, v0
	v_perm_b32 v4, v16, v18, v0
	v_perm_b32 v2, v4, v2, v1
	v_perm_b32 v4, v17, v19, v0
	v_perm_b32 v0, v20, v21, v0
	v_perm_b32 v1, v0, v4, v1
	v_perm_b32 v0, v1, v2, s0
	v_perm_b32 v1, v1, v2, s1
	v_accvgpr_read_b32 v4, a2
	v_accvgpr_read_b32 v2, a4
	v_mfma_f32_4x4x4bf16_1k a[6:9], v[72:73], v[0:1], 0
	v_lshrrev_b32_e32 v0, 4, v3
	v_lshrrev_b32_e32 v1, 5, v3
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v14, v15, v0
	v_perm_b32 v23, v16, v18, v0
	v_perm_b32 v3, v23, v3, v1
	v_perm_b32 v23, v17, v19, v0
	v_perm_b32 v0, v20, v21, v0
	v_perm_b32 v1, v0, v23, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[74:75], v[0:1], a[6:9]
	v_add_f32_e32 v1, v5, v4
	s_nop 3
	v_accvgpr_read_b32 v0, a0
	v_add_f32_e32 v0, v2, v0
	v_add_f32_e32 v0, v1, v0
	s_waitcnt lgkmcnt(3)
	v_fma_mix_f32 v72, v0, v6, 0 op_sel_hi:[0,1,0]
	global_load_dwordx4 v[0:3], v[10:11], off offset:3072
	s_waitcnt vmcnt(1)
	v_lshrrev_b32_e32 v5, 1, v84
	v_and_b32_e32 v4, 0x7070707, v84
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v6, v14, v15, v4
	v_perm_b32 v23, v16, v18, v4
	v_perm_b32 v6, v23, v6, v5
	v_perm_b32 v23, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v23, v5
	v_perm_b32 v4, v5, v6, s0
	v_perm_b32 v5, v5, v6, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[68:69], v[4:5], 0
	v_lshrrev_b32_e32 v5, 1, v85
	v_and_b32_e32 v4, 0x7070707, v85
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v6, v14, v15, v4
	v_perm_b32 v23, v16, v18, v4
	v_perm_b32 v6, v23, v6, v5
	v_perm_b32 v23, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v23, v5
	v_perm_b32 v4, v5, v6, s0
	v_perm_b32 v5, v5, v6, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[70:71], v[4:5], a[0:3]
	v_lshrrev_b32_e32 v5, 1, v86
	v_and_b32_e32 v4, 0x7070707, v86
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v6, v14, v15, v4
	v_perm_b32 v23, v16, v18, v4
	v_perm_b32 v6, v23, v6, v5
	v_perm_b32 v23, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v23, v5
	v_perm_b32 v4, v5, v6, s0
	v_perm_b32 v5, v5, v6, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[64:65], v[4:5], 0
	v_lshrrev_b32_e32 v5, 1, v87
	v_and_b32_e32 v4, 0x7070707, v87
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v6, v14, v15, v4
	v_perm_b32 v23, v16, v18, v4
	v_perm_b32 v6, v23, v6, v5
	v_perm_b32 v23, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v23, v5
	v_perm_b32 v4, v5, v6, s0
	v_perm_b32 v5, v5, v6, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[66:67], v[4:5], a[2:5]
	v_lshrrev_b32_e32 v4, 4, v84
	v_lshrrev_b32_e32 v5, 5, v84
	v_and_b32_e32 v4, 0x7070707, v4
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v6, v14, v15, v4
	v_perm_b32 v23, v16, v18, v4
	v_perm_b32 v6, v23, v6, v5
	v_perm_b32 v23, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v23, v5
	v_perm_b32 v4, v5, v6, s0
	v_perm_b32 v5, v5, v6, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[60:61], v[4:5], 0
	v_lshrrev_b32_e32 v4, 4, v85
	v_lshrrev_b32_e32 v5, 5, v85
	v_and_b32_e32 v4, 0x7070707, v4
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v6, v14, v15, v4
	v_perm_b32 v23, v16, v18, v4
	v_perm_b32 v6, v23, v6, v5
	v_perm_b32 v23, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v23, v5
	v_perm_b32 v4, v5, v6, s0
	v_perm_b32 v5, v5, v6, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[62:63], v[4:5], a[4:7]
	v_lshrrev_b32_e32 v4, 4, v86
	v_lshrrev_b32_e32 v5, 5, v86
	v_and_b32_e32 v4, 0x7070707, v4
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v6, v14, v15, v4
	v_perm_b32 v23, v16, v18, v4
	v_perm_b32 v6, v23, v6, v5
	v_perm_b32 v23, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v23, v5
	v_perm_b32 v4, v5, v6, s0
	v_perm_b32 v5, v5, v6, s1
	v_accvgpr_read_b32 v23, a2
	v_accvgpr_read_b32 v6, a4
	v_mfma_f32_4x4x4bf16_1k a[6:9], v[56:57], v[4:5], 0
	v_lshrrev_b32_e32 v4, 4, v87
	v_lshrrev_b32_e32 v5, 5, v87
	v_and_b32_e32 v4, 0x7070707, v4
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v57, v14, v15, v4
	v_perm_b32 v60, v16, v18, v4
	v_perm_b32 v57, v60, v57, v5
	v_perm_b32 v60, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v60, v5
	v_perm_b32 v4, v5, v57, s0
	v_perm_b32 v5, v5, v57, s1
	v_accvgpr_read_b32 v56, a0
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[58:59], v[4:5], a[6:9]
	v_add_f32_e32 v5, v56, v23
	s_nop 3
	v_accvgpr_read_b32 v4, a0
	v_add_f32_e32 v4, v6, v4
	v_add_f32_e32 v4, v5, v4
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v5, 1, v0
	s_waitcnt lgkmcnt(2)
	v_fma_mix_f32 v56, v4, v7, v22 op_sel_hi:[0,1,0]
	v_and_b32_e32 v4, 0x7070707, v0
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v6, v14, v15, v4
	v_perm_b32 v7, v16, v18, v4
	v_perm_b32 v6, v7, v6, v5
	v_perm_b32 v7, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v7, v5
	v_perm_b32 v4, v5, v6, s0
	v_perm_b32 v5, v5, v6, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[52:53], v[4:5], 0
	v_lshrrev_b32_e32 v5, 1, v1
	v_and_b32_e32 v4, 0x7070707, v1
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v6, v14, v15, v4
	v_perm_b32 v7, v16, v18, v4
	v_perm_b32 v6, v7, v6, v5
	v_perm_b32 v7, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v5, v4, v7, v5
	v_perm_b32 v4, v5, v6, s0
	v_perm_b32 v5, v5, v6, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[54:55], v[4:5], a[0:3]
	v_lshrrev_b32_e32 v5, 1, v2
	v_and_b32_e32 v4, 0x7070707, v2
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v6, v14, v15, v4
	v_perm_b32 v7, v16, v18, v4
	v_perm_b32 v6, v7, v6, v5
	v_perm_b32 v7, v17, v19, v4
	v_perm_b32 v4, v20, v21, v4
	v_perm_b32 v4, v4, v7, v5
	v_perm_b32 v22, v4, v6, s0
	v_perm_b32 v23, v4, v6, s1
	v_add_co_u32_e32 v4, vcc, s3, v10
	v_addc_co_u32_e32 v5, vcc, 0, v11, vcc
	global_load_dwordx4 v[4:7], v[4:5], off
	v_lshrrev_b32_e32 v11, 1, v3
	v_and_b32_e32 v10, 0x7070707, v3
	v_and_b32_e32 v11, 0x4040404, v11
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[48:49], v[22:23], 0
	v_or_b32_e32 v11, 0x3020100, v11
	v_perm_b32 v22, v14, v15, v10
	v_perm_b32 v23, v16, v18, v10
	v_perm_b32 v22, v23, v22, v11
	v_perm_b32 v23, v17, v19, v10
	v_perm_b32 v10, v20, v21, v10
	v_perm_b32 v11, v10, v23, v11
	v_perm_b32 v10, v11, v22, s0
	v_perm_b32 v11, v11, v22, s1
	v_cmp_gt_u32_e32 vcc, 16, v12
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[50:51], v[10:11], a[2:5]
	v_lshrrev_b32_e32 v10, 4, v0
	v_lshrrev_b32_e32 v0, 5, v0
	v_and_b32_e32 v10, 0x7070707, v10
	v_and_b32_e32 v0, 0x4040404, v0
	v_or_b32_e32 v0, 0x3020100, v0
	v_perm_b32 v11, v14, v15, v10
	v_perm_b32 v22, v16, v18, v10
	v_perm_b32 v11, v22, v11, v0
	v_perm_b32 v22, v17, v19, v10
	v_perm_b32 v10, v20, v21, v10
	v_perm_b32 v0, v10, v22, v0
	v_perm_b32 v10, v0, v11, s0
	v_perm_b32 v11, v0, v11, s1
	v_lshrrev_b32_e32 v0, 4, v1
	v_lshrrev_b32_e32 v1, 5, v1
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[44:45], v[10:11], 0
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v10, v14, v15, v0
	v_perm_b32 v11, v16, v18, v0
	v_perm_b32 v10, v11, v10, v1
	v_perm_b32 v11, v17, v19, v0
	v_perm_b32 v0, v20, v21, v0
	v_perm_b32 v1, v0, v11, v1
	v_perm_b32 v0, v1, v10, s0
	v_perm_b32 v1, v1, v10, s1
	v_accvgpr_read_b32 v11, a0
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[46:47], v[0:1], a[4:7]
	v_lshrrev_b32_e32 v0, 4, v2
	v_lshrrev_b32_e32 v1, 5, v2
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v2, v14, v15, v0
	v_perm_b32 v10, v16, v18, v0
	v_perm_b32 v2, v10, v2, v1
	v_perm_b32 v10, v17, v19, v0
	v_perm_b32 v0, v20, v21, v0
	v_perm_b32 v1, v0, v10, v1
	v_perm_b32 v0, v1, v2, s0
	v_perm_b32 v1, v1, v2, s1
	v_accvgpr_read_b32 v10, a2
	v_accvgpr_read_b32 v2, a4
	v_mfma_f32_4x4x4bf16_1k a[6:9], v[40:41], v[0:1], 0
	v_lshrrev_b32_e32 v0, 4, v3
	v_lshrrev_b32_e32 v1, 5, v3
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v14, v15, v0
	v_perm_b32 v22, v16, v18, v0
	v_perm_b32 v3, v22, v3, v1
	v_perm_b32 v22, v17, v19, v0
	v_perm_b32 v0, v20, v21, v0
	v_perm_b32 v1, v0, v22, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[42:43], v[0:1], a[6:9]
	v_add_f32_e32 v1, v11, v10
	s_nop 3
	v_accvgpr_read_b32 v0, a0
	v_add_f32_e32 v0, v2, v0
	v_add_f32_e32 v0, v1, v0
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v1, 1, v4
	s_waitcnt lgkmcnt(1)
	v_fma_mix_f32 v2, v0, v88, v72 op_sel_hi:[0,1,0]
	v_and_b32_e32 v0, 0x7070707, v4
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v14, v15, v0
	v_perm_b32 v10, v16, v18, v0
	v_perm_b32 v3, v10, v3, v1
	v_perm_b32 v10, v17, v19, v0
	v_perm_b32 v0, v20, v21, v0
	v_perm_b32 v1, v0, v10, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[36:37], v[0:1], 0
	v_lshrrev_b32_e32 v1, 1, v5
	v_and_b32_e32 v0, 0x7070707, v5
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v14, v15, v0
	v_perm_b32 v10, v16, v18, v0
	v_perm_b32 v3, v10, v3, v1
	v_perm_b32 v10, v17, v19, v0
	v_perm_b32 v0, v20, v21, v0
	v_perm_b32 v1, v0, v10, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[38:39], v[0:1], a[0:3]
	v_lshrrev_b32_e32 v1, 1, v6
	v_and_b32_e32 v0, 0x7070707, v6
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v14, v15, v0
	v_perm_b32 v10, v16, v18, v0
	v_perm_b32 v3, v10, v3, v1
	v_perm_b32 v10, v17, v19, v0
	v_perm_b32 v0, v20, v21, v0
	v_perm_b32 v1, v0, v10, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[32:33], v[0:1], 0
	v_lshrrev_b32_e32 v1, 1, v7
	v_and_b32_e32 v0, 0x7070707, v7
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v14, v15, v0
	v_perm_b32 v10, v16, v18, v0
	v_perm_b32 v3, v10, v3, v1
	v_perm_b32 v10, v17, v19, v0
	v_perm_b32 v0, v20, v21, v0
	v_perm_b32 v1, v0, v10, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[34:35], v[0:1], a[2:5]
	v_lshrrev_b32_e32 v0, 4, v4
	v_lshrrev_b32_e32 v1, 5, v4
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v14, v15, v0
	v_perm_b32 v4, v16, v18, v0
	v_perm_b32 v3, v4, v3, v1
	v_perm_b32 v4, v17, v19, v0
	v_perm_b32 v0, v20, v21, v0
	v_perm_b32 v1, v0, v4, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[28:29], v[0:1], 0
	v_lshrrev_b32_e32 v0, 4, v5
	v_lshrrev_b32_e32 v1, 5, v5
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v14, v15, v0
	v_perm_b32 v4, v16, v18, v0
	v_perm_b32 v3, v4, v3, v1
	v_perm_b32 v4, v17, v19, v0
	v_perm_b32 v0, v20, v21, v0
	v_perm_b32 v1, v0, v4, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	v_accvgpr_read_b32 v5, a0
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[30:31], v[0:1], a[4:7]
	v_lshrrev_b32_e32 v0, 4, v6
	v_lshrrev_b32_e32 v1, 5, v6
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v14, v15, v0
	v_perm_b32 v4, v16, v18, v0
	v_perm_b32 v3, v4, v3, v1
	v_perm_b32 v4, v17, v19, v0
	v_perm_b32 v0, v20, v21, v0
	v_perm_b32 v1, v0, v4, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	v_accvgpr_read_b32 v4, a2
	v_accvgpr_read_b32 v3, a4
	v_mfma_f32_4x4x4bf16_1k a[6:9], v[24:25], v[0:1], 0
	v_lshrrev_b32_e32 v0, 4, v7
	v_lshrrev_b32_e32 v1, 5, v7
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v6, v14, v15, v0
	v_perm_b32 v7, v16, v18, v0
	v_perm_b32 v6, v7, v6, v1
	v_perm_b32 v7, v17, v19, v0
	v_perm_b32 v0, v20, v21, v0
	v_perm_b32 v1, v0, v7, v1
	v_perm_b32 v0, v1, v6, s0
	v_perm_b32 v1, v1, v6, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[26:27], v[0:1], a[6:9]
	v_add_f32_e32 v1, v5, v4
	s_nop 3
	v_accvgpr_read_b32 v0, a0
	v_add_f32_e32 v0, v3, v0
	v_add_f32_e32 v0, v1, v0
	s_waitcnt lgkmcnt(0)
	v_fma_mix_f32 v0, v0, v89, v56 op_sel_hi:[0,1,0]
	v_add_f32_e32 v0, v2, v0
	ds_swizzle_b32 v1, v0 offset:swizzle(SWAP,16)
	s_waitcnt lgkmcnt(0)
	v_add_f32_e32 v1, v0, v1
	v_xor_b32_e32 v0, 0x80, v13
	ds_bpermute_b32 v2, v0, v1
	v_or_b32_e32 v0, v8, v9
	v_cmp_gt_i32_e64 s[0:1], s8, v0
	s_and_b64 s[0:1], vcc, s[0:1]
	s_and_saveexec_b64 s[6:7], s[0:1]
	s_cbranch_execz .LBB0_11
; %bb.6:
	s_load_dwordx2 s[0:1], s[4:5], 0x18
	s_waitcnt lgkmcnt(0)
	v_add_f32_e32 v1, v1, v2
	s_mov_b32 s3, 0x7f800000
	v_and_b32_e32 v2, 0x7f800000, v1
	v_cmp_ne_u32_e32 vcc, s3, v2
                                        ; implicit-def: $vgpr2
	s_and_saveexec_b64 s[4:5], vcc
	s_xor_b64 s[4:5], exec, s[4:5]
; %bb.7:
	v_bfe_u32 v2, v1, 16, 1
	s_movk_i32 s3, 0x7fff
	v_add3_u32 v2, v1, v2, s3
                                        ; implicit-def: $vgpr1
; %bb.8:
	s_andn2_saveexec_b64 s[4:5], s[4:5]
; %bb.9:
	v_mov_b32_e32 v2, 0
	v_or_b32_e32 v3, 0x10000, v1
	v_cmp_eq_u32_sdwa vcc, v1, v2 src0_sel:WORD_0 src1_sel:DWORD
	v_cndmask_b32_e32 v2, v3, v1, vcc
; %bb.10:
	s_or_b64 exec, exec, s[4:5]
	s_mul_hi_i32 s3, s8, s2
	s_mul_i32 s2, s8, s2
	s_lshl_b64 s[2:3], s[2:3], 1
	v_ashrrev_i32_e32 v1, 31, v0
	s_add_u32 s0, s0, s2
	s_addc_u32 s1, s1, s3
	v_lshlrev_b64 v[0:1], 1, v[0:1]
	v_mov_b32_e32 v3, s1
	v_add_co_u32_e32 v0, vcc, s0, v0
	v_addc_co_u32_e32 v1, vcc, v3, v1, vcc
	global_store_short_d16_hi v[0:1], v2, off
.LBB0_11:
	s_endpgm
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel q505_ED
		.amdhsa_group_segment_fixed_size 3840
		.amdhsa_private_segment_fixed_size 0
		.amdhsa_kernarg_size 60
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
		.amdhsa_system_sgpr_workgroup_id_z 1
		.amdhsa_system_sgpr_workgroup_info 0
		.amdhsa_system_vgpr_workitem_id 0
		.amdhsa_next_free_vgpr 126
		.amdhsa_next_free_sgpr 18
		.amdhsa_accum_offset 116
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
	.size	q505_ED, .Lfunc_end0-q505_ED
                                        ; -- End function
	.set q505_ED.num_vgpr, 114
	.set q505_ED.num_agpr, 10
	.set q505_ED.numbered_sgpr, 18
	.set q505_ED.num_named_barrier, 0
	.set q505_ED.private_seg_size, 0
	.set q505_ED.uses_vcc, 1
	.set q505_ED.uses_flat_scratch, 0
	.set q505_ED.has_dyn_sized_stack, 0
	.set q505_ED.has_recursion, 0
	.set q505_ED.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 5904
; TotalNumSgprs: 22
; NumVgprs: 114
; NumAgprs: 10
; TotalNumVgprs: 126
; ScratchSize: 0
; MemoryBound: 0
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 3840 bytes/workgroup (compile time only)
; SGPRBlocks: 2
; VGPRBlocks: 15
; NumSGPRsForWavesPerEU: 22
; NumVGPRsForWavesPerEU: 126
; AccumOffset: 116
; Occupancy: 4
; WaveLimiterHint : 1
; COMPUTE_PGM_RSRC2:SCRATCH_EN: 0
; COMPUTE_PGM_RSRC2:USER_SGPR: 6
; COMPUTE_PGM_RSRC2:TRAP_HANDLER: 0
; COMPUTE_PGM_RSRC2:TGID_X_EN: 1
; COMPUTE_PGM_RSRC2:TGID_Y_EN: 0
; COMPUTE_PGM_RSRC2:TGID_Z_EN: 1
; COMPUTE_PGM_RSRC2:TIDIG_COMP_CNT: 0
; COMPUTE_PGM_RSRC3_GFX90A:ACCUM_OFFSET: 28
; COMPUTE_PGM_RSRC3_GFX90A:TG_SPLIT: 0
	.text
	.protected	q505_ED2sw                ; -- Begin function q505_ED2sw
	.globl	q505_ED2sw
	.p2align	8
	.type	q505_ED2sw,@function
q505_ED2sw:                               ; @q505_ED2sw
; %bb.0:
	s_load_dwordx2 s[0:1], s[4:5], 0x20
	s_load_dwordx4 s[8:11], s[4:5], 0x30
	s_mov_b32 s2, s7
	s_ashr_i32 s3, s7, 31
	s_lshl_b64 s[12:13], s[2:3], 2
	s_waitcnt lgkmcnt(0)
	s_add_u32 s0, s0, s12
	s_addc_u32 s1, s1, s13
	s_load_dword s3, s[0:1], 0x0
	s_waitcnt lgkmcnt(0)
	s_cmp_lt_i32 s3, 0
	s_cselect_b64 s[0:1], -1, 0
	s_cmp_ge_i32 s3, s9
	s_cselect_b64 s[12:13], -1, 0
	s_or_b64 s[0:1], s[0:1], s[12:13]
	s_and_b64 vcc, exec, s[0:1]
	s_cbranch_vccnz .LBB1_11
; %bb.1:
	s_load_dwordx2 s[0:1], s[4:5], 0x0
	s_movk_i32 s7, 0x50
	v_cmp_gt_u32_e32 vcc, s7, v0
	s_and_saveexec_b64 s[12:13], vcc
	s_cbranch_execz .LBB1_3
; %bb.2:
	s_load_dwordx2 s[14:15], s[4:5], 0x10
	s_mul_i32 s9, s2, 0x500
	s_mul_hi_i32 s7, s2, 0x500
	v_lshlrev_b32_e32 v1, 4, v0
	s_waitcnt lgkmcnt(0)
	s_add_u32 s14, s14, s9
	s_addc_u32 s15, s15, s7
	global_load_dwordx4 v[2:5], v1, s[14:15]
	s_waitcnt vmcnt(0)
	ds_write_b128 v1, v[2:5]
.LBB1_3:
	s_or_b64 exec, exec, s[12:13]
	s_movk_i32 s7, 0x80
	v_cmp_gt_u32_e32 vcc, s7, v0
	s_ashr_i32 s9, s8, 31
	s_and_saveexec_b64 s[12:13], vcc
	s_cbranch_execz .LBB1_5
; %bb.4:
	s_load_dwordx2 s[14:15], s[4:5], 0x8
	s_mul_i32 s7, s9, s3
	s_mul_hi_u32 s11, s8, s3
	s_add_i32 s7, s11, s7
	s_mul_i32 s11, s8, s3
	s_mul_i32 s7, s7, 40
	s_mul_hi_u32 s16, s11, 40
	s_add_i32 s16, s16, s7
	s_mul_i32 s11, s11, 40
	s_waitcnt lgkmcnt(0)
	s_add_u32 s11, s14, s11
	s_addc_u32 s16, s15, s16
	s_ashr_i32 s7, s6, 31
	s_lshl_b64 s[14:15], s[6:7], 7
	s_add_u32 s7, s11, s14
	v_and_b32_e32 v1, 31, v0
	s_addc_u32 s11, s16, s15
	v_lshlrev_b32_e32 v1, 2, v1
	s_lshr_b64 s[14:15], s[8:9], 1
	v_mov_b32_e32 v2, s11
	v_add_co_u32_e32 v12, vcc, s7, v1
	v_lshrrev_b32_e32 v14, 5, v0
	v_addc_co_u32_e32 v13, vcc, 0, v2, vcc
	v_mad_u64_u32 v[2:3], s[16:17], s14, v14, 0
	v_mov_b32_e32 v4, v3
	s_lshr_b32 s7, s9, 1
	v_mad_u64_u32 v[4:5], s[16:17], s7, v14, v[4:5]
	v_or_b32_e32 v15, 4, v14
	v_mov_b32_e32 v3, v4
	v_mad_u64_u32 v[4:5], s[16:17], s14, v15, 0
	v_mov_b32_e32 v6, v5
	v_mad_u64_u32 v[6:7], s[16:17], s7, v15, v[6:7]
	v_or_b32_e32 v16, 8, v14
	v_mov_b32_e32 v5, v6
	v_mad_u64_u32 v[6:7], s[16:17], s14, v16, 0
	v_lshlrev_b64 v[2:3], 2, v[2:3]
	v_mov_b32_e32 v8, v7
	v_add_co_u32_e32 v2, vcc, v12, v2
	v_mad_u64_u32 v[8:9], s[16:17], s7, v16, v[8:9]
	v_or_b32_e32 v17, 12, v14
	v_addc_co_u32_e32 v3, vcc, v13, v3, vcc
	v_lshlrev_b64 v[4:5], 2, v[4:5]
	v_mov_b32_e32 v7, v8
	v_mad_u64_u32 v[8:9], s[16:17], s14, v17, 0
	v_add_co_u32_e32 v4, vcc, v12, v4
	v_mov_b32_e32 v10, v9
	v_addc_co_u32_e32 v5, vcc, v13, v5, vcc
	v_lshlrev_b64 v[6:7], 2, v[6:7]
	v_mad_u64_u32 v[10:11], s[16:17], s7, v17, v[10:11]
	v_add_co_u32_e32 v6, vcc, v12, v6
	v_mov_b32_e32 v9, v10
	v_addc_co_u32_e32 v7, vcc, v13, v7, vcc
	v_lshlrev_b64 v[8:9], 2, v[8:9]
	v_add_co_u32_e32 v8, vcc, v12, v8
	v_addc_co_u32_e32 v9, vcc, v13, v9, vcc
	global_load_dword v10, v[2:3], off
	global_load_dword v11, v[4:5], off
	global_load_dword v18, v[6:7], off
	global_load_dword v19, v[8:9], off
	v_or_b32_e32 v6, 16, v14
	v_mad_u64_u32 v[2:3], s[14:15], s14, v6, 0
	v_mov_b32_e32 v4, v3
	v_mad_u64_u32 v[4:5], s[14:15], s7, v6, v[4:5]
	v_mov_b32_e32 v3, v4
	v_lshlrev_b64 v[2:3], 2, v[2:3]
	v_add_co_u32_e32 v2, vcc, v12, v2
	v_addc_co_u32_e32 v3, vcc, v13, v3, vcc
	global_load_dword v2, v[2:3], off
	v_lshl_or_b32 v3, v14, 7, v1
	v_lshl_or_b32 v4, v15, 7, v1
	v_lshl_or_b32 v5, v16, 7, v1
	v_lshl_or_b32 v7, v17, 7, v1
	v_lshl_or_b32 v1, v6, 7, v1
	s_waitcnt vmcnt(4)
	ds_write_b32 v3, v10 offset:1280
	s_waitcnt vmcnt(3)
	ds_write_b32 v4, v11 offset:1280
	s_waitcnt vmcnt(2)
	ds_write_b32 v5, v18 offset:1280
	s_waitcnt vmcnt(1)
	ds_write_b32 v7, v19 offset:1280
	s_waitcnt vmcnt(0)
	ds_write_b32 v1, v2 offset:1280
.LBB1_5:
	s_or_b64 exec, exec, s[12:13]
	v_lshrrev_b32_e32 v1, 2, v0
	v_and_b32_e32 v1, 48, v1
	v_lshl_or_b32 v4, s6, 6, v1
	v_ashrrev_i32_e32 v5, 31, v4
	v_mov_b32_e32 v2, s8
	v_mad_u64_u32 v[2:3], s[6:7], s3, v2, v[4:5]
	s_mul_i32 s3, s3, s9
	v_add_u32_e32 v5, s3, v3
	s_movk_i32 s3, 0x140
	s_waitcnt lgkmcnt(0)
	v_pk_mov_b32 v[6:7], s[0:1], s[0:1] op_sel:[0,1]
	v_and_b32_e32 v8, 63, v0
	v_mad_u64_u32 v[2:3], s[0:1], v2, s3, v[6:7]
	v_lshlrev_b32_e32 v9, 4, v8
	v_mov_b32_e32 v6, v3
	v_mad_u64_u32 v[10:11], s[0:1], v5, s3, v[6:7]
	v_add_co_u32_e32 v6, vcc, v2, v9
	v_addc_co_u32_e32 v7, vcc, 0, v10, vcc
	s_barrier
	global_load_dwordx4 v[20:23], v[6:7], off slc
	v_lshlrev_b32_e32 v9, 2, v8
	v_and_b32_e32 v5, 15, v0
	v_and_b32_e32 v0, 0xc0, v9
	v_lshlrev_b32_e32 v1, 1, v1
	ds_read_b128 v[98:101], v0
	ds_read_b128 v[102:105], v0 offset:16
	ds_read_b128 v[106:109], v0 offset:32
	ds_read_b128 v[110:113], v0 offset:48
	ds_read_b128 v[84:87], v0 offset:256
	ds_read_b128 v[80:83], v0 offset:272
	ds_read_b128 v[76:79], v0 offset:288
	ds_read_b128 v[72:75], v0 offset:304
	ds_read_b128 v[68:71], v0 offset:512
	ds_read_b128 v[64:67], v0 offset:528
	ds_read_b128 v[60:63], v0 offset:544
	ds_read_b128 v[56:59], v0 offset:560
	ds_read_b128 v[52:55], v0 offset:768
	ds_read_b128 v[48:51], v0 offset:784
	ds_read_b128 v[44:47], v0 offset:800
	ds_read_b128 v[40:43], v0 offset:816
	ds_read_b128 v[36:39], v0 offset:1024
	ds_read_b128 v[32:35], v0 offset:1040
	ds_read_b128 v[28:31], v0 offset:1056
	ds_read_b128 v[24:27], v0 offset:1072
	v_add3_u32 v0, v0, v0, v1
	v_lshl_or_b32 v18, v5, 1, v0
	global_load_dwordx4 v[0:3], v[6:7], off offset:1024 slc
	s_or_b32 s3, s10, 0x20b00c44
	s_or_b32 s6, s10, 0x82a6d0fe
	s_or_b32 s7, s10, 0xe2b28a54
	s_or_b32 s9, s10, 0x18c85080
	s_or_b32 s11, s10, 0xc1c1c2c2
	s_or_b32 s12, s10, 0xc2c2c2c2
	s_or_b32 s13, s10, 0x42424242
	s_or_b32 s10, s10, 0x4241413f
	;;#ASMSTART
	v_mov_b32 v10, s3
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v11, s6
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v12, s7
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v14, s9
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v13, s11
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v15, s12
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v16, s13
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v17, s10
	;;#ASMEND
	s_mov_b32 s0, 0x5010400
	s_mov_b32 s1, 0x7030602
	s_movk_i32 s3, 0x1000
	s_waitcnt vmcnt(1)
	v_lshrrev_b32_e32 v88, 1, v20
	v_and_b32_e32 v19, 0x7070707, v20
	v_lshrrev_b32_e32 v90, 1, v21
	v_and_b32_e32 v88, 0x4040404, v88
	v_and_b32_e32 v89, 0x7070707, v21
	v_perm_b32 v91, v10, v11, v19
	v_perm_b32 v92, v12, v14, v19
	v_perm_b32 v93, v13, v15, v19
	v_perm_b32 v19, v16, v17, v19
	v_and_b32_e32 v90, 0x4040404, v90
	v_or_b32_e32 v88, 0x3020100, v88
	v_perm_b32 v94, v10, v11, v89
	v_perm_b32 v95, v12, v14, v89
	v_perm_b32 v96, v13, v15, v89
	v_perm_b32 v89, v16, v17, v89
	v_or_b32_e32 v90, 0x3020100, v90
	v_perm_b32 v91, v92, v91, v88
	v_perm_b32 v19, v19, v93, v88
	v_perm_b32 v93, v89, v96, v90
	v_perm_b32 v88, v19, v91, s0
	v_perm_b32 v89, v19, v91, s1
	v_perm_b32 v92, v95, v94, v90
	v_perm_b32 v90, v93, v92, s0
	s_waitcnt lgkmcnt(14)
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[98:99], v[88:89], 0
	v_lshrrev_b32_e32 v88, 1, v22
	v_perm_b32 v91, v93, v92, s1
	v_and_b32_e32 v19, 0x7070707, v22
	v_and_b32_e32 v88, 0x4040404, v88
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[100:101], v[90:91], a[0:3]
	v_or_b32_e32 v88, 0x3020100, v88
	v_perm_b32 v89, v10, v11, v19
	v_perm_b32 v90, v12, v14, v19
	v_perm_b32 v89, v90, v89, v88
	v_perm_b32 v90, v13, v15, v19
	v_perm_b32 v19, v16, v17, v19
	v_perm_b32 v19, v19, v90, v88
	v_perm_b32 v88, v19, v89, s0
	v_perm_b32 v89, v19, v89, s1
	v_and_b32_e32 v19, 0x7070707, v23
	v_perm_b32 v90, v12, v14, v19
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[102:103], v[88:89], 0
	v_lshrrev_b32_e32 v88, 1, v23
	v_and_b32_e32 v88, 0x4040404, v88
	v_or_b32_e32 v88, 0x3020100, v88
	v_perm_b32 v89, v10, v11, v19
	v_perm_b32 v89, v90, v89, v88
	v_perm_b32 v90, v13, v15, v19
	v_perm_b32 v19, v16, v17, v19
	v_perm_b32 v19, v19, v90, v88
	v_perm_b32 v88, v19, v89, s0
	v_perm_b32 v89, v19, v89, s1
	v_lshrrev_b32_e32 v19, 4, v20
	v_lshrrev_b32_e32 v20, 5, v20
	v_and_b32_e32 v19, 0x7070707, v19
	v_and_b32_e32 v20, 0x4040404, v20
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[104:105], v[88:89], a[2:5]
	v_or_b32_e32 v20, 0x3020100, v20
	v_perm_b32 v88, v10, v11, v19
	v_perm_b32 v89, v12, v14, v19
	v_perm_b32 v89, v89, v88, v20
	v_perm_b32 v88, v13, v15, v19
	v_perm_b32 v19, v16, v17, v19
	v_perm_b32 v19, v19, v88, v20
	v_perm_b32 v88, v19, v89, s0
	v_perm_b32 v89, v19, v89, s1
	v_lshrrev_b32_e32 v19, 4, v21
	v_lshrrev_b32_e32 v20, 5, v21
	v_and_b32_e32 v19, 0x7070707, v19
	v_and_b32_e32 v20, 0x4040404, v20
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[106:107], v[88:89], 0
	v_or_b32_e32 v20, 0x3020100, v20
	v_perm_b32 v21, v10, v11, v19
	v_perm_b32 v88, v12, v14, v19
	v_perm_b32 v21, v88, v21, v20
	v_perm_b32 v88, v13, v15, v19
	v_perm_b32 v19, v16, v17, v19
	v_perm_b32 v19, v19, v88, v20
	v_perm_b32 v20, v19, v21, s0
	v_perm_b32 v21, v19, v21, s1
	v_lshrrev_b32_e32 v19, 4, v22
	v_and_b32_e32 v19, 0x7070707, v19
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[108:109], v[20:21], a[4:7]
	v_lshrrev_b32_e32 v20, 5, v22
	v_and_b32_e32 v20, 0x4040404, v20
	v_or_b32_e32 v20, 0x3020100, v20
	v_perm_b32 v21, v10, v11, v19
	v_perm_b32 v22, v12, v14, v19
	v_perm_b32 v21, v22, v21, v20
	v_perm_b32 v22, v13, v15, v19
	v_perm_b32 v19, v16, v17, v19
	v_perm_b32 v19, v19, v22, v20
	v_perm_b32 v20, v19, v21, s0
	v_perm_b32 v21, v19, v21, s1
	v_lshrrev_b32_e32 v19, 4, v23
	v_and_b32_e32 v19, 0x7070707, v19
	v_mfma_f32_4x4x4bf16_1k a[6:9], v[110:111], v[20:21], 0
	v_lshrrev_b32_e32 v20, 5, v23
	v_and_b32_e32 v20, 0x4040404, v20
	v_or_b32_e32 v20, 0x3020100, v20
	v_perm_b32 v21, v10, v11, v19
	v_perm_b32 v23, v12, v14, v19
	v_perm_b32 v21, v23, v21, v20
	v_perm_b32 v23, v13, v15, v19
	v_perm_b32 v19, v16, v17, v19
	v_perm_b32 v19, v19, v23, v20
	v_perm_b32 v20, v19, v21, s0
	v_perm_b32 v21, v19, v21, s1
	v_accvgpr_read_b32 v88, a2
	v_accvgpr_read_b32 v89, a0
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[112:113], v[20:21], a[6:9]
	v_accvgpr_read_b32 v22, a4
	v_add_f32_e32 v20, v89, v88
	s_nop 2
	v_accvgpr_read_b32 v19, a0
	v_add_f32_e32 v19, v22, v19
	v_add_f32_e32 v19, v20, v19
	ds_read_u16 v20, v18 offset:1280
	ds_read_u16 v21, v18 offset:1792
	ds_read_u16 v22, v18 offset:2304
	ds_read_u16 v23, v18 offset:2816
	ds_read_u16 v92, v18 offset:3328
	global_load_dwordx4 v[88:91], v[6:7], off offset:2048 slc
	s_waitcnt lgkmcnt(4)
	v_fma_mix_f32 v20, v19, v20, 0 op_sel_hi:[0,1,0]
	s_waitcnt vmcnt(1)
	v_lshrrev_b32_e32 v19, 1, v0
	v_and_b32_e32 v18, 0x7070707, v0
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v93, v10, v11, v18
	v_perm_b32 v94, v12, v14, v18
	v_perm_b32 v93, v94, v93, v19
	v_perm_b32 v94, v13, v15, v18
	v_perm_b32 v18, v16, v17, v18
	v_perm_b32 v19, v18, v94, v19
	v_perm_b32 v18, v19, v93, s0
	v_perm_b32 v19, v19, v93, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[84:85], v[18:19], 0
	v_lshrrev_b32_e32 v19, 1, v1
	v_and_b32_e32 v18, 0x7070707, v1
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v84, v10, v11, v18
	v_perm_b32 v85, v12, v14, v18
	v_perm_b32 v84, v85, v84, v19
	v_perm_b32 v85, v13, v15, v18
	v_perm_b32 v18, v16, v17, v18
	v_perm_b32 v19, v18, v85, v19
	v_perm_b32 v18, v19, v84, s0
	v_perm_b32 v19, v19, v84, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[86:87], v[18:19], a[0:3]
	v_lshrrev_b32_e32 v19, 1, v2
	v_and_b32_e32 v18, 0x7070707, v2
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v84, v10, v11, v18
	v_perm_b32 v85, v12, v14, v18
	v_perm_b32 v84, v85, v84, v19
	v_perm_b32 v85, v13, v15, v18
	v_perm_b32 v18, v16, v17, v18
	v_perm_b32 v19, v18, v85, v19
	v_perm_b32 v18, v19, v84, s0
	v_perm_b32 v19, v19, v84, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[80:81], v[18:19], 0
	v_lshrrev_b32_e32 v19, 1, v3
	v_and_b32_e32 v18, 0x7070707, v3
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v80, v10, v11, v18
	v_perm_b32 v81, v12, v14, v18
	v_perm_b32 v80, v81, v80, v19
	v_perm_b32 v81, v13, v15, v18
	v_perm_b32 v18, v16, v17, v18
	v_perm_b32 v19, v18, v81, v19
	v_perm_b32 v18, v19, v80, s0
	v_perm_b32 v19, v19, v80, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[82:83], v[18:19], a[2:5]
	v_lshrrev_b32_e32 v18, 4, v0
	v_lshrrev_b32_e32 v0, 5, v0
	v_and_b32_e32 v18, 0x7070707, v18
	v_and_b32_e32 v0, 0x4040404, v0
	v_or_b32_e32 v0, 0x3020100, v0
	v_perm_b32 v19, v10, v11, v18
	v_perm_b32 v80, v12, v14, v18
	v_perm_b32 v19, v80, v19, v0
	v_perm_b32 v80, v13, v15, v18
	v_perm_b32 v18, v16, v17, v18
	v_perm_b32 v0, v18, v80, v0
	v_perm_b32 v18, v0, v19, s0
	v_perm_b32 v19, v0, v19, s1
	v_lshrrev_b32_e32 v0, 4, v1
	v_lshrrev_b32_e32 v1, 5, v1
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[76:77], v[18:19], 0
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v18, v10, v11, v0
	v_perm_b32 v19, v12, v14, v0
	v_perm_b32 v18, v19, v18, v1
	v_perm_b32 v19, v13, v15, v0
	v_perm_b32 v0, v16, v17, v0
	v_perm_b32 v1, v0, v19, v1
	v_perm_b32 v0, v1, v18, s0
	v_perm_b32 v1, v1, v18, s1
	v_accvgpr_read_b32 v19, a0
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[78:79], v[0:1], a[4:7]
	v_lshrrev_b32_e32 v0, 4, v2
	v_lshrrev_b32_e32 v1, 5, v2
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v2, v10, v11, v0
	v_perm_b32 v18, v12, v14, v0
	v_perm_b32 v2, v18, v2, v1
	v_perm_b32 v18, v13, v15, v0
	v_perm_b32 v0, v16, v17, v0
	v_perm_b32 v1, v0, v18, v1
	v_perm_b32 v0, v1, v2, s0
	v_perm_b32 v1, v1, v2, s1
	v_accvgpr_read_b32 v18, a2
	v_accvgpr_read_b32 v2, a4
	v_mfma_f32_4x4x4bf16_1k a[6:9], v[72:73], v[0:1], 0
	v_lshrrev_b32_e32 v0, 4, v3
	v_lshrrev_b32_e32 v1, 5, v3
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v10, v11, v0
	v_perm_b32 v72, v12, v14, v0
	v_perm_b32 v3, v72, v3, v1
	v_perm_b32 v72, v13, v15, v0
	v_perm_b32 v0, v16, v17, v0
	v_perm_b32 v1, v0, v72, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[74:75], v[0:1], a[6:9]
	v_add_f32_e32 v1, v19, v18
	s_nop 3
	v_accvgpr_read_b32 v0, a0
	v_add_f32_e32 v0, v2, v0
	v_add_f32_e32 v0, v1, v0
	s_waitcnt lgkmcnt(3)
	v_fma_mix_f32 v72, v0, v21, 0 op_sel_hi:[0,1,0]
	global_load_dwordx4 v[0:3], v[6:7], off offset:3072 slc
	s_waitcnt vmcnt(1)
	v_lshrrev_b32_e32 v19, 1, v88
	v_and_b32_e32 v18, 0x7070707, v88
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v21, v10, v11, v18
	v_perm_b32 v73, v12, v14, v18
	v_perm_b32 v21, v73, v21, v19
	v_perm_b32 v73, v13, v15, v18
	v_perm_b32 v18, v16, v17, v18
	v_perm_b32 v19, v18, v73, v19
	v_perm_b32 v18, v19, v21, s0
	v_perm_b32 v19, v19, v21, s1
	v_add_co_u32_e32 v6, vcc, s3, v6
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[68:69], v[18:19], 0
	v_lshrrev_b32_e32 v19, 1, v89
	v_and_b32_e32 v18, 0x7070707, v89
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v21, v10, v11, v18
	v_perm_b32 v68, v12, v14, v18
	v_perm_b32 v21, v68, v21, v19
	v_perm_b32 v68, v13, v15, v18
	v_perm_b32 v18, v16, v17, v18
	v_perm_b32 v19, v18, v68, v19
	v_perm_b32 v18, v19, v21, s0
	v_perm_b32 v19, v19, v21, s1
	v_addc_co_u32_e32 v7, vcc, 0, v7, vcc
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[70:71], v[18:19], a[0:3]
	v_lshrrev_b32_e32 v19, 1, v90
	v_and_b32_e32 v18, 0x7070707, v90
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v21, v10, v11, v18
	v_perm_b32 v68, v12, v14, v18
	v_perm_b32 v21, v68, v21, v19
	v_perm_b32 v68, v13, v15, v18
	v_perm_b32 v18, v16, v17, v18
	v_perm_b32 v19, v18, v68, v19
	v_perm_b32 v18, v19, v21, s0
	v_perm_b32 v19, v19, v21, s1
	v_cmp_gt_u32_e32 vcc, 16, v8
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[64:65], v[18:19], 0
	v_lshrrev_b32_e32 v19, 1, v91
	v_and_b32_e32 v18, 0x7070707, v91
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v21, v10, v11, v18
	v_perm_b32 v64, v12, v14, v18
	v_perm_b32 v21, v64, v21, v19
	v_perm_b32 v64, v13, v15, v18
	v_perm_b32 v18, v16, v17, v18
	v_perm_b32 v19, v18, v64, v19
	v_perm_b32 v18, v19, v21, s0
	v_perm_b32 v19, v19, v21, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[66:67], v[18:19], a[2:5]
	v_lshrrev_b32_e32 v18, 4, v88
	v_lshrrev_b32_e32 v19, 5, v88
	v_and_b32_e32 v18, 0x7070707, v18
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v21, v10, v11, v18
	v_perm_b32 v64, v12, v14, v18
	v_perm_b32 v21, v64, v21, v19
	v_perm_b32 v64, v13, v15, v18
	v_perm_b32 v18, v16, v17, v18
	v_perm_b32 v19, v18, v64, v19
	v_perm_b32 v18, v19, v21, s0
	v_perm_b32 v19, v19, v21, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[60:61], v[18:19], 0
	v_lshrrev_b32_e32 v18, 4, v89
	v_lshrrev_b32_e32 v19, 5, v89
	v_and_b32_e32 v18, 0x7070707, v18
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v21, v10, v11, v18
	v_perm_b32 v60, v12, v14, v18
	v_perm_b32 v21, v60, v21, v19
	v_perm_b32 v60, v13, v15, v18
	v_perm_b32 v18, v16, v17, v18
	v_perm_b32 v19, v18, v60, v19
	v_perm_b32 v18, v19, v21, s0
	v_perm_b32 v19, v19, v21, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[62:63], v[18:19], a[4:7]
	v_lshrrev_b32_e32 v18, 4, v90
	v_lshrrev_b32_e32 v19, 5, v90
	v_and_b32_e32 v18, 0x7070707, v18
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v21, v10, v11, v18
	v_perm_b32 v60, v12, v14, v18
	v_perm_b32 v21, v60, v21, v19
	v_perm_b32 v60, v13, v15, v18
	v_perm_b32 v18, v16, v17, v18
	v_perm_b32 v19, v18, v60, v19
	v_perm_b32 v18, v19, v21, s0
	v_perm_b32 v19, v19, v21, s1
	v_accvgpr_read_b32 v21, a4
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k a[6:9], v[56:57], v[18:19], 0
	v_lshrrev_b32_e32 v18, 4, v91
	v_lshrrev_b32_e32 v19, 5, v91
	v_and_b32_e32 v18, 0x7070707, v18
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v60, v10, v11, v18
	v_perm_b32 v61, v12, v14, v18
	v_perm_b32 v60, v61, v60, v19
	v_perm_b32 v61, v13, v15, v18
	v_perm_b32 v18, v16, v17, v18
	v_perm_b32 v19, v18, v61, v19
	v_perm_b32 v18, v19, v60, s0
	v_perm_b32 v19, v19, v60, s1
	v_accvgpr_read_b32 v56, a2
	v_accvgpr_read_b32 v57, a0
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[58:59], v[18:19], a[6:9]
	v_add_f32_e32 v19, v57, v56
	s_nop 3
	v_accvgpr_read_b32 v18, a0
	v_add_f32_e32 v18, v21, v18
	v_add_f32_e32 v18, v19, v18
	s_waitcnt lgkmcnt(2)
	v_fma_mix_f32 v22, v18, v22, v20 op_sel_hi:[0,1,0]
	global_load_dwordx4 v[18:21], v[6:7], off slc
	s_waitcnt vmcnt(1)
	v_lshrrev_b32_e32 v7, 1, v0
	v_and_b32_e32 v6, 0x7070707, v0
	v_and_b32_e32 v7, 0x4040404, v7
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v56, v10, v11, v6
	v_perm_b32 v57, v12, v14, v6
	v_perm_b32 v56, v57, v56, v7
	v_perm_b32 v57, v13, v15, v6
	v_perm_b32 v6, v16, v17, v6
	v_perm_b32 v7, v6, v57, v7
	v_perm_b32 v6, v7, v56, s0
	v_perm_b32 v7, v7, v56, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[52:53], v[6:7], 0
	v_lshrrev_b32_e32 v7, 1, v1
	v_and_b32_e32 v6, 0x7070707, v1
	v_and_b32_e32 v7, 0x4040404, v7
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v52, v10, v11, v6
	v_perm_b32 v53, v12, v14, v6
	v_perm_b32 v52, v53, v52, v7
	v_perm_b32 v53, v13, v15, v6
	v_perm_b32 v6, v16, v17, v6
	v_perm_b32 v7, v6, v53, v7
	v_perm_b32 v6, v7, v52, s0
	v_perm_b32 v7, v7, v52, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[54:55], v[6:7], a[0:3]
	v_lshrrev_b32_e32 v7, 1, v2
	v_and_b32_e32 v6, 0x7070707, v2
	v_and_b32_e32 v7, 0x4040404, v7
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v52, v10, v11, v6
	v_perm_b32 v53, v12, v14, v6
	v_perm_b32 v52, v53, v52, v7
	v_perm_b32 v53, v13, v15, v6
	v_perm_b32 v6, v16, v17, v6
	v_perm_b32 v7, v6, v53, v7
	v_perm_b32 v6, v7, v52, s0
	v_perm_b32 v7, v7, v52, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[48:49], v[6:7], 0
	v_lshrrev_b32_e32 v7, 1, v3
	v_and_b32_e32 v6, 0x7070707, v3
	v_and_b32_e32 v7, 0x4040404, v7
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v48, v10, v11, v6
	v_perm_b32 v49, v12, v14, v6
	v_perm_b32 v48, v49, v48, v7
	v_perm_b32 v49, v13, v15, v6
	v_perm_b32 v6, v16, v17, v6
	v_perm_b32 v7, v6, v49, v7
	v_perm_b32 v6, v7, v48, s0
	v_perm_b32 v7, v7, v48, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[50:51], v[6:7], a[2:5]
	v_lshrrev_b32_e32 v6, 4, v0
	v_lshrrev_b32_e32 v0, 5, v0
	v_and_b32_e32 v6, 0x7070707, v6
	v_and_b32_e32 v0, 0x4040404, v0
	v_or_b32_e32 v0, 0x3020100, v0
	v_perm_b32 v7, v10, v11, v6
	v_perm_b32 v48, v12, v14, v6
	v_perm_b32 v7, v48, v7, v0
	v_perm_b32 v48, v13, v15, v6
	v_perm_b32 v6, v16, v17, v6
	v_perm_b32 v0, v6, v48, v0
	v_perm_b32 v6, v0, v7, s0
	v_perm_b32 v7, v0, v7, s1
	v_lshrrev_b32_e32 v0, 4, v1
	v_lshrrev_b32_e32 v1, 5, v1
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[44:45], v[6:7], 0
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v6, v10, v11, v0
	v_perm_b32 v7, v12, v14, v0
	v_perm_b32 v6, v7, v6, v1
	v_perm_b32 v7, v13, v15, v0
	v_perm_b32 v0, v16, v17, v0
	v_perm_b32 v1, v0, v7, v1
	v_perm_b32 v0, v1, v6, s0
	v_perm_b32 v1, v1, v6, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[46:47], v[0:1], a[4:7]
	v_lshrrev_b32_e32 v0, 4, v2
	v_lshrrev_b32_e32 v1, 5, v2
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v2, v10, v11, v0
	v_perm_b32 v6, v12, v14, v0
	v_perm_b32 v2, v6, v2, v1
	v_perm_b32 v6, v13, v15, v0
	v_perm_b32 v0, v16, v17, v0
	v_perm_b32 v1, v0, v6, v1
	v_perm_b32 v0, v1, v2, s0
	v_perm_b32 v1, v1, v2, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[6:9], v[40:41], v[0:1], 0
	v_lshrrev_b32_e32 v0, 4, v3
	v_lshrrev_b32_e32 v1, 5, v3
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v2, v10, v11, v0
	v_perm_b32 v3, v12, v14, v0
	v_perm_b32 v2, v3, v2, v1
	v_perm_b32 v3, v13, v15, v0
	v_perm_b32 v0, v16, v17, v0
	v_perm_b32 v1, v0, v3, v1
	v_perm_b32 v0, v1, v2, s0
	v_perm_b32 v1, v1, v2, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[6:9], v[42:43], v[0:1], a[6:9]
	v_accvgpr_read_b32 v0, a0
	v_accvgpr_read_b32 v1, a2
	v_add_f32_e32 v0, v0, v1
	v_accvgpr_read_b32 v1, a4
	s_nop 0
	v_accvgpr_read_b32 v2, a6
	v_add_f32_e32 v1, v1, v2
	v_add_f32_e32 v0, v0, v1
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v1, 1, v18
	s_waitcnt lgkmcnt(1)
	v_fma_mix_f32 v2, v0, v23, v72 op_sel_hi:[0,1,0]
	v_and_b32_e32 v0, 0x7070707, v18
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v10, v11, v0
	v_perm_b32 v6, v12, v14, v0
	v_perm_b32 v3, v6, v3, v1
	v_perm_b32 v6, v13, v15, v0
	v_perm_b32 v0, v16, v17, v0
	v_perm_b32 v1, v0, v6, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[36:37], v[0:1], 0
	v_lshrrev_b32_e32 v1, 1, v19
	v_and_b32_e32 v0, 0x7070707, v19
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v10, v11, v0
	v_perm_b32 v6, v12, v14, v0
	v_perm_b32 v3, v6, v3, v1
	v_perm_b32 v6, v13, v15, v0
	v_perm_b32 v0, v16, v17, v0
	v_perm_b32 v1, v0, v6, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[38:39], v[0:1], a[0:3]
	v_lshrrev_b32_e32 v1, 1, v20
	v_and_b32_e32 v0, 0x7070707, v20
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v10, v11, v0
	v_perm_b32 v6, v12, v14, v0
	v_perm_b32 v3, v6, v3, v1
	v_perm_b32 v6, v13, v15, v0
	v_perm_b32 v0, v16, v17, v0
	v_perm_b32 v1, v0, v6, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	v_accvgpr_read_b32 v7, a0
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[32:33], v[0:1], 0
	v_lshrrev_b32_e32 v1, 1, v21
	v_and_b32_e32 v0, 0x7070707, v21
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v10, v11, v0
	v_perm_b32 v6, v12, v14, v0
	v_perm_b32 v3, v6, v3, v1
	v_perm_b32 v6, v13, v15, v0
	v_perm_b32 v0, v16, v17, v0
	v_perm_b32 v1, v0, v6, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[2:5], v[34:35], v[0:1], a[2:5]
	v_lshrrev_b32_e32 v0, 4, v18
	v_lshrrev_b32_e32 v1, 5, v18
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v10, v11, v0
	v_perm_b32 v6, v12, v14, v0
	v_perm_b32 v3, v6, v3, v1
	v_perm_b32 v6, v13, v15, v0
	v_perm_b32 v0, v16, v17, v0
	v_perm_b32 v1, v0, v6, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[28:29], v[0:1], 0
	v_lshrrev_b32_e32 v0, 4, v19
	v_lshrrev_b32_e32 v1, 5, v19
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v10, v11, v0
	v_perm_b32 v6, v12, v14, v0
	v_perm_b32 v3, v6, v3, v1
	v_perm_b32 v6, v13, v15, v0
	v_perm_b32 v0, v16, v17, v0
	v_perm_b32 v1, v0, v6, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[4:7], v[30:31], v[0:1], a[4:7]
	v_lshrrev_b32_e32 v0, 4, v20
	v_lshrrev_b32_e32 v1, 5, v20
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v3, v10, v11, v0
	v_perm_b32 v6, v12, v14, v0
	v_perm_b32 v3, v6, v3, v1
	v_perm_b32 v6, v13, v15, v0
	v_perm_b32 v0, v16, v17, v0
	v_perm_b32 v1, v0, v6, v1
	v_perm_b32 v0, v1, v3, s0
	v_perm_b32 v1, v1, v3, s1
	v_accvgpr_read_b32 v6, a2
	v_accvgpr_read_b32 v3, a4
	v_mfma_f32_4x4x4bf16_1k a[6:9], v[24:25], v[0:1], 0
	v_lshrrev_b32_e32 v0, 4, v21
	v_lshrrev_b32_e32 v1, 5, v21
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v10, v10, v11, v0
	v_perm_b32 v11, v12, v14, v0
	v_perm_b32 v10, v11, v10, v1
	v_perm_b32 v11, v13, v15, v0
	v_perm_b32 v0, v16, v17, v0
	v_perm_b32 v1, v0, v11, v1
	v_perm_b32 v0, v1, v10, s0
	v_perm_b32 v1, v1, v10, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k a[0:3], v[26:27], v[0:1], a[6:9]
	v_add_f32_e32 v1, v7, v6
	s_nop 3
	v_accvgpr_read_b32 v0, a0
	v_add_f32_e32 v0, v3, v0
	v_add_f32_e32 v0, v1, v0
	s_waitcnt lgkmcnt(0)
	v_fma_mix_f32 v0, v0, v92, v22 op_sel_hi:[0,1,0]
	v_add_f32_e32 v0, v2, v0
	ds_swizzle_b32 v1, v0 offset:swizzle(SWAP,16)
	s_waitcnt lgkmcnt(0)
	v_add_f32_e32 v1, v0, v1
	v_xor_b32_e32 v0, 0x80, v9
	ds_bpermute_b32 v2, v0, v1
	v_or_b32_e32 v0, v4, v5
	v_cmp_gt_i32_e64 s[0:1], s8, v0
	s_and_b64 s[0:1], vcc, s[0:1]
	s_and_saveexec_b64 s[6:7], s[0:1]
	s_cbranch_execz .LBB1_11
; %bb.6:
	s_load_dwordx2 s[0:1], s[4:5], 0x18
	s_waitcnt lgkmcnt(0)
	v_add_f32_e32 v1, v1, v2
	s_mov_b32 s3, 0x7f800000
	v_and_b32_e32 v2, 0x7f800000, v1
	v_cmp_ne_u32_e32 vcc, s3, v2
                                        ; implicit-def: $vgpr2
	s_and_saveexec_b64 s[4:5], vcc
	s_xor_b64 s[4:5], exec, s[4:5]
; %bb.7:
	v_bfe_u32 v2, v1, 16, 1
	s_movk_i32 s3, 0x7fff
	v_add3_u32 v2, v1, v2, s3
                                        ; implicit-def: $vgpr1
; %bb.8:
	s_andn2_saveexec_b64 s[4:5], s[4:5]
; %bb.9:
	v_mov_b32_e32 v2, 0
	v_or_b32_e32 v3, 0x10000, v1
	v_cmp_eq_u32_sdwa vcc, v1, v2 src0_sel:WORD_0 src1_sel:DWORD
	v_cndmask_b32_e32 v2, v3, v1, vcc
; %bb.10:
	s_or_b64 exec, exec, s[4:5]
	s_mul_hi_i32 s3, s8, s2
	s_mul_i32 s2, s8, s2
	s_lshl_b64 s[2:3], s[2:3], 1
	v_ashrrev_i32_e32 v1, 31, v0
	s_add_u32 s0, s0, s2
	s_addc_u32 s1, s1, s3
	v_lshlrev_b64 v[0:1], 1, v[0:1]
	v_mov_b32_e32 v3, s1
	v_add_co_u32_e32 v0, vcc, s0, v0
	v_addc_co_u32_e32 v1, vcc, v3, v1, vcc
	global_store_short_d16_hi v[0:1], v2, off glc
.LBB1_11:
	s_endpgm
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel q505_ED2sw
		.amdhsa_group_segment_fixed_size 3840
		.amdhsa_private_segment_fixed_size 0
		.amdhsa_kernarg_size 60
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
		.amdhsa_system_sgpr_workgroup_id_z 1
		.amdhsa_system_sgpr_workgroup_info 0
		.amdhsa_system_vgpr_workitem_id 0
		.amdhsa_next_free_vgpr 126
		.amdhsa_next_free_sgpr 18
		.amdhsa_accum_offset 116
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
.Lfunc_end1:
	.size	q505_ED2sw, .Lfunc_end1-q505_ED2sw
                                        ; -- End function
	.set q505_ED2sw.num_vgpr, 114
	.set q505_ED2sw.num_agpr, 10
	.set q505_ED2sw.numbered_sgpr, 18
	.set q505_ED2sw.num_named_barrier, 0
	.set q505_ED2sw.private_seg_size, 0
	.set q505_ED2sw.uses_vcc, 1
	.set q505_ED2sw.uses_flat_scratch, 0
	.set q505_ED2sw.has_dyn_sized_stack, 0
	.set q505_ED2sw.has_recursion, 0
	.set q505_ED2sw.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 5904
; TotalNumSgprs: 22
; NumVgprs: 114
; NumAgprs: 10
; TotalNumVgprs: 126
; ScratchSize: 0
; MemoryBound: 0
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 3840 bytes/workgroup (compile time only)
; SGPRBlocks: 2
; VGPRBlocks: 15
; NumSGPRsForWavesPerEU: 22
; NumVGPRsForWavesPerEU: 126
; AccumOffset: 116
; Occupancy: 4
; WaveLimiterHint : 1
; COMPUTE_PGM_RSRC2:SCRATCH_EN: 0
; COMPUTE_PGM_RSRC2:USER_SGPR: 6
; COMPUTE_PGM_RSRC2:TRAP_HANDLER: 0
; COMPUTE_PGM_RSRC2:TGID_X_EN: 1
; COMPUTE_PGM_RSRC2:TGID_Y_EN: 0
; COMPUTE_PGM_RSRC2:TGID_Z_EN: 1
; COMPUTE_PGM_RSRC2:TIDIG_COMP_CNT: 0
; COMPUTE_PGM_RSRC3_GFX90A:ACCUM_OFFSET: 28
; COMPUTE_PGM_RSRC3_GFX90A:TG_SPLIT: 0
	.text
	.protected	q505_EDc                ; -- Begin function q505_EDc
	.globl	q505_EDc
	.p2align	8
	.type	q505_EDc,@function
q505_EDc:                               ; @q505_EDc
; %bb.0:
	s_load_dwordx2 s[0:1], s[4:5], 0x20
	s_load_dwordx4 s[8:11], s[4:5], 0x30
	s_mov_b32 s2, s7
	s_ashr_i32 s3, s7, 31
	s_lshl_b64 s[12:13], s[2:3], 2
	s_waitcnt lgkmcnt(0)
	s_add_u32 s0, s0, s12
	s_addc_u32 s1, s1, s13
	s_load_dword s3, s[0:1], 0x0
	s_waitcnt lgkmcnt(0)
	s_cmp_lt_i32 s3, 0
	s_cselect_b64 s[0:1], -1, 0
	s_cmp_ge_i32 s3, s9
	s_cselect_b64 s[12:13], -1, 0
	s_or_b64 s[0:1], s[0:1], s[12:13]
	s_and_b64 vcc, exec, s[0:1]
	s_cbranch_vccnz .LBB2_11
; %bb.1:
	s_load_dwordx2 s[0:1], s[4:5], 0x0
	s_movk_i32 s7, 0x50
	v_cmp_gt_u32_e32 vcc, s7, v0
	s_and_saveexec_b64 s[12:13], vcc
	s_cbranch_execz .LBB2_3
; %bb.2:
	s_load_dwordx2 s[14:15], s[4:5], 0x10
	s_mul_i32 s9, s2, 0x500
	s_mul_hi_i32 s7, s2, 0x500
	v_lshlrev_b32_e32 v1, 4, v0
	s_waitcnt lgkmcnt(0)
	s_add_u32 s14, s14, s9
	s_addc_u32 s15, s15, s7
	global_load_dwordx4 v[2:5], v1, s[14:15]
	s_waitcnt vmcnt(0)
	ds_write_b128 v1, v[2:5]
.LBB2_3:
	s_or_b64 exec, exec, s[12:13]
	s_movk_i32 s7, 0x80
	v_cmp_gt_u32_e32 vcc, s7, v0
	s_ashr_i32 s9, s8, 31
	s_and_saveexec_b64 s[12:13], vcc
	s_cbranch_execz .LBB2_5
; %bb.4:
	s_load_dwordx2 s[14:15], s[4:5], 0x8
	s_mul_i32 s7, s9, s3
	s_mul_hi_u32 s11, s8, s3
	s_add_i32 s7, s11, s7
	s_mul_i32 s11, s8, s3
	s_mul_i32 s7, s7, 40
	s_mul_hi_u32 s16, s11, 40
	s_add_i32 s16, s16, s7
	s_mul_i32 s11, s11, 40
	s_waitcnt lgkmcnt(0)
	s_add_u32 s11, s14, s11
	s_addc_u32 s16, s15, s16
	s_ashr_i32 s7, s6, 31
	s_lshl_b64 s[14:15], s[6:7], 7
	s_add_u32 s7, s11, s14
	v_and_b32_e32 v1, 31, v0
	s_addc_u32 s11, s16, s15
	v_lshlrev_b32_e32 v1, 2, v1
	s_lshr_b64 s[14:15], s[8:9], 1
	v_mov_b32_e32 v2, s11
	v_add_co_u32_e32 v12, vcc, s7, v1
	v_lshrrev_b32_e32 v14, 5, v0
	v_addc_co_u32_e32 v13, vcc, 0, v2, vcc
	v_mad_u64_u32 v[2:3], s[16:17], s14, v14, 0
	v_mov_b32_e32 v4, v3
	s_lshr_b32 s7, s9, 1
	v_mad_u64_u32 v[4:5], s[16:17], s7, v14, v[4:5]
	v_or_b32_e32 v15, 4, v14
	v_mov_b32_e32 v3, v4
	v_mad_u64_u32 v[4:5], s[16:17], s14, v15, 0
	v_mov_b32_e32 v6, v5
	v_mad_u64_u32 v[6:7], s[16:17], s7, v15, v[6:7]
	v_or_b32_e32 v16, 8, v14
	v_mov_b32_e32 v5, v6
	v_mad_u64_u32 v[6:7], s[16:17], s14, v16, 0
	v_lshlrev_b64 v[2:3], 2, v[2:3]
	v_mov_b32_e32 v8, v7
	v_add_co_u32_e32 v2, vcc, v12, v2
	v_mad_u64_u32 v[8:9], s[16:17], s7, v16, v[8:9]
	v_or_b32_e32 v17, 12, v14
	v_addc_co_u32_e32 v3, vcc, v13, v3, vcc
	v_lshlrev_b64 v[4:5], 2, v[4:5]
	v_mov_b32_e32 v7, v8
	v_mad_u64_u32 v[8:9], s[16:17], s14, v17, 0
	v_add_co_u32_e32 v4, vcc, v12, v4
	v_mov_b32_e32 v10, v9
	v_addc_co_u32_e32 v5, vcc, v13, v5, vcc
	v_lshlrev_b64 v[6:7], 2, v[6:7]
	v_mad_u64_u32 v[10:11], s[16:17], s7, v17, v[10:11]
	v_add_co_u32_e32 v6, vcc, v12, v6
	v_mov_b32_e32 v9, v10
	v_addc_co_u32_e32 v7, vcc, v13, v7, vcc
	v_lshlrev_b64 v[8:9], 2, v[8:9]
	v_add_co_u32_e32 v8, vcc, v12, v8
	v_addc_co_u32_e32 v9, vcc, v13, v9, vcc
	global_load_dword v10, v[2:3], off
	global_load_dword v11, v[4:5], off
	global_load_dword v18, v[6:7], off
	global_load_dword v19, v[8:9], off
	v_or_b32_e32 v6, 16, v14
	v_mad_u64_u32 v[2:3], s[14:15], s14, v6, 0
	v_mov_b32_e32 v4, v3
	v_mad_u64_u32 v[4:5], s[14:15], s7, v6, v[4:5]
	v_mov_b32_e32 v3, v4
	v_lshlrev_b64 v[2:3], 2, v[2:3]
	v_add_co_u32_e32 v2, vcc, v12, v2
	v_addc_co_u32_e32 v3, vcc, v13, v3, vcc
	global_load_dword v2, v[2:3], off
	v_lshl_or_b32 v3, v14, 7, v1
	v_lshl_or_b32 v4, v15, 7, v1
	v_lshl_or_b32 v5, v16, 7, v1
	v_lshl_or_b32 v7, v17, 7, v1
	v_lshl_or_b32 v1, v6, 7, v1
	s_waitcnt vmcnt(4)
	ds_write_b32 v3, v10 offset:1280
	s_waitcnt vmcnt(3)
	ds_write_b32 v4, v11 offset:1280
	s_waitcnt vmcnt(2)
	ds_write_b32 v5, v18 offset:1280
	s_waitcnt vmcnt(1)
	ds_write_b32 v7, v19 offset:1280
	s_waitcnt vmcnt(0)
	ds_write_b32 v1, v2 offset:1280
.LBB2_5:
	s_or_b64 exec, exec, s[12:13]
	v_lshrrev_b32_e32 v1, 2, v0
	v_and_b32_e32 v53, 48, v1
	v_lshl_or_b32 v40, s6, 6, v53
	v_ashrrev_i32_e32 v41, 31, v40
	v_mov_b32_e32 v1, s8
	v_mad_u64_u32 v[2:3], s[6:7], s3, v1, v[40:41]
	s_mul_i32 s3, s3, s9
	v_add_u32_e32 v1, s3, v3
	s_movk_i32 s3, 0x140
	s_waitcnt lgkmcnt(0)
	v_pk_mov_b32 v[4:5], s[0:1], s[0:1] op_sel:[0,1]
	v_and_b32_e32 v44, 63, v0
	v_mad_u64_u32 v[2:3], s[0:1], v2, s3, v[4:5]
	v_lshlrev_b32_e32 v6, 4, v44
	v_mov_b32_e32 v4, v3
	v_mad_u64_u32 v[4:5], s[0:1], v1, s3, v[4:5]
	v_add_co_u32_e32 v42, vcc, v2, v6
	v_addc_co_u32_e32 v43, vcc, 0, v4, vcc
	s_barrier
	global_load_dwordx4 v[6:9], v[42:43], off
	v_lshlrev_b32_e32 v41, 2, v44
	v_and_b32_e32 v1, 0xc0, v41
	ds_read_b128 v[30:33], v1
	ds_read_b128 v[26:29], v1 offset:16
	ds_read_b128 v[10:13], v1 offset:32
	ds_read_b128 v[22:25], v1 offset:48
	ds_read_b128 v[18:21], v1 offset:256
	ds_read_b128 v[2:5], v1 offset:272
	global_load_dwordx4 v[14:17], v[42:43], off offset:1024
	s_or_b32 s3, s10, 0x20b00c44
	s_or_b32 s6, s10, 0x82a6d0fe
	s_or_b32 s7, s10, 0xe2b28a54
	s_or_b32 s9, s10, 0x18c85080
	s_or_b32 s11, s10, 0xc1c1c2c2
	s_or_b32 s12, s10, 0xc2c2c2c2
	s_or_b32 s13, s10, 0x42424242
	s_or_b32 s10, s10, 0x4241413f
	;;#ASMSTART
	v_mov_b32 v45, s3
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v46, s6
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v47, s7
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v49, s9
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v48, s11
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v50, s12
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v51, s13
	;;#ASMEND
	;;#ASMSTART
	v_mov_b32 v52, s10
	;;#ASMEND
	s_mov_b32 s0, 0x5010400
	s_mov_b32 s1, 0x7030602
	s_movk_i32 s3, 0x1000
	s_waitcnt vmcnt(1)
	v_lshrrev_b32_e32 v35, 1, v6
	v_and_b32_e32 v34, 0x7070707, v6
	v_lshrrev_b32_e32 v37, 1, v7
	v_and_b32_e32 v35, 0x4040404, v35
	v_and_b32_e32 v36, 0x7070707, v7
	v_lshrrev_b32_e32 v39, 1, v8
	v_perm_b32 v56, v45, v46, v34
	v_perm_b32 v57, v47, v49, v34
	v_perm_b32 v58, v48, v50, v34
	v_perm_b32 v34, v51, v52, v34
	v_and_b32_e32 v37, 0x4040404, v37
	v_or_b32_e32 v35, 0x3020100, v35
	v_and_b32_e32 v38, 0x7070707, v8
	v_perm_b32 v56, v57, v56, v35
	v_perm_b32 v57, v45, v46, v36
	v_perm_b32 v35, v34, v58, v35
	v_perm_b32 v34, v47, v49, v36
	v_perm_b32 v58, v48, v50, v36
	v_perm_b32 v36, v51, v52, v36
	v_and_b32_e32 v39, 0x4040404, v39
	v_or_b32_e32 v37, 0x3020100, v37
	v_perm_b32 v57, v34, v57, v37
	v_perm_b32 v34, v45, v46, v38
	v_perm_b32 v36, v36, v58, v37
	v_perm_b32 v37, v47, v49, v38
	v_or_b32_e32 v39, 0x3020100, v39
	v_perm_b32 v58, v48, v50, v38
	v_perm_b32 v38, v51, v52, v38
	v_perm_b32 v59, v37, v34, v39
	v_perm_b32 v34, v35, v56, s0
	v_perm_b32 v35, v35, v56, s1
	v_perm_b32 v58, v38, v58, v39
	v_perm_b32 v38, v36, v57, s0
	v_perm_b32 v39, v36, v57, s1
	s_waitcnt lgkmcnt(5)
	v_mfma_f32_4x4x4bf16_1k v[34:37], v[30:31], v[34:35], 0
	v_lshrrev_b32_e32 v55, 1, v9
	v_mfma_f32_4x4x4bf16_1k v[30:33], v[32:33], v[38:39], v[34:37]
	v_and_b32_e32 v54, 0x7070707, v9
	v_and_b32_e32 v55, 0x4040404, v55
	v_perm_b32 v60, v45, v46, v54
	v_or_b32_e32 v55, 0x3020100, v55
	s_nop 0
	v_perm_b32 v32, v58, v59, s0
	v_perm_b32 v33, v58, v59, s1
	v_perm_b32 v31, v51, v52, v54
	s_waitcnt lgkmcnt(4)
	v_mfma_f32_4x4x4bf16_1k v[32:35], v[26:27], v[32:33], 0
	v_perm_b32 v26, v47, v49, v54
	v_perm_b32 v27, v26, v60, v55
	v_perm_b32 v26, v48, v50, v54
	v_perm_b32 v31, v31, v26, v55
	v_perm_b32 v26, v31, v27, s0
	v_perm_b32 v27, v31, v27, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[26:29], v[28:29], v[26:27], v[32:35]
	s_nop 4
	v_lshrrev_b32_e32 v27, 4, v6
	v_lshrrev_b32_e32 v6, 5, v6
	v_and_b32_e32 v27, 0x7070707, v27
	v_and_b32_e32 v6, 0x4040404, v6
	v_or_b32_e32 v6, 0x3020100, v6
	v_perm_b32 v28, v45, v46, v27
	v_perm_b32 v29, v47, v49, v27
	v_perm_b32 v29, v29, v28, v6
	v_perm_b32 v28, v48, v50, v27
	v_perm_b32 v27, v51, v52, v27
	v_perm_b32 v6, v27, v28, v6
	v_perm_b32 v28, v6, v29, s0
	v_perm_b32 v29, v6, v29, s1
	v_lshrrev_b32_e32 v6, 4, v7
	v_lshrrev_b32_e32 v7, 5, v7
	v_and_b32_e32 v6, 0x7070707, v6
	v_and_b32_e32 v7, 0x4040404, v7
	s_waitcnt lgkmcnt(3)
	v_mfma_f32_4x4x4bf16_1k v[32:35], v[10:11], v[28:29], 0
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v10, v45, v46, v6
	v_perm_b32 v11, v47, v49, v6
	v_perm_b32 v10, v11, v10, v7
	v_perm_b32 v11, v48, v50, v6
	v_perm_b32 v6, v51, v52, v6
	v_perm_b32 v7, v6, v11, v7
	v_perm_b32 v6, v7, v10, s0
	v_perm_b32 v7, v7, v10, s1
	v_add_f32_e32 v54, v30, v26
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[56:59], v[12:13], v[6:7], v[32:35]
	v_lshrrev_b32_e32 v6, 4, v8
	v_lshrrev_b32_e32 v7, 5, v8
	v_and_b32_e32 v6, 0x7070707, v6
	v_and_b32_e32 v7, 0x4040404, v7
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v8, v45, v46, v6
	v_perm_b32 v10, v47, v49, v6
	v_perm_b32 v8, v10, v8, v7
	v_perm_b32 v10, v48, v50, v6
	v_perm_b32 v6, v51, v52, v6
	v_perm_b32 v7, v6, v10, v7
	v_perm_b32 v6, v7, v8, s0
	v_perm_b32 v7, v7, v8, s1
	v_lshrrev_b32_e32 v8, 4, v9
	v_lshrrev_b32_e32 v9, 5, v9
	v_and_b32_e32 v8, 0x7070707, v8
	v_and_b32_e32 v9, 0x4040404, v9
	v_or_b32_e32 v9, 0x3020100, v9
	v_perm_b32 v10, v45, v46, v8
	v_perm_b32 v11, v47, v49, v8
	v_perm_b32 v10, v11, v10, v9
	v_perm_b32 v11, v48, v50, v8
	v_perm_b32 v8, v51, v52, v8
	v_perm_b32 v8, v8, v11, v9
	s_waitcnt lgkmcnt(2)
	v_mfma_f32_4x4x4bf16_1k v[58:61], v[22:23], v[6:7], 0
	v_perm_b32 v28, v8, v10, s0
	v_perm_b32 v29, v8, v10, s1
	ds_read_b128 v[36:39], v1 offset:288
	ds_read_b128 v[32:35], v1 offset:304
	v_mfma_f32_4x4x4bf16_1k v[22:25], v[24:25], v[28:29], v[58:61]
	ds_read_b128 v[10:13], v1 offset:512
	ds_read_b128 v[6:9], v1 offset:528
	global_load_dwordx4 v[28:31], v[42:43], off offset:2048
	s_waitcnt vmcnt(1)
	s_nop 0
	v_lshrrev_b32_e32 v23, 1, v14
	v_add_f32_e32 v55, v56, v22
	v_and_b32_e32 v22, 0x7070707, v14
	v_and_b32_e32 v23, 0x4040404, v23
	v_or_b32_e32 v23, 0x3020100, v23
	v_perm_b32 v24, v45, v46, v22
	v_perm_b32 v25, v47, v49, v22
	v_perm_b32 v24, v25, v24, v23
	v_perm_b32 v25, v48, v50, v22
	v_perm_b32 v22, v51, v52, v22
	v_perm_b32 v23, v22, v25, v23
	v_perm_b32 v22, v23, v24, s0
	v_perm_b32 v23, v23, v24, s1
	s_waitcnt lgkmcnt(5)
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[22:25], v[18:19], v[22:23], 0
	v_lshrrev_b32_e32 v19, 1, v15
	v_and_b32_e32 v18, 0x7070707, v15
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v26, v45, v46, v18
	v_perm_b32 v27, v47, v49, v18
	v_perm_b32 v26, v27, v26, v19
	v_perm_b32 v27, v48, v50, v18
	v_perm_b32 v18, v51, v52, v18
	v_perm_b32 v19, v18, v27, v19
	v_perm_b32 v18, v19, v26, s0
	v_perm_b32 v19, v19, v26, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[18:21], v[20:21], v[18:19], v[22:25]
	s_nop 4
	v_lshrrev_b32_e32 v20, 1, v16
	v_and_b32_e32 v19, 0x7070707, v16
	v_and_b32_e32 v20, 0x4040404, v20
	v_or_b32_e32 v20, 0x3020100, v20
	v_perm_b32 v21, v45, v46, v19
	v_perm_b32 v22, v47, v49, v19
	v_perm_b32 v21, v22, v21, v20
	v_perm_b32 v22, v48, v50, v19
	v_perm_b32 v19, v51, v52, v19
	v_perm_b32 v19, v19, v22, v20
	v_perm_b32 v20, v19, v21, s0
	v_perm_b32 v21, v19, v21, s1
	s_waitcnt lgkmcnt(4)
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[20:23], v[2:3], v[20:21], 0
	v_lshrrev_b32_e32 v3, 1, v17
	v_and_b32_e32 v2, 0x7070707, v17
	v_and_b32_e32 v3, 0x4040404, v3
	v_or_b32_e32 v3, 0x3020100, v3
	v_perm_b32 v19, v45, v46, v2
	v_perm_b32 v24, v47, v49, v2
	v_perm_b32 v19, v24, v19, v3
	v_perm_b32 v24, v48, v50, v2
	v_perm_b32 v2, v51, v52, v2
	v_perm_b32 v3, v2, v24, v3
	v_perm_b32 v2, v3, v19, s0
	v_perm_b32 v3, v3, v19, s1
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v19, 1, v28
	v_mfma_f32_4x4x4bf16_1k v[2:5], v[4:5], v[2:3], v[20:23]
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	s_nop 2
	v_lshrrev_b32_e32 v3, 4, v14
	v_lshrrev_b32_e32 v4, 5, v14
	v_and_b32_e32 v3, 0x7070707, v3
	v_and_b32_e32 v4, 0x4040404, v4
	v_or_b32_e32 v4, 0x3020100, v4
	v_perm_b32 v5, v45, v46, v3
	v_perm_b32 v14, v47, v49, v3
	v_perm_b32 v5, v14, v5, v4
	v_perm_b32 v14, v48, v50, v3
	v_perm_b32 v3, v51, v52, v3
	v_perm_b32 v3, v3, v14, v4
	v_perm_b32 v4, v3, v5, s0
	v_perm_b32 v5, v3, v5, s1
	v_lshrrev_b32_e32 v3, 4, v15
	v_and_b32_e32 v3, 0x7070707, v3
	s_waitcnt lgkmcnt(3)
	v_mfma_f32_4x4x4bf16_1k v[20:23], v[36:37], v[4:5], 0
	v_lshrrev_b32_e32 v4, 5, v15
	v_and_b32_e32 v4, 0x4040404, v4
	v_or_b32_e32 v4, 0x3020100, v4
	v_perm_b32 v5, v45, v46, v3
	v_perm_b32 v14, v47, v49, v3
	v_perm_b32 v5, v14, v5, v4
	v_perm_b32 v14, v48, v50, v3
	v_perm_b32 v3, v51, v52, v3
	v_perm_b32 v3, v3, v14, v4
	v_perm_b32 v4, v3, v5, s0
	v_perm_b32 v5, v3, v5, s1
	v_lshrrev_b32_e32 v3, 4, v16
	v_and_b32_e32 v3, 0x7070707, v3
	v_mfma_f32_4x4x4bf16_1k v[20:23], v[38:39], v[4:5], v[20:23]
	v_lshrrev_b32_e32 v4, 5, v16
	v_and_b32_e32 v4, 0x4040404, v4
	v_or_b32_e32 v4, 0x3020100, v4
	v_perm_b32 v5, v45, v46, v3
	v_perm_b32 v14, v47, v49, v3
	v_perm_b32 v5, v14, v5, v4
	v_perm_b32 v14, v48, v50, v3
	v_perm_b32 v3, v51, v52, v3
	v_perm_b32 v3, v3, v14, v4
	v_perm_b32 v4, v3, v5, s0
	v_perm_b32 v5, v3, v5, s1
	v_lshrrev_b32_e32 v3, 4, v17
	v_and_b32_e32 v3, 0x7070707, v3
	s_waitcnt lgkmcnt(2)
	v_mfma_f32_4x4x4bf16_1k v[22:25], v[32:33], v[4:5], 0
	v_lshrrev_b32_e32 v4, 5, v17
	v_and_b32_e32 v4, 0x4040404, v4
	v_or_b32_e32 v4, 0x3020100, v4
	v_perm_b32 v5, v45, v46, v3
	v_perm_b32 v14, v47, v49, v3
	v_perm_b32 v5, v14, v5, v4
	v_perm_b32 v14, v48, v50, v3
	v_perm_b32 v3, v51, v52, v3
	v_perm_b32 v3, v3, v14, v4
	v_perm_b32 v4, v3, v5, s0
	v_perm_b32 v5, v3, v5, s1
	v_add_f32_e32 v32, v18, v2
	v_and_b32_e32 v18, 0x7070707, v28
	v_mfma_f32_4x4x4bf16_1k v[22:25], v[34:35], v[4:5], v[22:25]
	s_nop 4
	ds_read_b128 v[24:27], v1 offset:544
	ds_read_b128 v[14:17], v1 offset:560
	global_load_dwordx4 v[2:5], v[42:43], off offset:3072
	v_add_f32_e32 v33, v20, v22
	v_perm_b32 v20, v45, v46, v18
	v_perm_b32 v21, v47, v49, v18
	v_perm_b32 v20, v21, v20, v19
	v_perm_b32 v21, v48, v50, v18
	v_perm_b32 v18, v51, v52, v18
	v_perm_b32 v19, v18, v21, v19
	v_perm_b32 v18, v19, v20, s0
	v_perm_b32 v19, v19, v20, s1
	v_add_f32_e32 v59, v32, v33
	s_waitcnt lgkmcnt(3)
	v_mfma_f32_4x4x4bf16_1k v[18:21], v[10:11], v[18:19], 0
	v_lshrrev_b32_e32 v11, 1, v29
	v_and_b32_e32 v10, 0x7070707, v29
	v_and_b32_e32 v11, 0x4040404, v11
	v_or_b32_e32 v11, 0x3020100, v11
	v_perm_b32 v22, v45, v46, v10
	v_perm_b32 v23, v47, v49, v10
	v_perm_b32 v22, v23, v22, v11
	v_perm_b32 v23, v48, v50, v10
	v_perm_b32 v10, v51, v52, v10
	v_perm_b32 v11, v10, v23, v11
	v_perm_b32 v10, v11, v22, s0
	v_perm_b32 v11, v11, v22, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[18:21], v[12:13], v[10:11], v[18:21]
	v_lshrrev_b32_e32 v11, 1, v30
	v_and_b32_e32 v10, 0x7070707, v30
	v_and_b32_e32 v11, 0x4040404, v11
	v_or_b32_e32 v11, 0x3020100, v11
	v_perm_b32 v12, v45, v46, v10
	v_perm_b32 v13, v47, v49, v10
	v_perm_b32 v12, v13, v12, v11
	v_perm_b32 v13, v48, v50, v10
	v_perm_b32 v10, v51, v52, v10
	v_perm_b32 v11, v10, v13, v11
	v_perm_b32 v10, v11, v12, s0
	v_perm_b32 v11, v11, v12, s1
	s_waitcnt lgkmcnt(2)
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[10:13], v[6:7], v[10:11], 0
	v_lshrrev_b32_e32 v7, 1, v31
	v_and_b32_e32 v6, 0x7070707, v31
	v_and_b32_e32 v7, 0x4040404, v7
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v19, v45, v46, v6
	v_perm_b32 v20, v47, v49, v6
	v_perm_b32 v19, v20, v19, v7
	v_perm_b32 v20, v48, v50, v6
	v_perm_b32 v6, v51, v52, v6
	v_perm_b32 v7, v6, v20, v7
	v_perm_b32 v6, v7, v19, s0
	v_perm_b32 v7, v7, v19, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[20:23], v[8:9], v[6:7], v[10:13]
	v_lshrrev_b32_e32 v6, 4, v28
	v_lshrrev_b32_e32 v7, 5, v28
	v_and_b32_e32 v6, 0x7070707, v6
	v_and_b32_e32 v7, 0x4040404, v7
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v8, v45, v46, v6
	v_perm_b32 v9, v47, v49, v6
	v_lshrrev_b32_e32 v10, 4, v29
	v_lshrrev_b32_e32 v11, 5, v29
	v_perm_b32 v8, v9, v8, v7
	v_perm_b32 v9, v48, v50, v6
	v_perm_b32 v6, v51, v52, v6
	v_and_b32_e32 v10, 0x7070707, v10
	v_and_b32_e32 v11, 0x4040404, v11
	v_perm_b32 v7, v6, v9, v7
	v_or_b32_e32 v11, 0x3020100, v11
	v_perm_b32 v12, v45, v46, v10
	v_perm_b32 v13, v47, v49, v10
	v_perm_b32 v6, v7, v8, s0
	v_perm_b32 v7, v7, v8, s1
	v_perm_b32 v12, v13, v12, v11
	v_perm_b32 v13, v48, v50, v10
	v_perm_b32 v10, v51, v52, v10
	s_waitcnt lgkmcnt(1)
	v_mfma_f32_4x4x4bf16_1k v[6:9], v[24:25], v[6:7], 0
	v_perm_b32 v10, v10, v13, v11
	v_perm_b32 v28, v10, v12, s0
	v_perm_b32 v29, v10, v12, s1
	ds_read_b128 v[22:25], v1 offset:768
	ds_read_b128 v[10:13], v1 offset:784
	v_mfma_f32_4x4x4bf16_1k v[26:29], v[26:27], v[28:29], v[6:9]
	s_nop 0
	v_lshrrev_b32_e32 v6, 4, v30
	v_lshrrev_b32_e32 v7, 5, v30
	v_and_b32_e32 v6, 0x7070707, v6
	v_and_b32_e32 v7, 0x4040404, v7
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v8, v45, v46, v6
	v_perm_b32 v9, v47, v49, v6
	v_perm_b32 v8, v9, v8, v7
	v_perm_b32 v9, v48, v50, v6
	v_perm_b32 v6, v51, v52, v6
	v_perm_b32 v7, v6, v9, v7
	v_perm_b32 v6, v7, v8, s0
	v_perm_b32 v7, v7, v8, s1
	v_and_b32_e32 v27, 15, v0
	v_lshlrev_b32_e32 v0, 1, v53
	s_waitcnt lgkmcnt(2)
	v_mfma_f32_4x4x4bf16_1k v[6:9], v[14:15], v[6:7], 0
	v_lshrrev_b32_e32 v14, 4, v31
	v_lshrrev_b32_e32 v15, 5, v31
	v_and_b32_e32 v14, 0x7070707, v14
	v_and_b32_e32 v15, 0x4040404, v15
	v_or_b32_e32 v15, 0x3020100, v15
	v_perm_b32 v19, v45, v46, v14
	v_perm_b32 v21, v47, v49, v14
	v_perm_b32 v19, v21, v19, v15
	v_perm_b32 v21, v48, v50, v14
	v_perm_b32 v14, v51, v52, v14
	v_perm_b32 v15, v14, v21, v15
	v_perm_b32 v14, v15, v19, s0
	v_perm_b32 v15, v15, v19, s1
	v_add3_u32 v0, v1, v1, v0
	v_lshl_or_b32 v0, v27, 1, v0
	v_mfma_f32_4x4x4bf16_1k v[28:31], v[16:17], v[14:15], v[6:9]
	ds_read_b128 v[14:17], v1 offset:800
	ds_read_b128 v[6:9], v1 offset:816
	v_add_f32_e32 v19, v54, v55
	ds_read_u16 v21, v0 offset:1280
	s_nop 0
	ds_read_u16 v29, v0 offset:1792
	ds_read_u16 v30, v0 offset:2304
	ds_read_u16 v31, v0 offset:2816
	ds_read_u16 v53, v0 offset:3328
	s_waitcnt lgkmcnt(4)
	v_fma_mix_f32 v58, v19, v21, 0 op_sel_hi:[0,1,0]
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v19, 1, v2
	v_add_f32_e32 v0, v18, v20
	v_and_b32_e32 v18, 0x7070707, v2
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v20, v45, v46, v18
	v_perm_b32 v21, v47, v49, v18
	v_perm_b32 v20, v21, v20, v19
	v_perm_b32 v21, v48, v50, v18
	v_perm_b32 v18, v51, v52, v18
	v_perm_b32 v19, v18, v21, v19
	v_perm_b32 v18, v19, v20, s0
	v_perm_b32 v19, v19, v20, s1
	v_add_f32_e32 v26, v26, v28
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[18:21], v[22:23], v[18:19], 0
	v_lshrrev_b32_e32 v23, 1, v3
	v_and_b32_e32 v22, 0x7070707, v3
	v_and_b32_e32 v23, 0x4040404, v23
	v_or_b32_e32 v23, 0x3020100, v23
	v_perm_b32 v28, v45, v46, v22
	v_perm_b32 v32, v47, v49, v22
	v_perm_b32 v28, v32, v28, v23
	v_perm_b32 v32, v48, v50, v22
	v_perm_b32 v22, v51, v52, v22
	v_perm_b32 v23, v22, v32, v23
	v_perm_b32 v22, v23, v28, s0
	v_perm_b32 v23, v23, v28, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[22:25], v[24:25], v[22:23], v[18:21]
	s_nop 0
	v_lshrrev_b32_e32 v19, 1, v4
	v_and_b32_e32 v18, 0x7070707, v4
	v_and_b32_e32 v19, 0x4040404, v19
	v_or_b32_e32 v19, 0x3020100, v19
	v_perm_b32 v20, v45, v46, v18
	v_perm_b32 v21, v47, v49, v18
	v_perm_b32 v20, v21, v20, v19
	v_perm_b32 v21, v48, v50, v18
	v_perm_b32 v18, v51, v52, v18
	v_perm_b32 v19, v18, v21, v19
	v_perm_b32 v18, v19, v20, s0
	v_perm_b32 v19, v19, v20, s1
	v_and_b32_e32 v23, 0x7070707, v5
	v_perm_b32 v24, v47, v49, v23
	v_mfma_f32_4x4x4bf16_1k v[32:35], v[10:11], v[18:19], 0
	v_add_co_u32_e32 v10, vcc, s3, v42
	v_addc_co_u32_e32 v11, vcc, 0, v43, vcc
	global_load_dwordx4 v[18:21], v[10:11], off
	v_lshrrev_b32_e32 v10, 1, v5
	v_and_b32_e32 v10, 0x4040404, v10
	v_or_b32_e32 v10, 0x3020100, v10
	v_perm_b32 v11, v45, v46, v23
	v_perm_b32 v11, v24, v11, v10
	v_perm_b32 v24, v48, v50, v23
	v_perm_b32 v23, v51, v52, v23
	v_perm_b32 v23, v23, v24, v10
	v_perm_b32 v10, v23, v11, s0
	v_perm_b32 v11, v23, v11, s1
	v_lshrrev_b32_e32 v24, 5, v5
	ds_read_b128 v[36:39], v1 offset:1024
	ds_read_b128 v[54:57], v1 offset:1040
	v_mfma_f32_4x4x4bf16_1k v[10:13], v[12:13], v[10:11], v[32:35]
	v_cmp_gt_u32_e32 vcc, 16, v44
	s_nop 3
	v_lshrrev_b32_e32 v11, 4, v2
	v_lshrrev_b32_e32 v2, 5, v2
	v_and_b32_e32 v11, 0x7070707, v11
	v_and_b32_e32 v2, 0x4040404, v2
	v_or_b32_e32 v2, 0x3020100, v2
	v_perm_b32 v12, v45, v46, v11
	v_perm_b32 v13, v47, v49, v11
	v_perm_b32 v13, v13, v12, v2
	v_perm_b32 v12, v48, v50, v11
	v_perm_b32 v11, v51, v52, v11
	v_perm_b32 v2, v11, v12, v2
	v_perm_b32 v12, v2, v13, s0
	v_perm_b32 v13, v2, v13, s1
	v_lshrrev_b32_e32 v2, 4, v3
	v_lshrrev_b32_e32 v3, 5, v3
	v_and_b32_e32 v2, 0x7070707, v2
	v_and_b32_e32 v3, 0x4040404, v3
	v_or_b32_e32 v3, 0x3020100, v3
	v_perm_b32 v11, v45, v46, v2
	v_perm_b32 v23, v47, v49, v2
	v_perm_b32 v11, v23, v11, v3
	v_perm_b32 v23, v48, v50, v2
	v_perm_b32 v2, v51, v52, v2
	v_perm_b32 v3, v2, v23, v3
	v_mfma_f32_4x4x4bf16_1k v[12:15], v[14:15], v[12:13], 0
	v_perm_b32 v2, v3, v11, s0
	v_perm_b32 v3, v3, v11, s1
	v_add_f32_e32 v11, v0, v26
	v_lshrrev_b32_e32 v23, 4, v5
	v_mfma_f32_4x4x4bf16_1k v[12:15], v[16:17], v[2:3], v[12:15]
	s_waitcnt lgkmcnt(4)
	v_fma_mix_f32 v26, v11, v30, v58 op_sel_hi:[0,1,0]
	s_nop 2
	ds_read_b128 v[14:17], v1 offset:1056
	ds_read_b128 v[0:3], v1 offset:1072
	v_lshrrev_b32_e32 v13, 4, v4
	v_lshrrev_b32_e32 v4, 5, v4
	v_and_b32_e32 v5, 0x7070707, v13
	v_and_b32_e32 v4, 0x4040404, v4
	v_or_b32_e32 v4, 0x3020100, v4
	v_perm_b32 v11, v45, v46, v5
	v_perm_b32 v13, v47, v49, v5
	v_perm_b32 v11, v13, v11, v4
	v_perm_b32 v13, v48, v50, v5
	v_perm_b32 v5, v51, v52, v5
	v_perm_b32 v5, v5, v13, v4
	v_perm_b32 v4, v5, v11, s0
	v_perm_b32 v5, v5, v11, s1
	v_and_b32_e32 v11, 0x7070707, v23
	v_and_b32_e32 v13, 0x4040404, v24
	v_or_b32_e32 v13, 0x3020100, v13
	v_perm_b32 v23, v45, v46, v11
	v_perm_b32 v24, v47, v49, v11
	v_perm_b32 v23, v24, v23, v13
	v_perm_b32 v24, v48, v50, v11
	v_perm_b32 v11, v51, v52, v11
	v_perm_b32 v11, v11, v24, v13
	v_mfma_f32_4x4x4bf16_1k v[4:7], v[6:7], v[4:5], 0
	v_perm_b32 v24, v11, v23, s0
	v_perm_b32 v25, v11, v23, s1
	v_fma_mix_f32 v11, v59, v29, 0 op_sel_hi:[0,1,0]
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[4:7], v[8:9], v[24:25], v[4:7]
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v9, 1, v19
	v_and_b32_e32 v8, 0x7070707, v19
	v_and_b32_e32 v9, 0x4040404, v9
	v_or_b32_e32 v9, 0x3020100, v9
	v_add_f32_e32 v5, v22, v10
	v_add_f32_e32 v4, v12, v4
	v_add_f32_e32 v4, v5, v4
	v_lshrrev_b32_e32 v5, 1, v18
	s_waitcnt lgkmcnt(5)
	v_fma_mix_f32 v22, v4, v31, v11 op_sel_hi:[0,1,0]
	v_and_b32_e32 v4, 0x7070707, v18
	v_and_b32_e32 v5, 0x4040404, v5
	v_or_b32_e32 v5, 0x3020100, v5
	v_perm_b32 v6, v45, v46, v4
	v_perm_b32 v7, v47, v49, v4
	v_perm_b32 v6, v7, v6, v5
	v_perm_b32 v7, v48, v50, v4
	v_perm_b32 v4, v51, v52, v4
	v_perm_b32 v5, v4, v7, v5
	v_perm_b32 v10, v45, v46, v8
	v_perm_b32 v11, v47, v49, v8
	v_perm_b32 v4, v5, v6, s0
	v_perm_b32 v5, v5, v6, s1
	v_perm_b32 v10, v11, v10, v9
	v_perm_b32 v11, v48, v50, v8
	v_perm_b32 v8, v51, v52, v8
	s_waitcnt lgkmcnt(3)
	v_mfma_f32_4x4x4bf16_1k v[4:7], v[36:37], v[4:5], 0
	v_perm_b32 v9, v8, v11, v9
	v_perm_b32 v8, v9, v10, s0
	v_perm_b32 v9, v9, v10, s1
	v_lshrrev_b32_e32 v10, 1, v21
	v_and_b32_e32 v10, 0x4040404, v10
	v_mfma_f32_4x4x4bf16_1k v[4:7], v[38:39], v[8:9], v[4:7]
	v_or_b32_e32 v10, 0x3020100, v10
	s_nop 3
	v_lshrrev_b32_e32 v6, 1, v20
	v_and_b32_e32 v5, 0x7070707, v20
	v_and_b32_e32 v6, 0x4040404, v6
	v_or_b32_e32 v6, 0x3020100, v6
	v_perm_b32 v7, v45, v46, v5
	v_perm_b32 v8, v47, v49, v5
	v_perm_b32 v7, v8, v7, v6
	v_perm_b32 v8, v48, v50, v5
	v_perm_b32 v5, v51, v52, v5
	v_perm_b32 v5, v5, v8, v6
	v_perm_b32 v6, v5, v7, s0
	v_perm_b32 v7, v5, v7, s1
	v_and_b32_e32 v5, 0x7070707, v21
	v_perm_b32 v11, v45, v46, v5
	v_perm_b32 v12, v47, v49, v5
	v_perm_b32 v11, v12, v11, v10
	v_perm_b32 v12, v48, v50, v5
	v_perm_b32 v5, v51, v52, v5
	s_waitcnt lgkmcnt(2)
	v_mfma_f32_4x4x4bf16_1k v[6:9], v[54:55], v[6:7], 0
	v_perm_b32 v5, v5, v12, v10
	v_perm_b32 v10, v5, v11, s0
	v_perm_b32 v11, v5, v11, s1
	v_lshrrev_b32_e32 v5, 4, v18
	v_and_b32_e32 v5, 0x7070707, v5
	v_mfma_f32_4x4x4bf16_1k v[6:9], v[56:57], v[10:11], v[6:9]
	s_nop 4
	v_lshrrev_b32_e32 v7, 5, v18
	v_and_b32_e32 v7, 0x4040404, v7
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v8, v45, v46, v5
	v_perm_b32 v9, v47, v49, v5
	v_perm_b32 v9, v9, v8, v7
	v_perm_b32 v8, v48, v50, v5
	v_perm_b32 v5, v51, v52, v5
	v_perm_b32 v5, v5, v8, v7
	v_perm_b32 v8, v5, v9, s0
	v_perm_b32 v9, v5, v9, s1
	v_lshrrev_b32_e32 v5, 4, v19
	v_lshrrev_b32_e32 v7, 5, v19
	v_and_b32_e32 v5, 0x7070707, v5
	v_and_b32_e32 v7, 0x4040404, v7
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v12, v45, v46, v5
	v_perm_b32 v13, v47, v49, v5
	v_perm_b32 v13, v13, v12, v7
	v_perm_b32 v12, v48, v50, v5
	v_perm_b32 v5, v51, v52, v5
	s_waitcnt lgkmcnt(1)
	v_mfma_f32_4x4x4bf16_1k v[8:11], v[14:15], v[8:9], 0
	v_perm_b32 v5, v5, v12, v7
	v_perm_b32 v12, v5, v13, s0
	v_perm_b32 v13, v5, v13, s1
	v_lshrrev_b32_e32 v5, 4, v20
	v_lshrrev_b32_e32 v7, 5, v20
	v_mfma_f32_4x4x4bf16_1k v[8:11], v[16:17], v[12:13], v[8:11]
	v_and_b32_e32 v5, 0x7070707, v5
	v_and_b32_e32 v7, 0x4040404, v7
	v_or_b32_e32 v7, 0x3020100, v7
	s_nop 1
	v_perm_b32 v9, v45, v46, v5
	v_perm_b32 v10, v47, v49, v5
	v_perm_b32 v9, v10, v9, v7
	v_perm_b32 v10, v48, v50, v5
	v_perm_b32 v5, v51, v52, v5
	v_perm_b32 v5, v5, v10, v7
	v_perm_b32 v10, v5, v9, s0
	v_perm_b32 v11, v5, v9, s1
	s_waitcnt lgkmcnt(0)
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[10:13], v[0:1], v[10:11], 0
	v_lshrrev_b32_e32 v0, 4, v21
	v_lshrrev_b32_e32 v1, 5, v21
	v_and_b32_e32 v0, 0x7070707, v0
	v_and_b32_e32 v1, 0x4040404, v1
	v_or_b32_e32 v1, 0x3020100, v1
	v_perm_b32 v5, v45, v46, v0
	v_perm_b32 v7, v47, v49, v0
	v_perm_b32 v5, v7, v5, v1
	v_perm_b32 v7, v48, v50, v0
	v_perm_b32 v0, v51, v52, v0
	v_perm_b32 v1, v0, v7, v1
	v_perm_b32 v0, v1, v5, s0
	v_perm_b32 v1, v1, v5, s1
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[0:3], v[2:3], v[0:1], v[10:13]
	s_nop 4
	v_add_f32_e32 v1, v4, v6
	v_add_f32_e32 v0, v8, v0
	v_add_f32_e32 v0, v1, v0
	v_fma_mix_f32 v0, v0, v53, v26 op_sel_hi:[0,1,0]
	v_add_f32_e32 v0, v22, v0
	ds_swizzle_b32 v1, v0 offset:swizzle(SWAP,16)
	s_waitcnt lgkmcnt(0)
	v_add_f32_e32 v1, v0, v1
	v_xor_b32_e32 v0, 0x80, v41
	ds_bpermute_b32 v2, v0, v1
	v_or_b32_e32 v0, v40, v27
	v_cmp_gt_i32_e64 s[0:1], s8, v0
	s_and_b64 s[0:1], vcc, s[0:1]
	s_and_saveexec_b64 s[6:7], s[0:1]
	s_cbranch_execz .LBB2_11
; %bb.6:
	s_load_dwordx2 s[0:1], s[4:5], 0x18
	s_waitcnt lgkmcnt(0)
	v_add_f32_e32 v1, v1, v2
	s_mov_b32 s3, 0x7f800000
	v_and_b32_e32 v2, 0x7f800000, v1
	v_cmp_ne_u32_e32 vcc, s3, v2
                                        ; implicit-def: $vgpr2
	s_and_saveexec_b64 s[4:5], vcc
	s_xor_b64 s[4:5], exec, s[4:5]
; %bb.7:
	v_bfe_u32 v2, v1, 16, 1
	s_movk_i32 s3, 0x7fff
	v_add3_u32 v2, v1, v2, s3
                                        ; implicit-def: $vgpr1
; %bb.8:
	s_andn2_saveexec_b64 s[4:5], s[4:5]
; %bb.9:
	v_mov_b32_e32 v2, 0
	v_or_b32_e32 v3, 0x10000, v1
	v_cmp_eq_u32_sdwa vcc, v1, v2 src0_sel:WORD_0 src1_sel:DWORD
	v_cndmask_b32_e32 v2, v3, v1, vcc
; %bb.10:
	s_or_b64 exec, exec, s[4:5]
	s_mul_hi_i32 s3, s8, s2
	s_mul_i32 s2, s8, s2
	s_lshl_b64 s[2:3], s[2:3], 1
	v_ashrrev_i32_e32 v1, 31, v0
	s_add_u32 s0, s0, s2
	s_addc_u32 s1, s1, s3
	v_lshlrev_b64 v[0:1], 1, v[0:1]
	v_mov_b32_e32 v3, s1
	v_add_co_u32_e32 v0, vcc, s0, v0
	v_addc_co_u32_e32 v1, vcc, v3, v1, vcc
	global_store_short_d16_hi v[0:1], v2, off
.LBB2_11:
	s_endpgm
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel q505_EDc
		.amdhsa_group_segment_fixed_size 3840
		.amdhsa_private_segment_fixed_size 0
		.amdhsa_kernarg_size 60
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
		.amdhsa_system_sgpr_workgroup_id_z 1
		.amdhsa_system_sgpr_workgroup_info 0
		.amdhsa_system_vgpr_workitem_id 0
		.amdhsa_next_free_vgpr 62
		.amdhsa_next_free_sgpr 18
		.amdhsa_accum_offset 64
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
.Lfunc_end2:
	.size	q505_EDc, .Lfunc_end2-q505_EDc
                                        ; -- End function
	.set q505_EDc.num_vgpr, 62
	.set q505_EDc.num_agpr, 0
	.set q505_EDc.numbered_sgpr, 18
	.set q505_EDc.num_named_barrier, 0
	.set q505_EDc.private_seg_size, 0
	.set q505_EDc.uses_vcc, 1
	.set q505_EDc.uses_flat_scratch, 0
	.set q505_EDc.has_dyn_sized_stack, 0
	.set q505_EDc.has_recursion, 0
	.set q505_EDc.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 5780
; TotalNumSgprs: 22
; NumVgprs: 62
; NumAgprs: 0
; TotalNumVgprs: 62
; ScratchSize: 0
; MemoryBound: 0
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 3840 bytes/workgroup (compile time only)
; SGPRBlocks: 2
; VGPRBlocks: 7
; NumSGPRsForWavesPerEU: 22
; NumVGPRsForWavesPerEU: 62
; AccumOffset: 64
; Occupancy: 8
; WaveLimiterHint : 1
; COMPUTE_PGM_RSRC2:SCRATCH_EN: 0
; COMPUTE_PGM_RSRC2:USER_SGPR: 6
; COMPUTE_PGM_RSRC2:TRAP_HANDLER: 0
; COMPUTE_PGM_RSRC2:TGID_X_EN: 1
; COMPUTE_PGM_RSRC2:TGID_Y_EN: 0
; COMPUTE_PGM_RSRC2:TGID_Z_EN: 1
; COMPUTE_PGM_RSRC2:TIDIG_COMP_CNT: 0
; COMPUTE_PGM_RSRC3_GFX90A:ACCUM_OFFSET: 15
; COMPUTE_PGM_RSRC3_GFX90A:TG_SPLIT: 0
	.text
	.protected	q505_nul                ; -- Begin function q505_nul
	.globl	q505_nul
	.p2align	8
	.type	q505_nul,@function
q505_nul:                               ; @q505_nul
; %bb.0:
	s_endpgm
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel q505_nul
		.amdhsa_group_segment_fixed_size 0
		.amdhsa_private_segment_fixed_size 0
		.amdhsa_kernarg_size 0
		.amdhsa_user_sgpr_count 4
		.amdhsa_user_sgpr_private_segment_buffer 1
		.amdhsa_user_sgpr_dispatch_ptr 0
		.amdhsa_user_sgpr_queue_ptr 0
		.amdhsa_user_sgpr_kernarg_segment_ptr 0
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
		.amdhsa_next_free_vgpr 1
		.amdhsa_next_free_sgpr 0
		.amdhsa_accum_offset 4
		.amdhsa_reserve_vcc 0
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
.Lfunc_end3:
	.size	q505_nul, .Lfunc_end3-q505_nul
                                        ; -- End function
	.set q505_nul.num_vgpr, 0
	.set q505_nul.num_agpr, 0
	.set q505_nul.numbered_sgpr, 0
	.set q505_nul.num_named_barrier, 0
	.set q505_nul.private_seg_size, 0
	.set q505_nul.uses_vcc, 0
	.set q505_nul.uses_flat_scratch, 0
	.set q505_nul.has_dyn_sized_stack, 0
	.set q505_nul.has_recursion, 0
	.set q505_nul.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 4
; TotalNumSgprs: 4
; NumVgprs: 0
; NumAgprs: 0
; TotalNumVgprs: 0
; ScratchSize: 0
; MemoryBound: 0
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 0 bytes/workgroup (compile time only)
; SGPRBlocks: 0
; VGPRBlocks: 0
; NumSGPRsForWavesPerEU: 4
; NumVGPRsForWavesPerEU: 1
; AccumOffset: 4
; Occupancy: 8
; WaveLimiterHint : 0
; COMPUTE_PGM_RSRC2:SCRATCH_EN: 0
; COMPUTE_PGM_RSRC2:USER_SGPR: 4
; COMPUTE_PGM_RSRC2:TRAP_HANDLER: 0
; COMPUTE_PGM_RSRC2:TGID_X_EN: 1
; COMPUTE_PGM_RSRC2:TGID_Y_EN: 0
; COMPUTE_PGM_RSRC2:TGID_Z_EN: 0
; COMPUTE_PGM_RSRC2:TIDIG_COMP_CNT: 0
; COMPUTE_PGM_RSRC3_GFX90A:ACCUM_OFFSET: 0
; COMPUTE_PGM_RSRC3_GFX90A:TG_SPLIT: 0
	.text
	.p2alignl 6, 3212836864
	.fill 256, 4, 3212836864
	.section	.AMDGPU.gpr_maximums,"",@progbits
	.set amdgpu.max_num_vgpr, 0
	.set amdgpu.max_num_agpr, 0
	.set amdgpu.max_num_sgpr, 0
	.text
	.type	__hip_cuid_49cff7f84fce0ae6,@object ; @__hip_cuid_49cff7f84fce0ae6
	.section	.bss,"aw",@nobits
	.globl	__hip_cuid_49cff7f84fce0ae6
__hip_cuid_49cff7f84fce0ae6:
	.byte	0                               ; 0x0
	.size	__hip_cuid_49cff7f84fce0ae6, 1

	.ident	"AMD clang version 22.0.0git (https://github.com/RadeonOpenCompute/llvm-project roc-7.2.1 26084 f58b06dce1f9c15707c5f808fd002e18c2accf7e)"
	.section	".note.GNU-stack","",@progbits
	.addrsig
	.addrsig_sym __hip_cuid_49cff7f84fce0ae6
	.amdgpu_metadata
---
amdhsa.kernels:
  - .agpr_count:     10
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
      - .actual_access:  read_only
        .address_space:  global
        .offset:         16
        .size:           8
        .value_kind:     global_buffer
      - .actual_access:  write_only
        .address_space:  global
        .offset:         24
        .size:           8
        .value_kind:     global_buffer
      - .actual_access:  read_only
        .address_space:  global
        .offset:         32
        .size:           8
        .value_kind:     global_buffer
      - .offset:         40
        .size:           4
        .value_kind:     by_value
      - .offset:         44
        .size:           4
        .value_kind:     by_value
      - .offset:         48
        .size:           4
        .value_kind:     by_value
      - .offset:         52
        .size:           4
        .value_kind:     by_value
      - .offset:         56
        .size:           4
        .value_kind:     by_value
    .group_segment_fixed_size: 3840
    .kernarg_segment_align: 8
    .kernarg_segment_size: 60
    .language:       OpenCL C
    .language_version:
      - 2
      - 0
    .max_flat_workgroup_size: 256
    .name:           q505_ED
    .private_segment_fixed_size: 0
    .sgpr_count:     22
    .sgpr_spill_count: 0
    .symbol:         q505_ED.kd
    .uniform_work_group_size: 1
    .uses_dynamic_stack: false
    .vgpr_count:     126
    .vgpr_spill_count: 0
    .wavefront_size: 64
  - .agpr_count:     10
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
      - .actual_access:  read_only
        .address_space:  global
        .offset:         16
        .size:           8
        .value_kind:     global_buffer
      - .actual_access:  write_only
        .address_space:  global
        .offset:         24
        .size:           8
        .value_kind:     global_buffer
      - .actual_access:  read_only
        .address_space:  global
        .offset:         32
        .size:           8
        .value_kind:     global_buffer
      - .offset:         40
        .size:           4
        .value_kind:     by_value
      - .offset:         44
        .size:           4
        .value_kind:     by_value
      - .offset:         48
        .size:           4
        .value_kind:     by_value
      - .offset:         52
        .size:           4
        .value_kind:     by_value
      - .offset:         56
        .size:           4
        .value_kind:     by_value
    .group_segment_fixed_size: 3840
    .kernarg_segment_align: 8
    .kernarg_segment_size: 60
    .language:       OpenCL C
    .language_version:
      - 2
      - 0
    .max_flat_workgroup_size: 256
    .name:           q505_ED2sw
    .private_segment_fixed_size: 0
    .sgpr_count:     22
    .sgpr_spill_count: 0
    .symbol:         q505_ED2sw.kd
    .uniform_work_group_size: 1
    .uses_dynamic_stack: false
    .vgpr_count:     126
    .vgpr_spill_count: 0
    .wavefront_size: 64
  - .agpr_count:     0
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
      - .actual_access:  read_only
        .address_space:  global
        .offset:         16
        .size:           8
        .value_kind:     global_buffer
      - .actual_access:  write_only
        .address_space:  global
        .offset:         24
        .size:           8
        .value_kind:     global_buffer
      - .actual_access:  read_only
        .address_space:  global
        .offset:         32
        .size:           8
        .value_kind:     global_buffer
      - .offset:         40
        .size:           4
        .value_kind:     by_value
      - .offset:         44
        .size:           4
        .value_kind:     by_value
      - .offset:         48
        .size:           4
        .value_kind:     by_value
      - .offset:         52
        .size:           4
        .value_kind:     by_value
      - .offset:         56
        .size:           4
        .value_kind:     by_value
    .group_segment_fixed_size: 3840
    .kernarg_segment_align: 8
    .kernarg_segment_size: 60
    .language:       OpenCL C
    .language_version:
      - 2
      - 0
    .max_flat_workgroup_size: 256
    .name:           q505_EDc
    .private_segment_fixed_size: 0
    .sgpr_count:     22
    .sgpr_spill_count: 0
    .symbol:         q505_EDc.kd
    .uniform_work_group_size: 1
    .uses_dynamic_stack: false
    .vgpr_count:     62
    .vgpr_spill_count: 0
    .wavefront_size: 64
  - .agpr_count:     0
    .args:           []
    .group_segment_fixed_size: 0
    .kernarg_segment_align: 4
    .kernarg_segment_size: 0
    .language:       OpenCL C
    .language_version:
      - 2
      - 0
    .max_flat_workgroup_size: 256
    .name:           q505_nul
    .private_segment_fixed_size: 0
    .sgpr_count:     4
    .sgpr_spill_count: 0
    .symbol:         q505_nul.kd
    .uniform_work_group_size: 1
    .uses_dynamic_stack: false
    .vgpr_count:     0
    .vgpr_spill_count: 0
    .wavefront_size: 64
amdhsa.target:   amdgcn-amd-amdhsa--gfx90a
amdhsa.version:
  - 1
  - 2
...

	.end_amdgpu_metadata
