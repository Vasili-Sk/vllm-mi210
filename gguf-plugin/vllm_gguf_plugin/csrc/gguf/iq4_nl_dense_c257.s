	.amdgcn_target "amdgcn-amd-amdhsa--gfx90a"
	.amdhsa_code_object_version 6
	.text
	.protected	c252_iq4nl_dense_p011   ; -- Begin function c252_iq4nl_dense_p011
	.globl	c252_iq4nl_dense_p011
	.p2align	8
	.type	c252_iq4nl_dense_p011,@function
c252_iq4nl_dense_p011:                  ; @c252_iq4nl_dense_p011
; %bb.0:
	s_load_dwordx4 s[20:23], s[4:5], 0x0
	v_lshlrev_b32_e32 v1, 2, v0
	v_lshrrev_b32_e32 v5, 3, v0
	v_lshlrev_b32_e32 v6, 6, v5
	v_or_b32_e32 v8, 8, v5
	s_waitcnt lgkmcnt(0)
	global_load_dword v4, v1, s[22:23]
	global_load_dword v10, v1, s[22:23] offset:256
	global_load_dword v11, v1, s[22:23] offset:512
	global_load_dword v12, v1, s[22:23] offset:768
	global_load_dword v13, v1, s[22:23] offset:1024
	v_and_b32_e32 v79, 3, v0
	v_and_b32_e32 v2, 4, v0
	s_lshl_b32 s1, s6, 3
	v_lshlrev_b32_e32 v7, 6, v8
	global_load_dwordx4 v[18:21], v6, s[22:23] offset:48
	global_load_dwordx4 v[38:41], v6, s[22:23] offset:32
	global_load_dwordx4 v[46:49], v6, s[22:23] offset:16
	global_load_dwordx4 v[54:57], v6, s[22:23]
	global_load_dwordx4 v[22:25], v7, s[22:23] offset:48
	global_load_dwordx4 v[42:45], v7, s[22:23] offset:32
	global_load_dwordx4 v[50:53], v7, s[22:23] offset:16
	global_load_dwordx4 v[58:61], v7, s[22:23]
	s_movk_i32 s0, 0x168
	v_or3_b32 v78, s1, v2, v79
	v_pk_mov_b32 v[2:3], s[20:21], s[20:21] op_sel:[0,1]
	v_mad_i64_i32 v[2:3], s[0:1], v78, s0, v[2:3]
	v_mad_u64_u32 v[6:7], s[0:1], v5, 18, v[2:3]
	v_mad_u64_u32 v[8:9], s[0:1], v8, 18, v[2:3]
	global_load_ushort v99, v[6:7], off
	global_load_dwordx4 v[30:33], v[6:7], off offset:2
	global_load_ushort v100, v[8:9], off
	global_load_dwordx4 v[34:37], v[8:9], off offset:2
	v_cmp_gt_u32_e64 s[0:1], 32, v0
                                        ; implicit-def: $vgpr98
                                        ; implicit-def: $vgpr28
	s_waitcnt vmcnt(16)
	v_and_b32_e32 v6, 0x7c00, v4
	v_and_b32_e32 v4, 0x7c000000, v4
	s_waitcnt vmcnt(15)
	v_and_b32_e32 v7, 0x7c00, v10
	v_and_b32_e32 v8, 0x7c000000, v10
	s_waitcnt vmcnt(14)
	v_and_b32_e32 v9, 0x7c00, v11
	v_and_b32_e32 v10, 0x7c000000, v11
	v_cmp_ne_u32_e32 vcc, 0, v6
	v_cmp_ne_u32_e64 s[2:3], 0, v4
	v_cmp_ne_u32_e64 s[6:7], 0, v7
	v_cmp_ne_u32_e64 s[8:9], 0, v8
	s_waitcnt vmcnt(13)
	v_and_b32_e32 v11, 0x7c00, v12
	v_and_b32_e32 v12, 0x7c000000, v12
	v_cmp_ne_u32_e64 s[10:11], 0, v9
	v_cmp_ne_u32_e64 s[12:13], 0, v10
	s_and_b64 s[2:3], vcc, s[2:3]
	s_and_b64 s[6:7], s[6:7], s[8:9]
	s_waitcnt vmcnt(12)
	v_and_b32_e32 v14, 0x7c00, v13
	v_and_b32_e32 v13, 0x7c000000, v13
	v_cmp_ne_u32_e64 s[14:15], 0, v11
	v_cmp_ne_u32_e64 s[16:17], 0, v12
	s_and_b64 s[8:9], s[10:11], s[12:13]
	s_and_b64 s[2:3], s[2:3], s[6:7]
	v_cmp_ne_u32_e64 s[18:19], 0, v14
	v_cmp_ne_u32_e64 s[20:21], 0, v13
	s_and_b64 s[10:11], s[14:15], s[16:17]
	s_and_b64 s[2:3], s[2:3], s[8:9]
	s_and_b64 s[12:13], s[18:19], s[20:21]
	s_and_b64 s[2:3], s[2:3], s[10:11]
	s_and_b64 s[2:3], s[2:3], s[12:13]
	v_cndmask_b32_e64 v4, 0, 1, s[2:3]
	v_cmp_ne_u32_e32 vcc, 0, v4
                                        ; implicit-def: $vgpr6
                                        ; implicit-def: $vgpr4
                                        ; implicit-def: $vgpr12
                                        ; implicit-def: $vgpr16
	s_and_saveexec_b64 s[2:3], s[0:1]
	s_cbranch_execz .LBB0_2
; %bb.1:
	v_or_b32_e32 v4, 16, v5
	v_mad_u64_u32 v[62:63], s[6:7], v4, 18, v[2:3]
	v_lshlrev_b32_e32 v64, 6, v4
	global_load_ushort v65, v[62:63], off
	global_load_dwordx4 v[6:9], v[62:63], off offset:2
	global_load_dwordx4 v[2:5], v64, s[22:23] offset:48
	global_load_dwordx4 v[10:13], v64, s[22:23] offset:32
	global_load_dwordx4 v[14:17], v64, s[22:23] offset:16
	global_load_dwordx4 v[26:29], v64, s[22:23]
	s_waitcnt vmcnt(5)
	v_cvt_f32_f16_e32 v98, v65
.LBB0_2:
	s_or_b64 exec, exec, s[2:3]
	s_cmp_lg_u64 vcc, -1
	s_mov_b64 s[2:3], -1
	s_cbranch_scc0 .LBB0_30
; %bb.3:
	s_waitcnt vmcnt(8)
	v_pk_mov_b32 v[62:63], v[54:55], v[54:55] op_sel:[1,0]
	v_and_b32_e32 v62, 0x7c00, v62
	v_cmp_ne_u16_e64 s[2:3], 0, v62
	v_and_b32_e32 v62, 0x7c00, v56
	v_cmp_ne_u16_e64 s[6:7], 0, v62
	v_and_b32_e32 v62, 0x7c00, v57
	v_cmp_ne_u16_e64 s[8:9], 0, v62
	v_and_b32_e32 v62, 0x7c00, v46
	v_cmp_ne_u16_e64 s[10:11], 0, v62
	v_and_b32_e32 v62, 0x7c00, v47
	v_cmp_ne_u16_e64 s[12:13], 0, v62
	v_and_b32_e32 v62, 0x7c00, v48
	v_lshrrev_b32_e32 v77, 16, v54
	v_cmp_ne_u16_e64 s[14:15], 0, v62
	v_and_b32_e32 v62, 0x7c00, v49
	v_and_b32_e32 v63, 0x7c00, v54
	v_cmp_ne_u16_e64 s[16:17], 0, v62
	v_and_b32_e32 v62, 0x7c00, v77
	v_cmp_ne_u16_e32 vcc, 0, v63
	v_lshrrev_b32_e32 v76, 16, v55
	v_cmp_ne_u16_e64 s[18:19], 0, v62
	s_and_b64 s[18:19], vcc, s[18:19]
	v_and_b32_e32 v62, 0x7c00, v76
	v_lshrrev_b32_e32 v75, 16, v56
	s_and_b64 s[2:3], s[2:3], s[18:19]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v62, 0x7c00, v75
	v_lshrrev_b32_e32 v70, 16, v57
	s_and_b64 s[2:3], s[6:7], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v62, 0x7c00, v70
	v_lshrrev_b32_e32 v72, 16, v46
	s_and_b64 s[2:3], s[8:9], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v62, 0x7c00, v72
	v_lshrrev_b32_e32 v74, 16, v47
	s_and_b64 s[2:3], s[10:11], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v62, 0x7c00, v74
	v_lshrrev_b32_e32 v71, 16, v48
	s_and_b64 s[2:3], s[12:13], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v62, 0x7c00, v71
	v_lshrrev_b32_e32 v73, 16, v49
	s_and_b64 s[2:3], s[14:15], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v62, 0x7c00, v73
	s_and_b64 s[2:3], s[16:17], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	v_and_b32_e32 v62, 0x7c00, v38
	s_and_b64 s[2:3], vcc, s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	v_and_b32_e32 v62, 0x7c00, v39
	s_and_b64 s[18:19], vcc, s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	v_and_b32_e32 v62, 0x7c00, v40
	v_cmp_ne_u16_e64 s[2:3], 0, v62
	v_and_b32_e32 v62, 0x7c00, v41
	v_cmp_ne_u16_e64 s[6:7], 0, v62
	v_and_b32_e32 v62, 0x7c00, v18
	v_cmp_ne_u16_e64 s[8:9], 0, v62
	v_and_b32_e32 v62, 0x7c00, v19
	v_cmp_ne_u16_e64 s[10:11], 0, v62
	v_and_b32_e32 v62, 0x7c00, v20
	v_lshrrev_b32_e32 v84, 16, v38
	v_cmp_ne_u16_e64 s[12:13], 0, v62
	v_and_b32_e32 v62, 0x7c00, v21
	v_cmp_ne_u16_e64 s[14:15], 0, v62
	v_and_b32_e32 v62, 0x7c00, v84
	v_lshrrev_b32_e32 v83, 16, v39
	v_cmp_ne_u16_e64 s[16:17], 0, v62
	s_and_b64 s[16:17], s[16:17], s[18:19]
	v_and_b32_e32 v62, 0x7c00, v83
	v_lshrrev_b32_e32 v82, 16, v40
	s_and_b64 s[16:17], vcc, s[16:17]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[16:17], vcc, s[16:17]
	v_and_b32_e32 v62, 0x7c00, v82
	s_movk_i32 s20, 0x7c00
	s_and_b64 s[2:3], s[2:3], s[16:17]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_sdwa v62, v41, s20 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	s_and_b64 s[2:3], s[6:7], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_sdwa v62, v18, s20 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshrrev_b32_e32 v80, 16, v19
	s_and_b64 s[2:3], s[8:9], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v62, 0x7c00, v80
	s_and_b64 s[2:3], s[10:11], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_sdwa v62, v20, s20 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshrrev_b32_e32 v81, 16, v21
	s_and_b64 s[2:3], s[12:13], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v62, 0x7c00, v81
	s_and_b64 s[2:3], s[14:15], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[2:3], vcc, s[2:3]
                                        ; implicit-def: $vgpr65
	s_and_saveexec_b64 s[6:7], s[2:3]
	s_xor_b64 s[2:3], exec, s[6:7]
	s_cbranch_execz .LBB0_5
; %bb.4:
	s_waitcnt vmcnt(2)
	v_lshrrev_b32_e32 v65, 1, v30
	v_and_b32_e32 v62, 0x7070707, v30
	s_mov_b32 s6, 0x42424242
	v_mov_b32_e32 v68, 0x4241413f
	s_mov_b32 s7, 0xc1c1c2c2
	v_mov_b32_e32 v69, 0xc2c2c2c2
	v_and_b32_e32 v65, 0x4040404, v65
	v_perm_b32 v63, s6, v68, v62
	v_perm_b32 v64, s7, v69, v62
	v_or_b32_e32 v65, 0x3020100, v65
	s_mov_b32 s8, 0xe2b28a54
	v_mov_b32_e32 v70, 0x18c85080
	s_mov_b32 s9, 0x20b00c44
	v_mov_b32_e32 v71, 0x82a6d0fe
	v_lshrrev_b32_e32 v73, 1, v31
	v_perm_b32 v64, v63, v64, v65
	v_perm_b32 v63, s8, v70, v62
	v_perm_b32 v62, s9, v71, v62
	v_and_b32_e32 v66, 0x7070707, v31
	v_and_b32_e32 v73, 0x4040404, v73
	v_perm_b32 v62, v63, v62, v65
	s_mov_b32 s10, 0x7030602
	s_mov_b32 s11, 0x5010400
	v_perm_b32 v67, s6, v68, v66
	v_perm_b32 v72, s7, v69, v66
	v_or_b32_e32 v73, 0x3020100, v73
	v_perm_b32 v63, v64, v62, s10
	v_perm_b32 v62, v64, v62, s11
	v_perm_b32 v72, v67, v72, v73
	v_perm_b32 v67, s8, v70, v66
	v_perm_b32 v66, s9, v71, v66
	v_perm_b32 v66, v67, v66, v73
	v_perm_b32 v67, v72, v66, s10
	v_perm_b32 v66, v72, v66, s11
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[62:63], v[54:55], 0
	v_lshrrev_b32_e32 v73, 1, v32
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[56:57], v[62:65]
	v_and_b32_e32 v66, 0x7070707, v32
	v_and_b32_e32 v73, 0x4040404, v73
	v_perm_b32 v67, s6, v68, v66
	v_perm_b32 v72, s7, v69, v66
	v_or_b32_e32 v73, 0x3020100, v73
	v_perm_b32 v72, v67, v72, v73
	v_perm_b32 v67, s8, v70, v66
	v_perm_b32 v66, s9, v71, v66
	v_perm_b32 v66, v67, v66, v73
	v_perm_b32 v67, v72, v66, s10
	v_perm_b32 v66, v72, v66, s11
	v_lshrrev_b32_e32 v73, 1, v33
	v_and_b32_e32 v73, 0x4040404, v73
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[46:47], v[62:65]
	v_and_b32_e32 v66, 0x7070707, v33
	v_perm_b32 v67, s6, v68, v66
	v_perm_b32 v72, s7, v69, v66
	v_or_b32_e32 v73, 0x3020100, v73
	v_perm_b32 v72, v67, v72, v73
	v_perm_b32 v67, s8, v70, v66
	v_perm_b32 v66, s9, v71, v66
	v_perm_b32 v66, v67, v66, v73
	v_perm_b32 v67, v72, v66, s10
	v_perm_b32 v66, v72, v66, s11
	v_lshrrev_b32_e32 v73, 5, v30
	v_and_b32_e32 v73, 0x4040404, v73
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[48:49], v[62:65]
	v_lshrrev_b32_e32 v66, 4, v30
	v_and_b32_e32 v66, 0x7070707, v66
	v_perm_b32 v67, s6, v68, v66
	v_perm_b32 v72, s7, v69, v66
	v_or_b32_e32 v73, 0x3020100, v73
	v_perm_b32 v72, v67, v72, v73
	v_perm_b32 v67, s8, v70, v66
	v_perm_b32 v66, s9, v71, v66
	v_perm_b32 v66, v67, v66, v73
	v_perm_b32 v67, v72, v66, s10
	v_perm_b32 v66, v72, v66, s11
	v_lshrrev_b32_e32 v73, 5, v31
	v_and_b32_e32 v73, 0x4040404, v73
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[38:39], v[62:65]
	v_lshrrev_b32_e32 v66, 4, v31
	v_and_b32_e32 v66, 0x7070707, v66
	v_perm_b32 v67, s6, v68, v66
	v_perm_b32 v72, s7, v69, v66
	v_or_b32_e32 v73, 0x3020100, v73
	v_perm_b32 v72, v67, v72, v73
	v_perm_b32 v67, s8, v70, v66
	v_perm_b32 v66, s9, v71, v66
	v_perm_b32 v66, v67, v66, v73
	v_perm_b32 v67, v72, v66, s10
	v_perm_b32 v66, v72, v66, s11
	v_lshrrev_b32_e32 v73, 5, v32
	v_and_b32_e32 v73, 0x4040404, v73
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[40:41], v[62:65]
	v_lshrrev_b32_e32 v66, 4, v32
	v_and_b32_e32 v66, 0x7070707, v66
	v_perm_b32 v67, s6, v68, v66
	v_perm_b32 v72, s7, v69, v66
	v_or_b32_e32 v73, 0x3020100, v73
	v_perm_b32 v72, v67, v72, v73
	v_perm_b32 v67, s8, v70, v66
	v_perm_b32 v66, s9, v71, v66
	v_perm_b32 v66, v67, v66, v73
	v_perm_b32 v67, v72, v66, s10
	v_perm_b32 v66, v72, v66, s11
                                        ; implicit-def: $vgpr73
                                        ; implicit-def: $vgpr74
                                        ; implicit-def: $vgpr72
                                        ; implicit-def: $vgpr75
                                        ; implicit-def: $vgpr76
                                        ; implicit-def: $vgpr77
                                        ; implicit-def: $vgpr81
                                        ; implicit-def: $vgpr80
                                        ; implicit-def: $vgpr82
                                        ; implicit-def: $vgpr83
                                        ; implicit-def: $vgpr84
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[18:19], v[62:65]
	v_lshrrev_b32_e32 v66, 4, v33
	v_and_b32_e32 v66, 0x7070707, v66
	v_perm_b32 v67, s6, v68, v66
	v_perm_b32 v68, s7, v69, v66
	v_lshrrev_b32_e32 v69, 5, v33
	v_and_b32_e32 v69, 0x4040404, v69
	v_or_b32_e32 v69, 0x3020100, v69
	v_perm_b32 v68, v67, v68, v69
	v_perm_b32 v67, s8, v70, v66
	v_perm_b32 v66, s9, v71, v66
	v_perm_b32 v66, v67, v66, v69
	v_perm_b32 v67, v68, v66, s10
	v_perm_b32 v66, v68, v66, s11
                                        ; implicit-def: $vgpr71
                                        ; implicit-def: $vgpr70
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[20:21], v[62:65]
.LBB0_5:
	s_or_saveexec_b64 s[12:13], s[2:3]
	v_mov_b32_e32 v66, 0
	v_mov_b32_e32 v67, 0
	v_mov_b32_e32 v68, 0
	v_mov_b32_e32 v69, 0
	s_xor_b64 exec, exec, s[12:13]
	s_cbranch_execz .LBB0_11
; %bb.6:
	s_mov_b32 s2, 0x5040100
	v_or3_b32 v74, v80, v47, v74
	v_perm_b32 v62, v21, v20, s2
	v_perm_b32 v63, v19, v18, s2
	v_perm_b32 v64, v41, v40, s2
	v_or_b32_sdwa v67, v20, v48 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or3_b32 v76, v83, v54, v76
	v_lshlrev_b32_e32 v74, 16, v74
	v_perm_b32 v65, v39, v38, s2
	v_or_b32_sdwa v68, v18, v46 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshlrev_b32_e32 v76, 16, v76
	v_or_b32_e32 v74, v74, v63
	v_or3_b32 v67, v67, v71, v62
	v_or_b32_e32 v62, v64, v62
	v_or_b32_sdwa v66, v41, v57 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or3_b32 v63, v68, v72, v63
	v_or3_b32 v68, v76, v65, v74
	v_lshrrev_b32_e32 v62, 16, v62
	v_or3_b32 v69, v81, v49, v73
	v_or3_b32 v73, v84, v55, v77
	v_or3_b32 v75, v82, v56, v75
	v_lshrrev_b32_e32 v68, 16, v68
	v_or3_b32 v62, v66, v70, v62
	v_or3_b32 v67, v75, v64, v67
	v_or3_b32 v63, v73, v65, v63
	v_or3_b32 v62, v62, v69, v68
	v_or3_b32 v62, v63, v67, v62
	v_and_b32_e32 v62, 0x7c00, v62
	s_waitcnt vmcnt(2)
	v_lshrrev_b32_e32 v67, 1, v30
	v_cmp_ne_u16_e64 s[2:3], 0, v62
	v_and_b32_e32 v65, 0x7070707, v30
	s_mov_b32 s17, 0x42424242
	v_mov_b32_e32 v62, 0x4241413f
	s_mov_b32 s18, 0xc1c1c2c2
	v_mov_b32_e32 v63, 0xc2c2c2c2
	v_and_b32_e32 v67, 0x4040404, v67
	v_perm_b32 v64, s17, v62, v65
	v_perm_b32 v66, s18, v63, v65
	v_or_b32_e32 v67, 0x3020100, v67
	v_perm_b32 v68, v64, v66, v67
	s_mov_b32 s19, 0xe2b28a54
	v_mov_b32_e32 v64, 0x18c85080
	s_mov_b32 s20, 0x20b00c44
	v_mov_b32_e32 v66, 0x82a6d0fe
	v_perm_b32 v69, s19, v64, v65
	v_perm_b32 v65, s20, v66, v65
	v_perm_b32 v65, v69, v65, v67
	s_mov_b32 s21, 0x7030602
	s_mov_b32 s22, 0x5010400
	v_perm_b32 v87, v68, v65, s21
	v_perm_b32 v86, v68, v65, s22
	v_and_b32_e32 v65, 0x7c00, v54
	v_cmp_eq_u32_e32 vcc, 0, v65
	v_lshlrev_b32_e32 v89, 16, v55
	v_lshlrev_b32_e32 v88, 16, v54
	v_lshlrev_b32_e32 v85, 16, v57
	v_lshlrev_b32_e32 v84, 16, v56
	v_lshlrev_b32_e32 v83, 16, v47
	v_lshlrev_b32_e32 v82, 16, v46
	v_lshlrev_b32_e32 v81, 16, v49
	v_lshlrev_b32_e32 v80, 16, v48
	v_lshlrev_b32_e32 v77, 16, v39
	v_lshlrev_b32_e32 v76, 16, v38
	v_lshlrev_b32_e32 v75, 16, v41
	v_lshlrev_b32_e32 v74, 16, v40
	v_lshlrev_b32_e32 v73, 16, v19
	v_lshlrev_b32_e32 v72, 16, v18
	v_lshlrev_b32_e32 v71, 16, v21
	v_lshlrev_b32_e32 v70, 16, v20
                                        ; implicit-def: $vgpr65
                                        ; implicit-def: $vgpr69
	s_and_saveexec_b64 s[6:7], s[2:3]
	s_xor_b64 s[14:15], exec, s[6:7]
	s_cbranch_execz .LBB0_8
; %bb.7:
	v_and_b32_e32 v65, 0x7c000000, v55
	v_and_b32_e32 v67, 0x7c000000, v54
	v_and_b32_e32 v90, 0x7c00, v55
	v_and_b32_e32 v68, 0xffff, v54
	v_cndmask_b32_e64 v91, v68, 0, vcc
	v_and_b32_e32 v69, 0xffff0000, v55
	v_and_b32_e32 v68, 0xffff0000, v54
	v_and_b32_e32 v92, 0xffff, v55
	v_cmp_eq_u32_e64 s[2:3], 0, v90
	v_cmp_eq_u32_e64 s[6:7], 0, v67
	v_cmp_eq_u32_e64 s[8:9], 0, v65
	s_mov_b32 s16, 0x47800000
	v_cndmask_b32_e64 v92, v92, 0, s[2:3]
	v_cndmask_b32_e64 v67, v68, 0, s[6:7]
	v_cndmask_b32_e64 v65, v69, 0, s[8:9]
	v_pk_mul_f32 v[88:89], v[88:89], s[16:17] op_sel_hi:[1,0]
	v_pk_mul_f32 v[68:69], v[68:69], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v90, v67, v91
	v_or_b32_e32 v91, v65, v92
	v_lshrrev_b32_e32 v65, 16, v88
	v_lshrrev_b32_e32 v67, 16, v89
	v_and_b32_e32 v69, 0xffff0000, v69
	v_and_b32_e32 v68, 0xffff0000, v68
	v_cndmask_b32_e64 v67, 0, v67, s[2:3]
	v_cndmask_b32_e32 v65, 0, v65, vcc
	v_cndmask_b32_e64 v69, 0, v69, s[8:9]
	v_cndmask_b32_e64 v68, 0, v68, s[6:7]
	v_or_b32_e32 v69, v69, v67
	v_or_b32_e32 v68, v68, v65
	v_mfma_f32_4x4x4bf16_1k v[90:93], v[86:87], v[90:91], 0
	v_and_b32_e32 v65, 0x7070707, v31
	v_mfma_f32_4x4x4bf16_1k v[86:89], v[86:87], v[68:69], 0
	v_lshrrev_b32_e32 v69, 1, v31
	v_and_b32_e32 v69, 0x4040404, v69
	v_perm_b32 v67, s17, v62, v65
	v_perm_b32 v68, s18, v63, v65
	v_or_b32_e32 v69, 0x3020100, v69
	v_perm_b32 v67, v67, v68, v69
	v_perm_b32 v68, s19, v64, v65
	v_perm_b32 v65, s20, v66, v65
	v_perm_b32 v65, v68, v65, v69
	v_perm_b32 v69, v67, v65, s21
	v_perm_b32 v68, v67, v65, s22
	v_and_b32_e32 v65, 0x7c00, v57
	v_and_b32_e32 v67, 0x7c00, v56
	v_and_b32_e32 v96, 0x7c000000, v57
	v_and_b32_e32 v97, 0x7c000000, v56
	v_and_b32_e32 v101, 0xffff, v57
	v_and_b32_e32 v102, 0xffff, v56
	v_and_b32_e32 v95, 0xffff0000, v57
	v_and_b32_e32 v94, 0xffff0000, v56
	v_cmp_eq_u32_e64 s[2:3], 0, v65
	v_cmp_eq_u32_e64 s[6:7], 0, v67
	v_cmp_eq_u32_e64 s[8:9], 0, v96
	v_cmp_eq_u32_e64 s[10:11], 0, v97
	v_cndmask_b32_e64 v65, v101, 0, s[2:3]
	v_cndmask_b32_e64 v67, v102, 0, s[6:7]
	v_cndmask_b32_e64 v96, v95, 0, s[8:9]
	v_cndmask_b32_e64 v101, v94, 0, s[10:11]
	v_pk_mul_f32 v[84:85], v[84:85], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v97, v96, v65
	v_or_b32_e32 v96, v101, v67
	v_lshrrev_b32_e32 v65, 16, v84
	v_lshrrev_b32_e32 v67, 16, v85
	v_pk_mul_f32 v[84:85], v[94:95], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v85, 0xffff0000, v85
	v_and_b32_e32 v84, 0xffff0000, v84
	v_cndmask_b32_e64 v67, 0, v67, s[2:3]
	v_cndmask_b32_e64 v65, 0, v65, s[6:7]
	v_cndmask_b32_e64 v85, 0, v85, s[8:9]
	v_cndmask_b32_e64 v84, 0, v84, s[10:11]
	v_or_b32_e32 v85, v85, v67
	v_or_b32_e32 v84, v84, v65
	v_mfma_f32_4x4x4bf16_1k v[90:93], v[68:69], v[96:97], v[90:93]
	v_and_b32_e32 v65, 0x7070707, v32
	v_mfma_f32_4x4x4bf16_1k v[84:87], v[68:69], v[84:85], v[86:89]
	v_lshrrev_b32_e32 v69, 1, v32
	v_and_b32_e32 v69, 0x4040404, v69
	v_perm_b32 v67, s17, v62, v65
	v_perm_b32 v68, s18, v63, v65
	v_or_b32_e32 v69, 0x3020100, v69
	v_perm_b32 v67, v67, v68, v69
	v_perm_b32 v68, s19, v64, v65
	v_perm_b32 v65, s20, v66, v65
	v_perm_b32 v65, v68, v65, v69
	v_perm_b32 v69, v67, v65, s21
	v_perm_b32 v68, v67, v65, s22
	v_and_b32_e32 v65, 0x7c00, v47
	v_and_b32_e32 v67, 0x7c00, v46
	v_and_b32_e32 v88, 0x7c000000, v47
	v_and_b32_e32 v89, 0x7c000000, v46
	v_and_b32_e32 v96, 0xffff, v47
	v_and_b32_e32 v97, 0xffff, v46
	v_and_b32_e32 v95, 0xffff0000, v47
	v_and_b32_e32 v94, 0xffff0000, v46
	v_cmp_eq_u32_e64 s[2:3], 0, v65
	v_cmp_eq_u32_e64 s[6:7], 0, v67
	v_cmp_eq_u32_e64 s[8:9], 0, v88
	v_cmp_eq_u32_e64 s[10:11], 0, v89
	v_cndmask_b32_e64 v65, v96, 0, s[2:3]
	v_cndmask_b32_e64 v67, v97, 0, s[6:7]
	v_cndmask_b32_e64 v88, v95, 0, s[8:9]
	v_cndmask_b32_e64 v96, v94, 0, s[10:11]
	v_pk_mul_f32 v[82:83], v[82:83], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v89, v88, v65
	v_or_b32_e32 v88, v96, v67
	v_lshrrev_b32_e32 v65, 16, v82
	v_lshrrev_b32_e32 v67, 16, v83
	v_pk_mul_f32 v[82:83], v[94:95], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v83, 0xffff0000, v83
	v_and_b32_e32 v82, 0xffff0000, v82
	v_cndmask_b32_e64 v67, 0, v67, s[2:3]
	v_cndmask_b32_e64 v65, 0, v65, s[6:7]
	v_cndmask_b32_e64 v83, 0, v83, s[8:9]
	v_cndmask_b32_e64 v82, 0, v82, s[10:11]
	v_or_b32_e32 v83, v83, v67
	v_or_b32_e32 v82, v82, v65
	v_mfma_f32_4x4x4bf16_1k v[88:91], v[68:69], v[88:89], v[90:93]
	v_and_b32_e32 v65, 0x7070707, v33
	v_mfma_f32_4x4x4bf16_1k v[82:85], v[68:69], v[82:83], v[84:87]
	v_lshrrev_b32_e32 v69, 1, v33
	v_and_b32_e32 v69, 0x4040404, v69
	v_perm_b32 v67, s17, v62, v65
	v_perm_b32 v68, s18, v63, v65
	v_or_b32_e32 v69, 0x3020100, v69
	v_perm_b32 v67, v67, v68, v69
	v_perm_b32 v68, s19, v64, v65
	v_perm_b32 v65, s20, v66, v65
	v_perm_b32 v65, v68, v65, v69
	v_perm_b32 v69, v67, v65, s21
	v_perm_b32 v68, v67, v65, s22
	v_and_b32_e32 v65, 0x7c00, v49
	v_and_b32_e32 v67, 0x7c00, v48
	v_and_b32_e32 v86, 0x7c000000, v49
	v_and_b32_e32 v87, 0x7c000000, v48
	v_and_b32_e32 v94, 0xffff, v49
	v_and_b32_e32 v95, 0xffff, v48
	v_and_b32_e32 v93, 0xffff0000, v49
	v_and_b32_e32 v92, 0xffff0000, v48
	v_cmp_eq_u32_e64 s[2:3], 0, v65
	v_cmp_eq_u32_e64 s[6:7], 0, v67
	v_cmp_eq_u32_e64 s[8:9], 0, v86
	v_cmp_eq_u32_e64 s[10:11], 0, v87
	v_cndmask_b32_e64 v65, v94, 0, s[2:3]
	v_cndmask_b32_e64 v67, v95, 0, s[6:7]
	v_cndmask_b32_e64 v86, v93, 0, s[8:9]
	v_cndmask_b32_e64 v94, v92, 0, s[10:11]
	v_pk_mul_f32 v[80:81], v[80:81], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v87, v86, v65
	v_or_b32_e32 v86, v94, v67
	v_lshrrev_b32_e32 v65, 16, v80
	v_lshrrev_b32_e32 v67, 16, v81
	v_pk_mul_f32 v[80:81], v[92:93], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v81, 0xffff0000, v81
	v_and_b32_e32 v80, 0xffff0000, v80
	v_cndmask_b32_e64 v67, 0, v67, s[2:3]
	v_cndmask_b32_e64 v65, 0, v65, s[6:7]
	v_cndmask_b32_e64 v81, 0, v81, s[8:9]
	v_cndmask_b32_e64 v80, 0, v80, s[10:11]
	v_or_b32_e32 v81, v81, v67
	v_or_b32_e32 v80, v80, v65
	v_mfma_f32_4x4x4bf16_1k v[86:89], v[68:69], v[86:87], v[88:91]
	v_lshrrev_b32_e32 v65, 4, v30
	v_mfma_f32_4x4x4bf16_1k v[80:83], v[68:69], v[80:81], v[82:85]
	v_lshrrev_b32_e32 v69, 5, v30
	v_and_b32_e32 v65, 0x7070707, v65
	v_and_b32_e32 v69, 0x4040404, v69
	v_perm_b32 v67, s17, v62, v65
	v_perm_b32 v68, s18, v63, v65
	v_or_b32_e32 v69, 0x3020100, v69
	v_perm_b32 v67, v67, v68, v69
	v_perm_b32 v68, s19, v64, v65
	v_perm_b32 v65, s20, v66, v65
	v_perm_b32 v65, v68, v65, v69
	v_perm_b32 v69, v67, v65, s21
	v_perm_b32 v68, v67, v65, s22
	v_and_b32_e32 v65, 0x7c00, v39
	v_and_b32_e32 v67, 0x7c00, v38
	v_and_b32_e32 v84, 0x7c000000, v39
	v_and_b32_e32 v85, 0x7c000000, v38
	v_and_b32_e32 v92, 0xffff, v39
	v_and_b32_e32 v93, 0xffff, v38
	v_and_b32_e32 v91, 0xffff0000, v39
	v_and_b32_e32 v90, 0xffff0000, v38
	v_cmp_eq_u32_e64 s[2:3], 0, v65
	v_cmp_eq_u32_e64 s[6:7], 0, v67
	v_cmp_eq_u32_e64 s[8:9], 0, v84
	v_cmp_eq_u32_e64 s[10:11], 0, v85
	v_cndmask_b32_e64 v65, v92, 0, s[2:3]
	v_cndmask_b32_e64 v67, v93, 0, s[6:7]
	v_cndmask_b32_e64 v84, v91, 0, s[8:9]
	v_cndmask_b32_e64 v92, v90, 0, s[10:11]
	v_pk_mul_f32 v[76:77], v[76:77], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v85, v84, v65
	v_or_b32_e32 v84, v92, v67
	v_lshrrev_b32_e32 v65, 16, v76
	v_lshrrev_b32_e32 v67, 16, v77
	v_pk_mul_f32 v[76:77], v[90:91], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v77, 0xffff0000, v77
	v_and_b32_e32 v76, 0xffff0000, v76
	v_cndmask_b32_e64 v67, 0, v67, s[2:3]
	v_cndmask_b32_e64 v65, 0, v65, s[6:7]
	v_cndmask_b32_e64 v77, 0, v77, s[8:9]
	v_cndmask_b32_e64 v76, 0, v76, s[10:11]
	v_or_b32_e32 v77, v77, v67
	v_or_b32_e32 v76, v76, v65
	v_mfma_f32_4x4x4bf16_1k v[84:87], v[68:69], v[84:85], v[86:89]
	v_lshrrev_b32_e32 v65, 4, v31
	v_mfma_f32_4x4x4bf16_1k v[80:83], v[68:69], v[76:77], v[80:83]
	v_lshrrev_b32_e32 v69, 5, v31
	v_and_b32_e32 v65, 0x7070707, v65
	v_and_b32_e32 v69, 0x4040404, v69
	v_perm_b32 v67, s17, v62, v65
	v_perm_b32 v68, s18, v63, v65
	v_or_b32_e32 v69, 0x3020100, v69
	v_perm_b32 v67, v67, v68, v69
	v_perm_b32 v68, s19, v64, v65
	v_perm_b32 v65, s20, v66, v65
	v_perm_b32 v65, v68, v65, v69
	v_perm_b32 v69, v67, v65, s21
	v_perm_b32 v68, v67, v65, s22
	v_and_b32_e32 v65, 0x7c00, v41
	v_and_b32_e32 v67, 0x7c00, v40
	v_and_b32_e32 v88, 0x7c000000, v41
	v_and_b32_e32 v89, 0x7c000000, v40
	v_and_b32_e32 v90, 0xffff, v41
	v_and_b32_e32 v91, 0xffff, v40
	v_and_b32_e32 v77, 0xffff0000, v41
	v_and_b32_e32 v76, 0xffff0000, v40
	v_cmp_eq_u32_e64 s[2:3], 0, v65
	v_cmp_eq_u32_e64 s[6:7], 0, v67
	v_cmp_eq_u32_e64 s[8:9], 0, v88
	v_cmp_eq_u32_e64 s[10:11], 0, v89
	v_cndmask_b32_e64 v65, v90, 0, s[2:3]
	v_cndmask_b32_e64 v67, v91, 0, s[6:7]
	v_cndmask_b32_e64 v88, v77, 0, s[8:9]
	v_cndmask_b32_e64 v90, v76, 0, s[10:11]
	v_pk_mul_f32 v[74:75], v[74:75], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v89, v88, v65
	v_or_b32_e32 v88, v90, v67
	v_lshrrev_b32_e32 v65, 16, v74
	v_lshrrev_b32_e32 v67, 16, v75
	v_pk_mul_f32 v[74:75], v[76:77], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v75, 0xffff0000, v75
	v_and_b32_e32 v74, 0xffff0000, v74
	v_cndmask_b32_e64 v67, 0, v67, s[2:3]
	v_cndmask_b32_e64 v65, 0, v65, s[6:7]
	v_cndmask_b32_e64 v75, 0, v75, s[8:9]
	v_cndmask_b32_e64 v74, 0, v74, s[10:11]
	v_or_b32_e32 v75, v75, v67
	v_or_b32_e32 v74, v74, v65
	v_mfma_f32_4x4x4bf16_1k v[84:87], v[68:69], v[88:89], v[84:87]
	v_lshrrev_b32_e32 v65, 4, v32
	v_mfma_f32_4x4x4bf16_1k v[74:77], v[68:69], v[74:75], v[80:83]
	v_lshrrev_b32_e32 v69, 5, v32
	v_and_b32_e32 v65, 0x7070707, v65
	v_and_b32_e32 v69, 0x4040404, v69
	v_perm_b32 v67, s17, v62, v65
	v_perm_b32 v68, s18, v63, v65
	v_or_b32_e32 v69, 0x3020100, v69
	v_perm_b32 v67, v67, v68, v69
	v_perm_b32 v68, s19, v64, v65
	v_perm_b32 v65, s20, v66, v65
	v_perm_b32 v65, v68, v65, v69
	v_perm_b32 v69, v67, v65, s21
	v_perm_b32 v68, v67, v65, s22
	v_and_b32_e32 v65, 0x7c00, v19
	v_and_b32_e32 v67, 0x7c00, v18
	v_and_b32_e32 v80, 0x7c000000, v19
	v_and_b32_e32 v81, 0x7c000000, v18
	v_and_b32_e32 v82, 0xffff, v19
	v_and_b32_e32 v83, 0xffff, v18
	v_and_b32_e32 v89, 0xffff0000, v19
	v_and_b32_e32 v88, 0xffff0000, v18
	v_cmp_eq_u32_e64 s[2:3], 0, v65
	v_cmp_eq_u32_e64 s[6:7], 0, v67
	v_cmp_eq_u32_e64 s[8:9], 0, v80
	v_cmp_eq_u32_e64 s[10:11], 0, v81
	v_cndmask_b32_e64 v65, v82, 0, s[2:3]
	v_cndmask_b32_e64 v67, v83, 0, s[6:7]
	v_cndmask_b32_e64 v80, v89, 0, s[8:9]
	v_cndmask_b32_e64 v82, v88, 0, s[10:11]
	v_pk_mul_f32 v[72:73], v[72:73], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v81, v80, v65
	v_or_b32_e32 v80, v82, v67
	v_lshrrev_b32_e32 v65, 16, v72
	v_lshrrev_b32_e32 v67, 16, v73
	v_pk_mul_f32 v[72:73], v[88:89], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v73, 0xffff0000, v73
	v_and_b32_e32 v72, 0xffff0000, v72
	v_cndmask_b32_e64 v67, 0, v67, s[2:3]
	v_cndmask_b32_e64 v65, 0, v65, s[6:7]
	v_cndmask_b32_e64 v73, 0, v73, s[8:9]
	v_cndmask_b32_e64 v72, 0, v72, s[10:11]
	v_or_b32_e32 v73, v73, v67
	v_or_b32_e32 v72, v72, v65
	v_lshrrev_b32_e32 v65, 4, v33
	v_lshrrev_b32_e32 v67, 5, v33
	v_and_b32_e32 v65, 0x7070707, v65
	v_and_b32_e32 v67, 0x4040404, v67
	v_perm_b32 v62, s17, v62, v65
	v_perm_b32 v63, s18, v63, v65
	v_or_b32_e32 v67, 0x3020100, v67
	v_perm_b32 v62, v62, v63, v67
	v_perm_b32 v63, s19, v64, v65
	v_perm_b32 v64, s20, v66, v65
	v_perm_b32 v63, v63, v64, v67
	v_and_b32_e32 v64, 0x7c000000, v21
	v_and_b32_e32 v65, 0x7c000000, v20
	v_mfma_f32_4x4x4bf16_1k v[80:83], v[68:69], v[80:81], v[84:87]
	v_perm_b32 v67, v62, v63, s21
	v_mfma_f32_4x4x4bf16_1k v[72:75], v[68:69], v[72:73], v[74:77]
	v_perm_b32 v66, v62, v63, s22
	v_and_b32_e32 v63, 0x7c00, v20
	v_and_b32_e32 v69, 0xffff0000, v21
	v_and_b32_e32 v68, 0xffff0000, v20
	v_cmp_eq_u32_e64 s[8:9], 0, v64
	v_cmp_eq_u32_e64 s[10:11], 0, v65
	v_and_b32_e32 v62, 0x7c00, v21
	v_cmp_eq_u32_e64 s[6:7], 0, v63
	v_cndmask_b32_e64 v63, v69, 0, s[8:9]
	v_cndmask_b32_e64 v64, v68, 0, s[10:11]
	v_pk_mul_f32 v[70:71], v[70:71], s[16:17] op_sel_hi:[1,0]
	v_pk_mul_f32 v[68:69], v[68:69], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v76, 0xffff, v21
	v_and_b32_e32 v77, 0xffff, v20
	v_cmp_eq_u32_e64 s[2:3], 0, v62
	v_lshrrev_b32_e32 v70, 16, v70
	v_lshrrev_b32_e32 v71, 16, v71
	v_and_b32_e32 v69, 0xffff0000, v69
	v_and_b32_e32 v68, 0xffff0000, v68
	v_cndmask_b32_e64 v62, v76, 0, s[2:3]
	v_cndmask_b32_e64 v76, v77, 0, s[6:7]
	v_cndmask_b32_e64 v71, 0, v71, s[2:3]
	v_cndmask_b32_e64 v70, 0, v70, s[6:7]
	v_cndmask_b32_e64 v69, 0, v69, s[8:9]
	v_cndmask_b32_e64 v68, 0, v68, s[10:11]
	v_or_b32_e32 v63, v63, v62
	v_or_b32_e32 v62, v64, v76
	v_or_b32_e32 v69, v69, v71
	v_or_b32_e32 v68, v68, v70
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[62:63], v[80:83]
                                        ; implicit-def: $vgpr86_vgpr87
                                        ; implicit-def: $vgpr89
                                        ; implicit-def: $vgpr85
                                        ; implicit-def: $vgpr83
                                        ; implicit-def: $vgpr81
                                        ; implicit-def: $vgpr77
                                        ; implicit-def: $vgpr71
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[66:67], v[68:69], v[72:75]
                                        ; implicit-def: $vgpr75
                                        ; implicit-def: $vgpr73
.LBB0_8:
	s_andn2_saveexec_b64 s[6:7], s[14:15]
	s_cbranch_execz .LBB0_10
; %bb.9:
	s_mov_b32 s8, 0x47800000
	v_and_b32_e32 v63, 0xffff0000, v55
	v_and_b32_e32 v62, 0xffff0000, v54
	v_pk_mul_f32 v[64:65], v[88:89], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v66, 0x7c000000, v55
	v_lshrrev_b32_e32 v64, 16, v64
	v_pk_mul_f32 v[62:63], v[62:63], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v67, 0x7c000000, v54
	v_and_b32_e32 v68, 0x7c00, v55
	v_and_b32_e32 v63, 0xffff0000, v63
	v_cndmask_b32_e32 v64, 0, v64, vcc
	v_cmp_eq_u32_e32 vcc, 0, v66
	v_lshrrev_b32_e32 v65, 16, v65
	v_and_b32_e32 v62, 0xffff0000, v62
	v_cmp_eq_u32_e64 s[2:3], 0, v68
	v_cndmask_b32_e32 v63, 0, v63, vcc
	v_cmp_eq_u32_e32 vcc, 0, v67
	v_cndmask_b32_e64 v65, 0, v65, s[2:3]
	v_cndmask_b32_e32 v62, 0, v62, vcc
	v_or_b32_e32 v63, v63, v65
	v_or_b32_e32 v62, v62, v64
	s_mov_b32 s2, 0x42424242
	v_mov_b32_e32 v64, 0x4241413f
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[86:87], v[62:63], 0
	v_lshrrev_b32_e32 v87, 1, v31
	v_and_b32_e32 v62, 0x7070707, v31
	s_mov_b32 s3, 0xc1c1c2c2
	v_mov_b32_e32 v88, 0xc2c2c2c2
	v_and_b32_e32 v87, 0x4040404, v87
	v_perm_b32 v63, s2, v64, v62
	v_perm_b32 v86, s3, v88, v62
	v_or_b32_e32 v87, 0x3020100, v87
	s_mov_b32 s9, 0xe2b28a54
	v_mov_b32_e32 v89, 0x18c85080
	s_mov_b32 s10, 0x20b00c44
	v_mov_b32_e32 v90, 0x82a6d0fe
	v_perm_b32 v86, v63, v86, v87
	v_perm_b32 v63, s9, v89, v62
	v_perm_b32 v62, s10, v90, v62
	v_perm_b32 v62, v63, v62, v87
	s_mov_b32 s11, 0x7030602
	s_mov_b32 s14, 0x5010400
	v_and_b32_e32 v91, 0x7c00, v57
	v_pk_mul_f32 v[84:85], v[84:85], s[8:9] op_sel_hi:[1,0]
	v_perm_b32 v63, v86, v62, s11
	v_perm_b32 v62, v86, v62, s14
	v_and_b32_e32 v92, 0x7c00, v56
	v_and_b32_e32 v87, 0xffff0000, v57
	v_and_b32_e32 v86, 0xffff0000, v56
	v_lshrrev_b32_e32 v96, 16, v85
	v_cmp_eq_u32_e32 vcc, 0, v91
	v_and_b32_e32 v93, 0x7c000000, v57
	v_lshrrev_b32_e32 v95, 16, v84
	v_pk_mul_f32 v[84:85], v[86:87], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v86, 0, v96, vcc
	v_cmp_eq_u32_e32 vcc, 0, v92
	v_and_b32_e32 v94, 0x7c000000, v56
	v_and_b32_e32 v85, 0xffff0000, v85
	v_cndmask_b32_e32 v87, 0, v95, vcc
	v_cmp_eq_u32_e32 vcc, 0, v93
	v_and_b32_e32 v84, 0xffff0000, v84
	v_cndmask_b32_e32 v85, 0, v85, vcc
	v_cmp_eq_u32_e32 vcc, 0, v94
	v_cndmask_b32_e32 v84, 0, v84, vcc
	v_or_b32_e32 v85, v85, v86
	v_or_b32_e32 v84, v84, v87
	v_and_b32_e32 v86, 0x7c00, v47
	v_pk_mul_f32 v[82:83], v[82:83], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[62:63], v[84:85], v[66:69]
	v_lshrrev_b32_e32 v85, 1, v32
	v_and_b32_e32 v62, 0x7070707, v32
	v_and_b32_e32 v85, 0x4040404, v85
	v_perm_b32 v63, s2, v64, v62
	v_perm_b32 v84, s3, v88, v62
	v_or_b32_e32 v85, 0x3020100, v85
	v_perm_b32 v84, v63, v84, v85
	v_perm_b32 v63, s9, v89, v62
	v_perm_b32 v62, s10, v90, v62
	v_perm_b32 v62, v63, v62, v85
	v_perm_b32 v63, v84, v62, s11
	v_perm_b32 v62, v84, v62, s14
	v_and_b32_e32 v87, 0x7c00, v46
	v_and_b32_e32 v85, 0xffff0000, v47
	v_and_b32_e32 v84, 0xffff0000, v46
	v_lshrrev_b32_e32 v94, 16, v83
	v_cmp_eq_u32_e32 vcc, 0, v86
	v_and_b32_e32 v91, 0x7c000000, v47
	v_lshrrev_b32_e32 v93, 16, v82
	v_pk_mul_f32 v[82:83], v[84:85], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v84, 0, v94, vcc
	v_cmp_eq_u32_e32 vcc, 0, v87
	v_and_b32_e32 v92, 0x7c000000, v46
	v_and_b32_e32 v83, 0xffff0000, v83
	v_cndmask_b32_e32 v85, 0, v93, vcc
	v_cmp_eq_u32_e32 vcc, 0, v91
	v_and_b32_e32 v82, 0xffff0000, v82
	v_cndmask_b32_e32 v83, 0, v83, vcc
	v_cmp_eq_u32_e32 vcc, 0, v92
	v_cndmask_b32_e32 v82, 0, v82, vcc
	v_or_b32_e32 v83, v83, v84
	v_or_b32_e32 v82, v82, v85
	v_and_b32_e32 v84, 0x7c00, v49
	v_pk_mul_f32 v[80:81], v[80:81], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[62:63], v[82:83], v[66:69]
	v_lshrrev_b32_e32 v83, 1, v33
	v_and_b32_e32 v62, 0x7070707, v33
	v_and_b32_e32 v83, 0x4040404, v83
	v_perm_b32 v63, s2, v64, v62
	v_perm_b32 v82, s3, v88, v62
	v_or_b32_e32 v83, 0x3020100, v83
	v_perm_b32 v82, v63, v82, v83
	v_perm_b32 v63, s9, v89, v62
	v_perm_b32 v62, s10, v90, v62
	v_perm_b32 v62, v63, v62, v83
	v_perm_b32 v63, v82, v62, s11
	v_perm_b32 v62, v82, v62, s14
	v_and_b32_e32 v85, 0x7c00, v48
	v_and_b32_e32 v83, 0xffff0000, v49
	v_and_b32_e32 v82, 0xffff0000, v48
	v_lshrrev_b32_e32 v92, 16, v81
	v_cmp_eq_u32_e32 vcc, 0, v84
	v_and_b32_e32 v86, 0x7c000000, v49
	v_lshrrev_b32_e32 v91, 16, v80
	v_pk_mul_f32 v[80:81], v[82:83], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v82, 0, v92, vcc
	v_cmp_eq_u32_e32 vcc, 0, v85
	v_and_b32_e32 v87, 0x7c000000, v48
	v_and_b32_e32 v81, 0xffff0000, v81
	v_cndmask_b32_e32 v83, 0, v91, vcc
	v_cmp_eq_u32_e32 vcc, 0, v86
	v_and_b32_e32 v80, 0xffff0000, v80
	v_cndmask_b32_e32 v81, 0, v81, vcc
	v_cmp_eq_u32_e32 vcc, 0, v87
	v_cndmask_b32_e32 v80, 0, v80, vcc
	v_or_b32_e32 v81, v81, v82
	v_or_b32_e32 v80, v80, v83
	v_and_b32_e32 v82, 0x7c00, v39
	v_pk_mul_f32 v[76:77], v[76:77], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[62:63], v[80:81], v[66:69]
	v_lshrrev_b32_e32 v62, 4, v30
	v_lshrrev_b32_e32 v81, 5, v30
	v_and_b32_e32 v62, 0x7070707, v62
	v_and_b32_e32 v81, 0x4040404, v81
	v_perm_b32 v63, s2, v64, v62
	v_perm_b32 v80, s3, v88, v62
	v_or_b32_e32 v81, 0x3020100, v81
	v_perm_b32 v80, v63, v80, v81
	v_perm_b32 v63, s9, v89, v62
	v_perm_b32 v62, s10, v90, v62
	v_perm_b32 v62, v63, v62, v81
	v_perm_b32 v63, v80, v62, s11
	v_perm_b32 v62, v80, v62, s14
	v_and_b32_e32 v83, 0x7c00, v38
	v_and_b32_e32 v81, 0xffff0000, v39
	v_and_b32_e32 v80, 0xffff0000, v38
	v_lshrrev_b32_e32 v87, 16, v77
	v_cmp_eq_u32_e32 vcc, 0, v82
	v_and_b32_e32 v84, 0x7c000000, v39
	v_lshrrev_b32_e32 v86, 16, v76
	v_pk_mul_f32 v[76:77], v[80:81], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v80, 0, v87, vcc
	v_cmp_eq_u32_e32 vcc, 0, v83
	v_and_b32_e32 v85, 0x7c000000, v38
	v_and_b32_e32 v77, 0xffff0000, v77
	v_cndmask_b32_e32 v81, 0, v86, vcc
	v_cmp_eq_u32_e32 vcc, 0, v84
	v_and_b32_e32 v76, 0xffff0000, v76
	v_cndmask_b32_e32 v77, 0, v77, vcc
	v_cmp_eq_u32_e32 vcc, 0, v85
	v_cndmask_b32_e32 v76, 0, v76, vcc
	v_or_b32_e32 v77, v77, v80
	v_or_b32_e32 v76, v76, v81
	v_and_b32_e32 v80, 0x7c00, v41
	v_pk_mul_f32 v[74:75], v[74:75], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[62:63], v[76:77], v[66:69]
	v_lshrrev_b32_e32 v62, 4, v31
	v_lshrrev_b32_e32 v77, 5, v31
	v_and_b32_e32 v62, 0x7070707, v62
	v_and_b32_e32 v77, 0x4040404, v77
	v_perm_b32 v63, s2, v64, v62
	v_perm_b32 v76, s3, v88, v62
	v_or_b32_e32 v77, 0x3020100, v77
	v_perm_b32 v76, v63, v76, v77
	v_perm_b32 v63, s9, v89, v62
	v_perm_b32 v62, s10, v90, v62
	v_perm_b32 v62, v63, v62, v77
	v_perm_b32 v63, v76, v62, s11
	v_perm_b32 v62, v76, v62, s14
	v_and_b32_e32 v81, 0x7c00, v40
	v_and_b32_e32 v77, 0xffff0000, v41
	v_and_b32_e32 v76, 0xffff0000, v40
	v_lshrrev_b32_e32 v85, 16, v75
	v_cmp_eq_u32_e32 vcc, 0, v80
	v_and_b32_e32 v82, 0x7c000000, v41
	v_lshrrev_b32_e32 v84, 16, v74
	v_pk_mul_f32 v[74:75], v[76:77], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v76, 0, v85, vcc
	v_cmp_eq_u32_e32 vcc, 0, v81
	v_and_b32_e32 v83, 0x7c000000, v40
	v_and_b32_e32 v75, 0xffff0000, v75
	v_cndmask_b32_e32 v77, 0, v84, vcc
	v_cmp_eq_u32_e32 vcc, 0, v82
	v_and_b32_e32 v74, 0xffff0000, v74
	v_cndmask_b32_e32 v75, 0, v75, vcc
	v_cmp_eq_u32_e32 vcc, 0, v83
	v_cndmask_b32_e32 v74, 0, v74, vcc
	v_or_b32_e32 v75, v75, v76
	v_or_b32_e32 v74, v74, v77
	v_and_b32_e32 v76, 0x7c00, v19
	v_pk_mul_f32 v[72:73], v[72:73], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[62:63], v[74:75], v[66:69]
	v_lshrrev_b32_e32 v62, 4, v32
	v_lshrrev_b32_e32 v75, 5, v32
	v_and_b32_e32 v62, 0x7070707, v62
	v_and_b32_e32 v75, 0x4040404, v75
	v_perm_b32 v63, s2, v64, v62
	v_perm_b32 v74, s3, v88, v62
	v_or_b32_e32 v75, 0x3020100, v75
	v_perm_b32 v74, v63, v74, v75
	v_perm_b32 v63, s9, v89, v62
	v_perm_b32 v62, s10, v90, v62
	v_perm_b32 v62, v63, v62, v75
	v_perm_b32 v63, v74, v62, s11
	v_perm_b32 v62, v74, v62, s14
	v_and_b32_e32 v77, 0x7c00, v18
	v_and_b32_e32 v75, 0xffff0000, v19
	v_and_b32_e32 v74, 0xffff0000, v18
	v_lshrrev_b32_e32 v83, 16, v73
	v_cmp_eq_u32_e32 vcc, 0, v76
	v_and_b32_e32 v80, 0x7c000000, v19
	v_lshrrev_b32_e32 v82, 16, v72
	v_pk_mul_f32 v[72:73], v[74:75], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v74, 0, v83, vcc
	v_cmp_eq_u32_e32 vcc, 0, v77
	v_and_b32_e32 v81, 0x7c000000, v18
	v_and_b32_e32 v73, 0xffff0000, v73
	v_cndmask_b32_e32 v75, 0, v82, vcc
	v_cmp_eq_u32_e32 vcc, 0, v80
	v_and_b32_e32 v72, 0xffff0000, v72
	v_cndmask_b32_e32 v73, 0, v73, vcc
	v_cmp_eq_u32_e32 vcc, 0, v81
	v_cndmask_b32_e32 v72, 0, v72, vcc
	v_or_b32_e32 v73, v73, v74
	v_or_b32_e32 v72, v72, v75
	v_pk_mul_f32 v[70:71], v[70:71], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v74, 0x7c00, v20
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[62:63], v[72:73], v[66:69]
	v_lshrrev_b32_e32 v62, 4, v33
	v_lshrrev_b32_e32 v72, 5, v33
	v_and_b32_e32 v62, 0x7070707, v62
	v_and_b32_e32 v72, 0x4040404, v72
	v_perm_b32 v63, s2, v64, v62
	v_perm_b32 v64, s3, v88, v62
	v_or_b32_e32 v72, 0x3020100, v72
	v_perm_b32 v64, v63, v64, v72
	v_perm_b32 v63, s9, v89, v62
	v_perm_b32 v62, s10, v90, v62
	v_perm_b32 v62, v63, v62, v72
	v_perm_b32 v63, v64, v62, s11
	v_perm_b32 v62, v64, v62, s14
	v_and_b32_e32 v64, 0x7c00, v21
	v_and_b32_e32 v73, 0xffff0000, v21
	v_and_b32_e32 v72, 0xffff0000, v20
	v_lshrrev_b32_e32 v80, 16, v71
	v_cmp_eq_u32_e32 vcc, 0, v64
	v_and_b32_e32 v75, 0x7c000000, v21
	v_lshrrev_b32_e32 v77, 16, v70
	v_pk_mul_f32 v[70:71], v[72:73], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v64, 0, v80, vcc
	v_cmp_eq_u32_e32 vcc, 0, v74
	v_and_b32_e32 v76, 0x7c000000, v20
	v_and_b32_e32 v71, 0xffff0000, v71
	v_cndmask_b32_e32 v72, 0, v77, vcc
	v_cmp_eq_u32_e32 vcc, 0, v75
	v_and_b32_e32 v70, 0xffff0000, v70
	v_cndmask_b32_e32 v71, 0, v71, vcc
	v_cmp_eq_u32_e32 vcc, 0, v76
	v_cndmask_b32_e32 v70, 0, v70, vcc
	v_or_b32_e32 v71, v71, v64
	v_or_b32_e32 v70, v70, v72
	v_mov_b32_e32 v65, 0
	v_mov_b32_e32 v64, v65
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[62:63], v[70:71], v[66:69]
	v_mov_b32_e32 v63, v65
	v_mov_b32_e32 v62, v65
.LBB0_10:
	s_or_b64 exec, exec, s[6:7]
.LBB0_11:
	s_or_b64 exec, exec, s[12:13]
	s_waitcnt vmcnt(4)
	v_pk_mov_b32 v[70:71], v[58:59], v[58:59] op_sel:[1,0]
	v_and_b32_e32 v70, 0x7c00, v70
	v_cmp_ne_u16_e64 s[2:3], 0, v70
	v_and_b32_e32 v70, 0x7c00, v60
	v_cmp_ne_u16_e64 s[6:7], 0, v70
	v_and_b32_e32 v70, 0x7c00, v61
	v_cmp_ne_u16_e64 s[8:9], 0, v70
	v_and_b32_e32 v70, 0x7c00, v50
	v_cmp_ne_u16_e64 s[10:11], 0, v70
	v_and_b32_e32 v70, 0x7c00, v51
	v_cmp_ne_u16_e64 s[12:13], 0, v70
	v_and_b32_e32 v70, 0x7c00, v52
	v_lshrrev_b32_e32 v87, 16, v58
	v_cmp_ne_u16_e64 s[14:15], 0, v70
	v_and_b32_e32 v70, 0x7c00, v53
	v_and_b32_e32 v71, 0x7c00, v58
	v_cmp_ne_u16_e64 s[16:17], 0, v70
	v_and_b32_e32 v70, 0x7c00, v87
	v_cmp_ne_u16_e32 vcc, 0, v71
	v_lshrrev_b32_e32 v86, 16, v59
	v_cmp_ne_u16_e64 s[18:19], 0, v70
	s_and_b64 s[18:19], vcc, s[18:19]
	v_and_b32_e32 v70, 0x7c00, v86
	v_lshrrev_b32_e32 v85, 16, v60
	s_and_b64 s[2:3], s[2:3], s[18:19]
	v_cmp_ne_u16_e32 vcc, 0, v70
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v70, 0x7c00, v85
	v_lshrrev_b32_e32 v80, 16, v61
	s_and_b64 s[2:3], s[6:7], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v70
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v70, 0x7c00, v80
	v_lshrrev_b32_e32 v82, 16, v50
	s_and_b64 s[2:3], s[8:9], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v70
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v70, 0x7c00, v82
	v_lshrrev_b32_e32 v84, 16, v51
	s_and_b64 s[2:3], s[10:11], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v70
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v70, 0x7c00, v84
	v_lshrrev_b32_e32 v81, 16, v52
	s_and_b64 s[2:3], s[12:13], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v70
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v70, 0x7c00, v81
	v_lshrrev_b32_e32 v83, 16, v53
	s_and_b64 s[2:3], s[14:15], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v70
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v70, 0x7c00, v83
	s_and_b64 s[2:3], s[16:17], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v70
	v_and_b32_e32 v70, 0x7c00, v42
	s_and_b64 s[2:3], vcc, s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v70
	v_and_b32_e32 v70, 0x7c00, v43
	s_and_b64 s[18:19], vcc, s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v70
	v_and_b32_e32 v70, 0x7c00, v44
	v_cmp_ne_u16_e64 s[2:3], 0, v70
	v_and_b32_e32 v70, 0x7c00, v45
	v_cmp_ne_u16_e64 s[6:7], 0, v70
	v_and_b32_e32 v70, 0x7c00, v22
	v_cmp_ne_u16_e64 s[8:9], 0, v70
	v_and_b32_e32 v70, 0x7c00, v23
	v_cmp_ne_u16_e64 s[10:11], 0, v70
	v_and_b32_e32 v70, 0x7c00, v24
	v_lshrrev_b32_e32 v92, 16, v42
	v_cmp_ne_u16_e64 s[12:13], 0, v70
	v_and_b32_e32 v70, 0x7c00, v25
	v_cmp_ne_u16_e64 s[14:15], 0, v70
	v_and_b32_e32 v70, 0x7c00, v92
	v_lshrrev_b32_e32 v91, 16, v43
	v_cmp_ne_u16_e64 s[16:17], 0, v70
	s_and_b64 s[16:17], s[16:17], s[18:19]
	v_and_b32_e32 v70, 0x7c00, v91
	v_lshrrev_b32_e32 v90, 16, v44
	s_and_b64 s[16:17], vcc, s[16:17]
	v_cmp_ne_u16_e32 vcc, 0, v70
	s_and_b64 s[16:17], vcc, s[16:17]
	v_and_b32_e32 v70, 0x7c00, v90
	s_movk_i32 s20, 0x7c00
	s_and_b64 s[2:3], s[2:3], s[16:17]
	v_cmp_ne_u16_e32 vcc, 0, v70
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_sdwa v70, v45, s20 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	s_and_b64 s[2:3], s[6:7], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v70
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_sdwa v70, v22, s20 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshrrev_b32_e32 v88, 16, v23
	s_and_b64 s[2:3], s[8:9], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v70
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v70, 0x7c00, v88
	s_and_b64 s[2:3], s[10:11], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v70
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_sdwa v70, v24, s20 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshrrev_b32_e32 v89, 16, v25
	s_and_b64 s[2:3], s[12:13], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v70
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v70, 0x7c00, v89
	s_and_b64 s[2:3], s[14:15], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v70
	s_and_b64 s[2:3], vcc, s[2:3]
                                        ; implicit-def: $vgpr73
	s_and_saveexec_b64 s[6:7], s[2:3]
	s_xor_b64 s[2:3], exec, s[6:7]
	s_cbranch_execz .LBB0_13
; %bb.12:
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v73, 1, v34
	v_and_b32_e32 v70, 0x7070707, v34
	s_mov_b32 s6, 0x42424242
	v_mov_b32_e32 v76, 0x4241413f
	s_mov_b32 s7, 0xc1c1c2c2
	v_mov_b32_e32 v77, 0xc2c2c2c2
	v_and_b32_e32 v73, 0x4040404, v73
	v_perm_b32 v71, s6, v76, v70
	v_perm_b32 v72, s7, v77, v70
	v_or_b32_e32 v73, 0x3020100, v73
	s_mov_b32 s8, 0xe2b28a54
	v_mov_b32_e32 v80, 0x18c85080
	s_mov_b32 s9, 0x20b00c44
	v_mov_b32_e32 v81, 0x82a6d0fe
	v_lshrrev_b32_e32 v83, 1, v35
	v_perm_b32 v72, v71, v72, v73
	v_perm_b32 v71, s8, v80, v70
	v_perm_b32 v70, s9, v81, v70
	v_and_b32_e32 v74, 0x7070707, v35
	v_and_b32_e32 v83, 0x4040404, v83
	v_perm_b32 v70, v71, v70, v73
	s_mov_b32 s10, 0x7030602
	s_mov_b32 s11, 0x5010400
	v_perm_b32 v75, s6, v76, v74
	v_perm_b32 v82, s7, v77, v74
	v_or_b32_e32 v83, 0x3020100, v83
	v_perm_b32 v71, v72, v70, s10
	v_perm_b32 v70, v72, v70, s11
	v_perm_b32 v82, v75, v82, v83
	v_perm_b32 v75, s8, v80, v74
	v_perm_b32 v74, s9, v81, v74
	v_perm_b32 v74, v75, v74, v83
	v_perm_b32 v75, v82, v74, s10
	v_perm_b32 v74, v82, v74, s11
	v_mfma_f32_4x4x4bf16_1k v[70:73], v[70:71], v[58:59], 0
	v_lshrrev_b32_e32 v83, 1, v36
	v_mfma_f32_4x4x4bf16_1k v[70:73], v[74:75], v[60:61], v[70:73]
	v_and_b32_e32 v74, 0x7070707, v36
	v_and_b32_e32 v83, 0x4040404, v83
	v_perm_b32 v75, s6, v76, v74
	v_perm_b32 v82, s7, v77, v74
	v_or_b32_e32 v83, 0x3020100, v83
	v_perm_b32 v82, v75, v82, v83
	v_perm_b32 v75, s8, v80, v74
	v_perm_b32 v74, s9, v81, v74
	v_perm_b32 v74, v75, v74, v83
	v_perm_b32 v75, v82, v74, s10
	v_perm_b32 v74, v82, v74, s11
	v_lshrrev_b32_e32 v83, 1, v37
	v_and_b32_e32 v83, 0x4040404, v83
	v_mfma_f32_4x4x4bf16_1k v[70:73], v[74:75], v[50:51], v[70:73]
	v_and_b32_e32 v74, 0x7070707, v37
	v_perm_b32 v75, s6, v76, v74
	v_perm_b32 v82, s7, v77, v74
	v_or_b32_e32 v83, 0x3020100, v83
	v_perm_b32 v82, v75, v82, v83
	v_perm_b32 v75, s8, v80, v74
	v_perm_b32 v74, s9, v81, v74
	v_perm_b32 v74, v75, v74, v83
	v_perm_b32 v75, v82, v74, s10
	v_perm_b32 v74, v82, v74, s11
	v_lshrrev_b32_e32 v83, 5, v34
	v_and_b32_e32 v83, 0x4040404, v83
	v_mfma_f32_4x4x4bf16_1k v[70:73], v[74:75], v[52:53], v[70:73]
	v_lshrrev_b32_e32 v74, 4, v34
	v_and_b32_e32 v74, 0x7070707, v74
	v_perm_b32 v75, s6, v76, v74
	v_perm_b32 v82, s7, v77, v74
	v_or_b32_e32 v83, 0x3020100, v83
	v_perm_b32 v82, v75, v82, v83
	v_perm_b32 v75, s8, v80, v74
	v_perm_b32 v74, s9, v81, v74
	v_perm_b32 v74, v75, v74, v83
	v_perm_b32 v75, v82, v74, s10
	v_perm_b32 v74, v82, v74, s11
	v_lshrrev_b32_e32 v83, 5, v35
	v_and_b32_e32 v83, 0x4040404, v83
	v_mfma_f32_4x4x4bf16_1k v[70:73], v[74:75], v[42:43], v[70:73]
	v_lshrrev_b32_e32 v74, 4, v35
	v_and_b32_e32 v74, 0x7070707, v74
	v_perm_b32 v75, s6, v76, v74
	v_perm_b32 v82, s7, v77, v74
	v_or_b32_e32 v83, 0x3020100, v83
	v_perm_b32 v82, v75, v82, v83
	v_perm_b32 v75, s8, v80, v74
	v_perm_b32 v74, s9, v81, v74
	v_perm_b32 v74, v75, v74, v83
	v_perm_b32 v75, v82, v74, s10
	v_perm_b32 v74, v82, v74, s11
	v_lshrrev_b32_e32 v83, 5, v36
	v_and_b32_e32 v83, 0x4040404, v83
	v_mfma_f32_4x4x4bf16_1k v[70:73], v[74:75], v[44:45], v[70:73]
	v_lshrrev_b32_e32 v74, 4, v36
	v_and_b32_e32 v74, 0x7070707, v74
	v_perm_b32 v75, s6, v76, v74
	v_perm_b32 v82, s7, v77, v74
	v_or_b32_e32 v83, 0x3020100, v83
	v_perm_b32 v82, v75, v82, v83
	v_perm_b32 v75, s8, v80, v74
	v_perm_b32 v74, s9, v81, v74
	v_perm_b32 v74, v75, v74, v83
	v_perm_b32 v75, v82, v74, s10
	v_perm_b32 v74, v82, v74, s11
                                        ; implicit-def: $vgpr83
                                        ; implicit-def: $vgpr84
                                        ; implicit-def: $vgpr82
                                        ; implicit-def: $vgpr85
                                        ; implicit-def: $vgpr86
                                        ; implicit-def: $vgpr87
                                        ; implicit-def: $vgpr89
                                        ; implicit-def: $vgpr88
                                        ; implicit-def: $vgpr90
                                        ; implicit-def: $vgpr91
                                        ; implicit-def: $vgpr92
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[70:73], v[74:75], v[22:23], v[70:73]
	v_lshrrev_b32_e32 v74, 4, v37
	v_and_b32_e32 v74, 0x7070707, v74
	v_perm_b32 v75, s6, v76, v74
	v_perm_b32 v76, s7, v77, v74
	v_lshrrev_b32_e32 v77, 5, v37
	v_and_b32_e32 v77, 0x4040404, v77
	v_or_b32_e32 v77, 0x3020100, v77
	v_perm_b32 v76, v75, v76, v77
	v_perm_b32 v75, s8, v80, v74
	v_perm_b32 v74, s9, v81, v74
	v_perm_b32 v74, v75, v74, v77
	v_perm_b32 v75, v76, v74, s10
	v_perm_b32 v74, v76, v74, s11
                                        ; implicit-def: $vgpr81
                                        ; implicit-def: $vgpr80
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[70:73], v[74:75], v[24:25], v[70:73]
.LBB0_13:
	s_or_saveexec_b64 s[12:13], s[2:3]
	v_mov_b32_e32 v74, 0
	v_mov_b32_e32 v75, 0
	v_mov_b32_e32 v76, 0
	v_mov_b32_e32 v77, 0
	s_xor_b64 exec, exec, s[12:13]
	s_cbranch_execz .LBB0_19
; %bb.14:
	s_mov_b32 s2, 0x5040100
	v_or3_b32 v84, v88, v51, v84
	v_perm_b32 v70, v25, v24, s2
	v_perm_b32 v71, v23, v22, s2
	v_perm_b32 v72, v45, v44, s2
	v_or_b32_sdwa v75, v24, v52 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or3_b32 v86, v91, v58, v86
	v_lshlrev_b32_e32 v84, 16, v84
	v_perm_b32 v73, v43, v42, s2
	v_or_b32_sdwa v76, v22, v50 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshlrev_b32_e32 v86, 16, v86
	v_or_b32_e32 v84, v84, v71
	v_or3_b32 v75, v75, v81, v70
	v_or_b32_e32 v70, v72, v70
	v_or_b32_sdwa v74, v45, v61 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or3_b32 v71, v76, v82, v71
	v_or3_b32 v76, v86, v73, v84
	v_lshrrev_b32_e32 v70, 16, v70
	v_or3_b32 v77, v89, v53, v83
	v_or3_b32 v83, v92, v59, v87
	v_or3_b32 v85, v90, v60, v85
	v_lshrrev_b32_e32 v76, 16, v76
	v_or3_b32 v70, v74, v80, v70
	v_or3_b32 v75, v85, v72, v75
	v_or3_b32 v71, v83, v73, v71
	v_or3_b32 v70, v70, v77, v76
	v_or3_b32 v70, v71, v75, v70
	v_and_b32_e32 v70, 0x7c00, v70
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v75, 1, v34
	v_cmp_ne_u16_e64 s[2:3], 0, v70
	v_and_b32_e32 v73, 0x7070707, v34
	s_mov_b32 s17, 0x42424242
	v_mov_b32_e32 v70, 0x4241413f
	s_mov_b32 s18, 0xc1c1c2c2
	v_mov_b32_e32 v71, 0xc2c2c2c2
	v_and_b32_e32 v75, 0x4040404, v75
	v_perm_b32 v72, s17, v70, v73
	v_perm_b32 v74, s18, v71, v73
	v_or_b32_e32 v75, 0x3020100, v75
	v_perm_b32 v76, v72, v74, v75
	s_mov_b32 s19, 0xe2b28a54
	v_mov_b32_e32 v72, 0x18c85080
	s_mov_b32 s20, 0x20b00c44
	v_mov_b32_e32 v74, 0x82a6d0fe
	v_perm_b32 v77, s19, v72, v73
	v_perm_b32 v73, s20, v74, v73
	v_perm_b32 v73, v77, v73, v75
	s_mov_b32 s21, 0x7030602
	s_mov_b32 s22, 0x5010400
	v_perm_b32 v95, v76, v73, s21
	v_perm_b32 v94, v76, v73, s22
	v_and_b32_e32 v73, 0x7c00, v58
	v_cmp_eq_u32_e32 vcc, 0, v73
	v_lshlrev_b32_e32 v97, 16, v59
	v_lshlrev_b32_e32 v96, 16, v58
	v_lshlrev_b32_e32 v93, 16, v61
	v_lshlrev_b32_e32 v92, 16, v60
	v_lshlrev_b32_e32 v91, 16, v51
	v_lshlrev_b32_e32 v90, 16, v50
	v_lshlrev_b32_e32 v89, 16, v53
	v_lshlrev_b32_e32 v88, 16, v52
	v_lshlrev_b32_e32 v87, 16, v43
	v_lshlrev_b32_e32 v86, 16, v42
	v_lshlrev_b32_e32 v85, 16, v45
	v_lshlrev_b32_e32 v84, 16, v44
	v_lshlrev_b32_e32 v83, 16, v23
	v_lshlrev_b32_e32 v82, 16, v22
	v_lshlrev_b32_e32 v81, 16, v25
	v_lshlrev_b32_e32 v80, 16, v24
                                        ; implicit-def: $vgpr73
                                        ; implicit-def: $vgpr77
	s_and_saveexec_b64 s[6:7], s[2:3]
	s_xor_b64 s[14:15], exec, s[6:7]
	s_cbranch_execz .LBB0_16
; %bb.15:
	v_and_b32_e32 v73, 0x7c000000, v59
	v_and_b32_e32 v75, 0x7c000000, v58
	v_and_b32_e32 v101, 0x7c00, v59
	v_and_b32_e32 v76, 0xffff, v58
	v_cndmask_b32_e64 v102, v76, 0, vcc
	v_and_b32_e32 v77, 0xffff0000, v59
	v_and_b32_e32 v76, 0xffff0000, v58
	v_and_b32_e32 v103, 0xffff, v59
	v_cmp_eq_u32_e64 s[2:3], 0, v101
	v_cmp_eq_u32_e64 s[6:7], 0, v75
	v_cmp_eq_u32_e64 s[8:9], 0, v73
	s_mov_b32 s16, 0x47800000
	v_cndmask_b32_e64 v101, v103, 0, s[2:3]
	v_cndmask_b32_e64 v75, v76, 0, s[6:7]
	v_cndmask_b32_e64 v73, v77, 0, s[8:9]
	v_pk_mul_f32 v[96:97], v[96:97], s[16:17] op_sel_hi:[1,0]
	v_pk_mul_f32 v[76:77], v[76:77], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v102, v75, v102
	v_or_b32_e32 v103, v73, v101
	v_lshrrev_b32_e32 v73, 16, v96
	v_lshrrev_b32_e32 v75, 16, v97
	v_and_b32_e32 v77, 0xffff0000, v77
	v_and_b32_e32 v76, 0xffff0000, v76
	v_cndmask_b32_e64 v75, 0, v75, s[2:3]
	v_cndmask_b32_e32 v73, 0, v73, vcc
	v_cndmask_b32_e64 v77, 0, v77, s[8:9]
	v_cndmask_b32_e64 v76, 0, v76, s[6:7]
	v_or_b32_e32 v77, v77, v75
	v_or_b32_e32 v76, v76, v73
	v_mfma_f32_4x4x4bf16_1k v[102:105], v[94:95], v[102:103], 0
	v_and_b32_e32 v73, 0x7070707, v35
	v_mfma_f32_4x4x4bf16_1k v[94:97], v[94:95], v[76:77], 0
	v_lshrrev_b32_e32 v77, 1, v35
	v_and_b32_e32 v77, 0x4040404, v77
	v_perm_b32 v75, s17, v70, v73
	v_perm_b32 v76, s18, v71, v73
	v_or_b32_e32 v77, 0x3020100, v77
	v_perm_b32 v75, v75, v76, v77
	v_perm_b32 v76, s19, v72, v73
	v_perm_b32 v73, s20, v74, v73
	v_perm_b32 v73, v76, v73, v77
	v_perm_b32 v77, v75, v73, s21
	v_perm_b32 v76, v75, v73, s22
	v_and_b32_e32 v73, 0x7c00, v61
	v_and_b32_e32 v75, 0x7c00, v60
	v_and_b32_e32 v101, 0x7c000000, v61
	v_and_b32_e32 v108, 0x7c000000, v60
	v_and_b32_e32 v109, 0xffff, v61
	v_and_b32_e32 v110, 0xffff, v60
	v_and_b32_e32 v107, 0xffff0000, v61
	v_and_b32_e32 v106, 0xffff0000, v60
	v_cmp_eq_u32_e64 s[2:3], 0, v73
	v_cmp_eq_u32_e64 s[6:7], 0, v75
	v_cmp_eq_u32_e64 s[8:9], 0, v101
	v_cmp_eq_u32_e64 s[10:11], 0, v108
	v_cndmask_b32_e64 v73, v109, 0, s[2:3]
	v_cndmask_b32_e64 v75, v110, 0, s[6:7]
	v_cndmask_b32_e64 v101, v107, 0, s[8:9]
	v_cndmask_b32_e64 v108, v106, 0, s[10:11]
	v_pk_mul_f32 v[92:93], v[92:93], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v109, v101, v73
	v_or_b32_e32 v108, v108, v75
	v_lshrrev_b32_e32 v73, 16, v92
	v_lshrrev_b32_e32 v75, 16, v93
	v_pk_mul_f32 v[92:93], v[106:107], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v93, 0xffff0000, v93
	v_and_b32_e32 v92, 0xffff0000, v92
	v_cndmask_b32_e64 v75, 0, v75, s[2:3]
	v_cndmask_b32_e64 v73, 0, v73, s[6:7]
	v_cndmask_b32_e64 v93, 0, v93, s[8:9]
	v_cndmask_b32_e64 v92, 0, v92, s[10:11]
	v_or_b32_e32 v93, v93, v75
	v_or_b32_e32 v92, v92, v73
	v_mfma_f32_4x4x4bf16_1k v[102:105], v[76:77], v[108:109], v[102:105]
	v_and_b32_e32 v73, 0x7070707, v36
	v_mfma_f32_4x4x4bf16_1k v[92:95], v[76:77], v[92:93], v[94:97]
	v_lshrrev_b32_e32 v77, 1, v36
	v_and_b32_e32 v77, 0x4040404, v77
	v_perm_b32 v75, s17, v70, v73
	v_perm_b32 v76, s18, v71, v73
	v_or_b32_e32 v77, 0x3020100, v77
	v_perm_b32 v75, v75, v76, v77
	v_perm_b32 v76, s19, v72, v73
	v_perm_b32 v73, s20, v74, v73
	v_perm_b32 v73, v76, v73, v77
	v_perm_b32 v77, v75, v73, s21
	v_perm_b32 v76, v75, v73, s22
	v_and_b32_e32 v73, 0x7c00, v51
	v_and_b32_e32 v75, 0x7c00, v50
	v_and_b32_e32 v101, 0x7c000000, v51
	v_and_b32_e32 v106, 0x7c000000, v50
	v_and_b32_e32 v107, 0xffff, v51
	v_and_b32_e32 v108, 0xffff, v50
	v_and_b32_e32 v97, 0xffff0000, v51
	v_and_b32_e32 v96, 0xffff0000, v50
	v_cmp_eq_u32_e64 s[2:3], 0, v73
	v_cmp_eq_u32_e64 s[6:7], 0, v75
	v_cmp_eq_u32_e64 s[8:9], 0, v101
	v_cmp_eq_u32_e64 s[10:11], 0, v106
	v_cndmask_b32_e64 v73, v107, 0, s[2:3]
	v_cndmask_b32_e64 v75, v108, 0, s[6:7]
	v_cndmask_b32_e64 v101, v97, 0, s[8:9]
	v_cndmask_b32_e64 v106, v96, 0, s[10:11]
	v_pk_mul_f32 v[90:91], v[90:91], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v107, v101, v73
	v_or_b32_e32 v106, v106, v75
	v_lshrrev_b32_e32 v73, 16, v90
	v_lshrrev_b32_e32 v75, 16, v91
	v_pk_mul_f32 v[90:91], v[96:97], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v91, 0xffff0000, v91
	v_and_b32_e32 v90, 0xffff0000, v90
	v_cndmask_b32_e64 v75, 0, v75, s[2:3]
	v_cndmask_b32_e64 v73, 0, v73, s[6:7]
	v_cndmask_b32_e64 v91, 0, v91, s[8:9]
	v_cndmask_b32_e64 v90, 0, v90, s[10:11]
	v_or_b32_e32 v91, v91, v75
	v_or_b32_e32 v90, v90, v73
	v_mfma_f32_4x4x4bf16_1k v[102:105], v[76:77], v[106:107], v[102:105]
	v_and_b32_e32 v73, 0x7070707, v37
	v_mfma_f32_4x4x4bf16_1k v[90:93], v[76:77], v[90:91], v[92:95]
	v_lshrrev_b32_e32 v77, 1, v37
	v_and_b32_e32 v77, 0x4040404, v77
	v_perm_b32 v75, s17, v70, v73
	v_perm_b32 v76, s18, v71, v73
	v_or_b32_e32 v77, 0x3020100, v77
	v_perm_b32 v75, v75, v76, v77
	v_perm_b32 v76, s19, v72, v73
	v_perm_b32 v73, s20, v74, v73
	v_perm_b32 v73, v76, v73, v77
	v_perm_b32 v77, v75, v73, s21
	v_perm_b32 v76, v75, v73, s22
	v_and_b32_e32 v73, 0x7c00, v53
	v_and_b32_e32 v75, 0x7c00, v52
	v_and_b32_e32 v94, 0x7c000000, v53
	v_and_b32_e32 v95, 0x7c000000, v52
	v_and_b32_e32 v96, 0xffff, v53
	v_and_b32_e32 v97, 0xffff, v52
	v_and_b32_e32 v107, 0xffff0000, v53
	v_and_b32_e32 v106, 0xffff0000, v52
	v_cmp_eq_u32_e64 s[2:3], 0, v73
	v_cmp_eq_u32_e64 s[6:7], 0, v75
	v_cmp_eq_u32_e64 s[8:9], 0, v94
	v_cmp_eq_u32_e64 s[10:11], 0, v95
	v_cndmask_b32_e64 v73, v96, 0, s[2:3]
	v_cndmask_b32_e64 v75, v97, 0, s[6:7]
	v_cndmask_b32_e64 v94, v107, 0, s[8:9]
	v_cndmask_b32_e64 v96, v106, 0, s[10:11]
	v_pk_mul_f32 v[88:89], v[88:89], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v95, v94, v73
	v_or_b32_e32 v94, v96, v75
	v_lshrrev_b32_e32 v73, 16, v88
	v_lshrrev_b32_e32 v75, 16, v89
	v_pk_mul_f32 v[88:89], v[106:107], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v89, 0xffff0000, v89
	v_and_b32_e32 v88, 0xffff0000, v88
	v_cndmask_b32_e64 v75, 0, v75, s[2:3]
	v_cndmask_b32_e64 v73, 0, v73, s[6:7]
	v_cndmask_b32_e64 v89, 0, v89, s[8:9]
	v_cndmask_b32_e64 v88, 0, v88, s[10:11]
	v_or_b32_e32 v89, v89, v75
	v_or_b32_e32 v88, v88, v73
	v_mfma_f32_4x4x4bf16_1k v[94:97], v[76:77], v[94:95], v[102:105]
	v_lshrrev_b32_e32 v73, 4, v34
	v_mfma_f32_4x4x4bf16_1k v[88:91], v[76:77], v[88:89], v[90:93]
	v_lshrrev_b32_e32 v77, 5, v34
	v_and_b32_e32 v73, 0x7070707, v73
	v_and_b32_e32 v77, 0x4040404, v77
	v_perm_b32 v75, s17, v70, v73
	v_perm_b32 v76, s18, v71, v73
	v_or_b32_e32 v77, 0x3020100, v77
	v_perm_b32 v75, v75, v76, v77
	v_perm_b32 v76, s19, v72, v73
	v_perm_b32 v73, s20, v74, v73
	v_perm_b32 v73, v76, v73, v77
	v_perm_b32 v77, v75, v73, s21
	v_perm_b32 v76, v75, v73, s22
	v_and_b32_e32 v73, 0x7c00, v43
	v_and_b32_e32 v75, 0x7c00, v42
	v_and_b32_e32 v92, 0x7c000000, v43
	v_and_b32_e32 v93, 0x7c000000, v42
	v_and_b32_e32 v101, 0xffff, v43
	v_and_b32_e32 v104, 0xffff, v42
	v_and_b32_e32 v103, 0xffff0000, v43
	v_and_b32_e32 v102, 0xffff0000, v42
	v_cmp_eq_u32_e64 s[2:3], 0, v73
	v_cmp_eq_u32_e64 s[6:7], 0, v75
	v_cmp_eq_u32_e64 s[8:9], 0, v92
	v_cmp_eq_u32_e64 s[10:11], 0, v93
	v_cndmask_b32_e64 v73, v101, 0, s[2:3]
	v_cndmask_b32_e64 v75, v104, 0, s[6:7]
	v_cndmask_b32_e64 v92, v103, 0, s[8:9]
	v_cndmask_b32_e64 v101, v102, 0, s[10:11]
	v_pk_mul_f32 v[86:87], v[86:87], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v93, v92, v73
	v_or_b32_e32 v92, v101, v75
	v_lshrrev_b32_e32 v73, 16, v86
	v_lshrrev_b32_e32 v75, 16, v87
	v_pk_mul_f32 v[86:87], v[102:103], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v87, 0xffff0000, v87
	v_and_b32_e32 v86, 0xffff0000, v86
	v_cndmask_b32_e64 v75, 0, v75, s[2:3]
	v_cndmask_b32_e64 v73, 0, v73, s[6:7]
	v_cndmask_b32_e64 v87, 0, v87, s[8:9]
	v_cndmask_b32_e64 v86, 0, v86, s[10:11]
	v_or_b32_e32 v87, v87, v75
	v_or_b32_e32 v86, v86, v73
	v_mfma_f32_4x4x4bf16_1k v[92:95], v[76:77], v[92:93], v[94:97]
	v_lshrrev_b32_e32 v73, 4, v35
	v_mfma_f32_4x4x4bf16_1k v[86:89], v[76:77], v[86:87], v[88:91]
	v_lshrrev_b32_e32 v77, 5, v35
	v_and_b32_e32 v73, 0x7070707, v73
	v_and_b32_e32 v77, 0x4040404, v77
	v_perm_b32 v75, s17, v70, v73
	v_perm_b32 v76, s18, v71, v73
	v_or_b32_e32 v77, 0x3020100, v77
	v_perm_b32 v75, v75, v76, v77
	v_perm_b32 v76, s19, v72, v73
	v_perm_b32 v73, s20, v74, v73
	v_perm_b32 v73, v76, v73, v77
	v_perm_b32 v77, v75, v73, s21
	v_perm_b32 v76, v75, v73, s22
	v_and_b32_e32 v73, 0x7c00, v45
	v_and_b32_e32 v75, 0x7c00, v44
	v_and_b32_e32 v90, 0x7c000000, v45
	v_and_b32_e32 v91, 0x7c000000, v44
	v_and_b32_e32 v101, 0xffff, v45
	v_and_b32_e32 v102, 0xffff, v44
	v_and_b32_e32 v97, 0xffff0000, v45
	v_and_b32_e32 v96, 0xffff0000, v44
	v_cmp_eq_u32_e64 s[2:3], 0, v73
	v_cmp_eq_u32_e64 s[6:7], 0, v75
	v_cmp_eq_u32_e64 s[8:9], 0, v90
	v_cmp_eq_u32_e64 s[10:11], 0, v91
	v_cndmask_b32_e64 v73, v101, 0, s[2:3]
	v_cndmask_b32_e64 v75, v102, 0, s[6:7]
	v_cndmask_b32_e64 v90, v97, 0, s[8:9]
	v_cndmask_b32_e64 v101, v96, 0, s[10:11]
	v_pk_mul_f32 v[84:85], v[84:85], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v91, v90, v73
	v_or_b32_e32 v90, v101, v75
	v_lshrrev_b32_e32 v73, 16, v84
	v_lshrrev_b32_e32 v75, 16, v85
	v_pk_mul_f32 v[84:85], v[96:97], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v85, 0xffff0000, v85
	v_and_b32_e32 v84, 0xffff0000, v84
	v_cndmask_b32_e64 v75, 0, v75, s[2:3]
	v_cndmask_b32_e64 v73, 0, v73, s[6:7]
	v_cndmask_b32_e64 v85, 0, v85, s[8:9]
	v_cndmask_b32_e64 v84, 0, v84, s[10:11]
	v_or_b32_e32 v85, v85, v75
	v_or_b32_e32 v84, v84, v73
	v_mfma_f32_4x4x4bf16_1k v[90:93], v[76:77], v[90:91], v[92:95]
	v_lshrrev_b32_e32 v73, 4, v36
	v_mfma_f32_4x4x4bf16_1k v[84:87], v[76:77], v[84:85], v[86:89]
	v_lshrrev_b32_e32 v77, 5, v36
	v_and_b32_e32 v73, 0x7070707, v73
	v_and_b32_e32 v77, 0x4040404, v77
	v_perm_b32 v75, s17, v70, v73
	v_perm_b32 v76, s18, v71, v73
	v_or_b32_e32 v77, 0x3020100, v77
	v_perm_b32 v75, v75, v76, v77
	v_perm_b32 v76, s19, v72, v73
	v_perm_b32 v73, s20, v74, v73
	v_perm_b32 v73, v76, v73, v77
	v_perm_b32 v77, v75, v73, s21
	v_perm_b32 v76, v75, v73, s22
	v_and_b32_e32 v73, 0x7c00, v23
	v_and_b32_e32 v75, 0x7c00, v22
	v_and_b32_e32 v88, 0x7c000000, v23
	v_and_b32_e32 v89, 0x7c000000, v22
	v_and_b32_e32 v96, 0xffff, v23
	v_and_b32_e32 v97, 0xffff, v22
	v_and_b32_e32 v95, 0xffff0000, v23
	v_and_b32_e32 v94, 0xffff0000, v22
	v_cmp_eq_u32_e64 s[2:3], 0, v73
	v_cmp_eq_u32_e64 s[6:7], 0, v75
	v_cmp_eq_u32_e64 s[8:9], 0, v88
	v_cmp_eq_u32_e64 s[10:11], 0, v89
	v_cndmask_b32_e64 v73, v96, 0, s[2:3]
	v_cndmask_b32_e64 v75, v97, 0, s[6:7]
	v_cndmask_b32_e64 v88, v95, 0, s[8:9]
	v_cndmask_b32_e64 v96, v94, 0, s[10:11]
	v_pk_mul_f32 v[82:83], v[82:83], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v89, v88, v73
	v_or_b32_e32 v88, v96, v75
	v_lshrrev_b32_e32 v73, 16, v82
	v_lshrrev_b32_e32 v75, 16, v83
	v_pk_mul_f32 v[82:83], v[94:95], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v83, 0xffff0000, v83
	v_and_b32_e32 v82, 0xffff0000, v82
	v_cndmask_b32_e64 v75, 0, v75, s[2:3]
	v_cndmask_b32_e64 v73, 0, v73, s[6:7]
	v_cndmask_b32_e64 v83, 0, v83, s[8:9]
	v_cndmask_b32_e64 v82, 0, v82, s[10:11]
	v_or_b32_e32 v83, v83, v75
	v_or_b32_e32 v82, v82, v73
	v_lshrrev_b32_e32 v73, 4, v37
	v_lshrrev_b32_e32 v75, 5, v37
	v_and_b32_e32 v73, 0x7070707, v73
	v_and_b32_e32 v75, 0x4040404, v75
	v_perm_b32 v70, s17, v70, v73
	v_perm_b32 v71, s18, v71, v73
	v_or_b32_e32 v75, 0x3020100, v75
	v_perm_b32 v70, v70, v71, v75
	v_perm_b32 v71, s19, v72, v73
	v_perm_b32 v72, s20, v74, v73
	v_perm_b32 v71, v71, v72, v75
	v_and_b32_e32 v72, 0x7c000000, v25
	v_and_b32_e32 v73, 0x7c000000, v24
	v_mfma_f32_4x4x4bf16_1k v[88:91], v[76:77], v[88:89], v[90:93]
	v_perm_b32 v75, v70, v71, s21
	v_mfma_f32_4x4x4bf16_1k v[82:85], v[76:77], v[82:83], v[84:87]
	v_perm_b32 v74, v70, v71, s22
	v_and_b32_e32 v71, 0x7c00, v24
	v_and_b32_e32 v77, 0xffff0000, v25
	v_and_b32_e32 v76, 0xffff0000, v24
	v_cmp_eq_u32_e64 s[8:9], 0, v72
	v_cmp_eq_u32_e64 s[10:11], 0, v73
	v_and_b32_e32 v70, 0x7c00, v25
	v_cmp_eq_u32_e64 s[6:7], 0, v71
	v_cndmask_b32_e64 v71, v77, 0, s[8:9]
	v_cndmask_b32_e64 v72, v76, 0, s[10:11]
	v_pk_mul_f32 v[80:81], v[80:81], s[16:17] op_sel_hi:[1,0]
	v_pk_mul_f32 v[76:77], v[76:77], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v86, 0xffff, v25
	v_and_b32_e32 v87, 0xffff, v24
	v_cmp_eq_u32_e64 s[2:3], 0, v70
	v_lshrrev_b32_e32 v80, 16, v80
	v_lshrrev_b32_e32 v81, 16, v81
	v_and_b32_e32 v77, 0xffff0000, v77
	v_and_b32_e32 v76, 0xffff0000, v76
	v_cndmask_b32_e64 v70, v86, 0, s[2:3]
	v_cndmask_b32_e64 v86, v87, 0, s[6:7]
	v_cndmask_b32_e64 v81, 0, v81, s[2:3]
	v_cndmask_b32_e64 v80, 0, v80, s[6:7]
	v_cndmask_b32_e64 v77, 0, v77, s[8:9]
	v_cndmask_b32_e64 v76, 0, v76, s[10:11]
	v_or_b32_e32 v71, v71, v70
	v_or_b32_e32 v70, v72, v86
	v_or_b32_e32 v77, v77, v81
	v_or_b32_e32 v76, v76, v80
	v_mfma_f32_4x4x4bf16_1k v[70:73], v[74:75], v[70:71], v[88:91]
                                        ; implicit-def: $vgpr94_vgpr95
                                        ; implicit-def: $vgpr97
                                        ; implicit-def: $vgpr93
                                        ; implicit-def: $vgpr91
                                        ; implicit-def: $vgpr89
                                        ; implicit-def: $vgpr87
                                        ; implicit-def: $vgpr81
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[74:77], v[74:75], v[76:77], v[82:85]
                                        ; implicit-def: $vgpr85
                                        ; implicit-def: $vgpr83
.LBB0_16:
	s_andn2_saveexec_b64 s[6:7], s[14:15]
	s_cbranch_execz .LBB0_18
; %bb.17:
	s_mov_b32 s8, 0x47800000
	v_and_b32_e32 v71, 0xffff0000, v59
	v_and_b32_e32 v70, 0xffff0000, v58
	v_pk_mul_f32 v[72:73], v[96:97], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v74, 0x7c000000, v59
	v_lshrrev_b32_e32 v72, 16, v72
	v_pk_mul_f32 v[70:71], v[70:71], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v75, 0x7c000000, v58
	v_and_b32_e32 v76, 0x7c00, v59
	v_and_b32_e32 v71, 0xffff0000, v71
	v_cndmask_b32_e32 v72, 0, v72, vcc
	v_cmp_eq_u32_e32 vcc, 0, v74
	v_lshrrev_b32_e32 v73, 16, v73
	v_and_b32_e32 v70, 0xffff0000, v70
	v_cmp_eq_u32_e64 s[2:3], 0, v76
	v_cndmask_b32_e32 v71, 0, v71, vcc
	v_cmp_eq_u32_e32 vcc, 0, v75
	v_cndmask_b32_e64 v73, 0, v73, s[2:3]
	v_cndmask_b32_e32 v70, 0, v70, vcc
	v_or_b32_e32 v71, v71, v73
	v_or_b32_e32 v70, v70, v72
	s_mov_b32 s2, 0x42424242
	v_mov_b32_e32 v72, 0x4241413f
	v_mfma_f32_4x4x4bf16_1k v[74:77], v[94:95], v[70:71], 0
	v_lshrrev_b32_e32 v95, 1, v35
	v_and_b32_e32 v70, 0x7070707, v35
	s_mov_b32 s3, 0xc1c1c2c2
	v_mov_b32_e32 v96, 0xc2c2c2c2
	v_and_b32_e32 v95, 0x4040404, v95
	v_perm_b32 v71, s2, v72, v70
	v_perm_b32 v94, s3, v96, v70
	v_or_b32_e32 v95, 0x3020100, v95
	s_mov_b32 s9, 0xe2b28a54
	v_mov_b32_e32 v97, 0x18c85080
	s_mov_b32 s10, 0x20b00c44
	v_mov_b32_e32 v101, 0x82a6d0fe
	v_perm_b32 v94, v71, v94, v95
	v_perm_b32 v71, s9, v97, v70
	v_perm_b32 v70, s10, v101, v70
	v_perm_b32 v70, v71, v70, v95
	s_mov_b32 s11, 0x7030602
	s_mov_b32 s14, 0x5010400
	v_and_b32_e32 v102, 0x7c00, v61
	v_pk_mul_f32 v[92:93], v[92:93], s[8:9] op_sel_hi:[1,0]
	v_perm_b32 v71, v94, v70, s11
	v_perm_b32 v70, v94, v70, s14
	v_and_b32_e32 v103, 0x7c00, v60
	v_and_b32_e32 v95, 0xffff0000, v61
	v_and_b32_e32 v94, 0xffff0000, v60
	v_lshrrev_b32_e32 v107, 16, v93
	v_cmp_eq_u32_e32 vcc, 0, v102
	v_and_b32_e32 v104, 0x7c000000, v61
	v_lshrrev_b32_e32 v106, 16, v92
	v_pk_mul_f32 v[92:93], v[94:95], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v94, 0, v107, vcc
	v_cmp_eq_u32_e32 vcc, 0, v103
	v_and_b32_e32 v105, 0x7c000000, v60
	v_and_b32_e32 v93, 0xffff0000, v93
	v_cndmask_b32_e32 v95, 0, v106, vcc
	v_cmp_eq_u32_e32 vcc, 0, v104
	v_and_b32_e32 v92, 0xffff0000, v92
	v_cndmask_b32_e32 v93, 0, v93, vcc
	v_cmp_eq_u32_e32 vcc, 0, v105
	v_cndmask_b32_e32 v92, 0, v92, vcc
	v_or_b32_e32 v93, v93, v94
	v_or_b32_e32 v92, v92, v95
	v_and_b32_e32 v94, 0x7c00, v51
	v_pk_mul_f32 v[90:91], v[90:91], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[74:77], v[70:71], v[92:93], v[74:77]
	v_lshrrev_b32_e32 v93, 1, v36
	v_and_b32_e32 v70, 0x7070707, v36
	v_and_b32_e32 v93, 0x4040404, v93
	v_perm_b32 v71, s2, v72, v70
	v_perm_b32 v92, s3, v96, v70
	v_or_b32_e32 v93, 0x3020100, v93
	v_perm_b32 v92, v71, v92, v93
	v_perm_b32 v71, s9, v97, v70
	v_perm_b32 v70, s10, v101, v70
	v_perm_b32 v70, v71, v70, v93
	v_perm_b32 v71, v92, v70, s11
	v_perm_b32 v70, v92, v70, s14
	v_and_b32_e32 v95, 0x7c00, v50
	v_and_b32_e32 v93, 0xffff0000, v51
	v_and_b32_e32 v92, 0xffff0000, v50
	v_lshrrev_b32_e32 v105, 16, v91
	v_cmp_eq_u32_e32 vcc, 0, v94
	v_and_b32_e32 v102, 0x7c000000, v51
	v_lshrrev_b32_e32 v104, 16, v90
	v_pk_mul_f32 v[90:91], v[92:93], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v92, 0, v105, vcc
	v_cmp_eq_u32_e32 vcc, 0, v95
	v_and_b32_e32 v103, 0x7c000000, v50
	v_and_b32_e32 v91, 0xffff0000, v91
	v_cndmask_b32_e32 v93, 0, v104, vcc
	v_cmp_eq_u32_e32 vcc, 0, v102
	v_and_b32_e32 v90, 0xffff0000, v90
	v_cndmask_b32_e32 v91, 0, v91, vcc
	v_cmp_eq_u32_e32 vcc, 0, v103
	v_cndmask_b32_e32 v90, 0, v90, vcc
	v_or_b32_e32 v91, v91, v92
	v_or_b32_e32 v90, v90, v93
	v_and_b32_e32 v92, 0x7c00, v53
	v_pk_mul_f32 v[88:89], v[88:89], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[74:77], v[70:71], v[90:91], v[74:77]
	v_lshrrev_b32_e32 v91, 1, v37
	v_and_b32_e32 v70, 0x7070707, v37
	v_and_b32_e32 v91, 0x4040404, v91
	v_perm_b32 v71, s2, v72, v70
	v_perm_b32 v90, s3, v96, v70
	v_or_b32_e32 v91, 0x3020100, v91
	v_perm_b32 v90, v71, v90, v91
	v_perm_b32 v71, s9, v97, v70
	v_perm_b32 v70, s10, v101, v70
	v_perm_b32 v70, v71, v70, v91
	v_perm_b32 v71, v90, v70, s11
	v_perm_b32 v70, v90, v70, s14
	v_and_b32_e32 v93, 0x7c00, v52
	v_and_b32_e32 v91, 0xffff0000, v53
	v_and_b32_e32 v90, 0xffff0000, v52
	v_lshrrev_b32_e32 v103, 16, v89
	v_cmp_eq_u32_e32 vcc, 0, v92
	v_and_b32_e32 v94, 0x7c000000, v53
	v_lshrrev_b32_e32 v102, 16, v88
	v_pk_mul_f32 v[88:89], v[90:91], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v90, 0, v103, vcc
	v_cmp_eq_u32_e32 vcc, 0, v93
	v_and_b32_e32 v95, 0x7c000000, v52
	v_and_b32_e32 v89, 0xffff0000, v89
	v_cndmask_b32_e32 v91, 0, v102, vcc
	v_cmp_eq_u32_e32 vcc, 0, v94
	v_and_b32_e32 v88, 0xffff0000, v88
	v_cndmask_b32_e32 v89, 0, v89, vcc
	v_cmp_eq_u32_e32 vcc, 0, v95
	v_cndmask_b32_e32 v88, 0, v88, vcc
	v_or_b32_e32 v89, v89, v90
	v_or_b32_e32 v88, v88, v91
	v_and_b32_e32 v90, 0x7c00, v43
	v_pk_mul_f32 v[86:87], v[86:87], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[74:77], v[70:71], v[88:89], v[74:77]
	v_lshrrev_b32_e32 v70, 4, v34
	v_lshrrev_b32_e32 v89, 5, v34
	v_and_b32_e32 v70, 0x7070707, v70
	v_and_b32_e32 v89, 0x4040404, v89
	v_perm_b32 v71, s2, v72, v70
	v_perm_b32 v88, s3, v96, v70
	v_or_b32_e32 v89, 0x3020100, v89
	v_perm_b32 v88, v71, v88, v89
	v_perm_b32 v71, s9, v97, v70
	v_perm_b32 v70, s10, v101, v70
	v_perm_b32 v70, v71, v70, v89
	v_perm_b32 v71, v88, v70, s11
	v_perm_b32 v70, v88, v70, s14
	v_and_b32_e32 v91, 0x7c00, v42
	v_and_b32_e32 v89, 0xffff0000, v43
	v_and_b32_e32 v88, 0xffff0000, v42
	v_lshrrev_b32_e32 v95, 16, v87
	v_cmp_eq_u32_e32 vcc, 0, v90
	v_and_b32_e32 v92, 0x7c000000, v43
	v_lshrrev_b32_e32 v94, 16, v86
	v_pk_mul_f32 v[86:87], v[88:89], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v88, 0, v95, vcc
	v_cmp_eq_u32_e32 vcc, 0, v91
	v_and_b32_e32 v93, 0x7c000000, v42
	v_and_b32_e32 v87, 0xffff0000, v87
	v_cndmask_b32_e32 v89, 0, v94, vcc
	v_cmp_eq_u32_e32 vcc, 0, v92
	v_and_b32_e32 v86, 0xffff0000, v86
	v_cndmask_b32_e32 v87, 0, v87, vcc
	v_cmp_eq_u32_e32 vcc, 0, v93
	v_cndmask_b32_e32 v86, 0, v86, vcc
	v_or_b32_e32 v87, v87, v88
	v_or_b32_e32 v86, v86, v89
	v_and_b32_e32 v88, 0x7c00, v45
	v_pk_mul_f32 v[84:85], v[84:85], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[74:77], v[70:71], v[86:87], v[74:77]
	v_lshrrev_b32_e32 v70, 4, v35
	v_lshrrev_b32_e32 v87, 5, v35
	v_and_b32_e32 v70, 0x7070707, v70
	v_and_b32_e32 v87, 0x4040404, v87
	v_perm_b32 v71, s2, v72, v70
	v_perm_b32 v86, s3, v96, v70
	v_or_b32_e32 v87, 0x3020100, v87
	v_perm_b32 v86, v71, v86, v87
	v_perm_b32 v71, s9, v97, v70
	v_perm_b32 v70, s10, v101, v70
	v_perm_b32 v70, v71, v70, v87
	v_perm_b32 v71, v86, v70, s11
	v_perm_b32 v70, v86, v70, s14
	v_and_b32_e32 v89, 0x7c00, v44
	v_and_b32_e32 v87, 0xffff0000, v45
	v_and_b32_e32 v86, 0xffff0000, v44
	v_lshrrev_b32_e32 v93, 16, v85
	v_cmp_eq_u32_e32 vcc, 0, v88
	v_and_b32_e32 v90, 0x7c000000, v45
	v_lshrrev_b32_e32 v92, 16, v84
	v_pk_mul_f32 v[84:85], v[86:87], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v86, 0, v93, vcc
	v_cmp_eq_u32_e32 vcc, 0, v89
	v_and_b32_e32 v91, 0x7c000000, v44
	v_and_b32_e32 v85, 0xffff0000, v85
	v_cndmask_b32_e32 v87, 0, v92, vcc
	v_cmp_eq_u32_e32 vcc, 0, v90
	v_and_b32_e32 v84, 0xffff0000, v84
	v_cndmask_b32_e32 v85, 0, v85, vcc
	v_cmp_eq_u32_e32 vcc, 0, v91
	v_cndmask_b32_e32 v84, 0, v84, vcc
	v_or_b32_e32 v85, v85, v86
	v_or_b32_e32 v84, v84, v87
	v_and_b32_e32 v86, 0x7c00, v23
	v_pk_mul_f32 v[82:83], v[82:83], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[74:77], v[70:71], v[84:85], v[74:77]
	v_lshrrev_b32_e32 v70, 4, v36
	v_lshrrev_b32_e32 v85, 5, v36
	v_and_b32_e32 v70, 0x7070707, v70
	v_and_b32_e32 v85, 0x4040404, v85
	v_perm_b32 v71, s2, v72, v70
	v_perm_b32 v84, s3, v96, v70
	v_or_b32_e32 v85, 0x3020100, v85
	v_perm_b32 v84, v71, v84, v85
	v_perm_b32 v71, s9, v97, v70
	v_perm_b32 v70, s10, v101, v70
	v_perm_b32 v70, v71, v70, v85
	v_perm_b32 v71, v84, v70, s11
	v_perm_b32 v70, v84, v70, s14
	v_and_b32_e32 v87, 0x7c00, v22
	v_and_b32_e32 v85, 0xffff0000, v23
	v_and_b32_e32 v84, 0xffff0000, v22
	v_lshrrev_b32_e32 v91, 16, v83
	v_cmp_eq_u32_e32 vcc, 0, v86
	v_and_b32_e32 v88, 0x7c000000, v23
	v_lshrrev_b32_e32 v90, 16, v82
	v_pk_mul_f32 v[82:83], v[84:85], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v84, 0, v91, vcc
	v_cmp_eq_u32_e32 vcc, 0, v87
	v_and_b32_e32 v89, 0x7c000000, v22
	v_and_b32_e32 v83, 0xffff0000, v83
	v_cndmask_b32_e32 v85, 0, v90, vcc
	v_cmp_eq_u32_e32 vcc, 0, v88
	v_and_b32_e32 v82, 0xffff0000, v82
	v_cndmask_b32_e32 v83, 0, v83, vcc
	v_cmp_eq_u32_e32 vcc, 0, v89
	v_cndmask_b32_e32 v82, 0, v82, vcc
	v_or_b32_e32 v83, v83, v84
	v_or_b32_e32 v82, v82, v85
	v_pk_mul_f32 v[80:81], v[80:81], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v84, 0x7c00, v24
	v_mfma_f32_4x4x4bf16_1k v[74:77], v[70:71], v[82:83], v[74:77]
	v_lshrrev_b32_e32 v70, 4, v37
	v_lshrrev_b32_e32 v82, 5, v37
	v_and_b32_e32 v70, 0x7070707, v70
	v_and_b32_e32 v82, 0x4040404, v82
	v_perm_b32 v71, s2, v72, v70
	v_perm_b32 v72, s3, v96, v70
	v_or_b32_e32 v82, 0x3020100, v82
	v_perm_b32 v72, v71, v72, v82
	v_perm_b32 v71, s9, v97, v70
	v_perm_b32 v70, s10, v101, v70
	v_perm_b32 v70, v71, v70, v82
	v_perm_b32 v71, v72, v70, s11
	v_perm_b32 v70, v72, v70, s14
	v_and_b32_e32 v72, 0x7c00, v25
	v_and_b32_e32 v83, 0xffff0000, v25
	v_and_b32_e32 v82, 0xffff0000, v24
	v_lshrrev_b32_e32 v88, 16, v81
	v_cmp_eq_u32_e32 vcc, 0, v72
	v_and_b32_e32 v85, 0x7c000000, v25
	v_lshrrev_b32_e32 v87, 16, v80
	v_pk_mul_f32 v[80:81], v[82:83], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v72, 0, v88, vcc
	v_cmp_eq_u32_e32 vcc, 0, v84
	v_and_b32_e32 v86, 0x7c000000, v24
	v_and_b32_e32 v81, 0xffff0000, v81
	v_cndmask_b32_e32 v82, 0, v87, vcc
	v_cmp_eq_u32_e32 vcc, 0, v85
	v_and_b32_e32 v80, 0xffff0000, v80
	v_cndmask_b32_e32 v81, 0, v81, vcc
	v_cmp_eq_u32_e32 vcc, 0, v86
	v_cndmask_b32_e32 v80, 0, v80, vcc
	v_or_b32_e32 v81, v81, v72
	v_or_b32_e32 v80, v80, v82
	v_mov_b32_e32 v73, 0
	v_mov_b32_e32 v72, v73
	v_mfma_f32_4x4x4bf16_1k v[74:77], v[70:71], v[80:81], v[74:77]
	v_mov_b32_e32 v71, v73
	v_mov_b32_e32 v70, v73
.LBB0_18:
	s_or_b64 exec, exec, s[6:7]
.LBB0_19:
	s_or_b64 exec, exec, s[12:13]
	v_cmp_eq_u32_e32 vcc, 1, v79
	v_cndmask_b32_e32 v62, v62, v63, vcc
	v_cmp_eq_u32_e64 s[2:3], 2, v79
	v_cndmask_b32_e32 v63, v66, v67, vcc
	v_cmp_eq_u32_e64 s[6:7], 3, v79
	v_cndmask_b32_e64 v63, v63, v68, s[2:3]
	v_cndmask_b32_e64 v62, v62, v64, s[2:3]
	v_cndmask_b32_e64 v63, v63, v69, s[6:7]
	v_cndmask_b32_e64 v62, v62, v65, s[6:7]
	v_mul_f32_e32 v63, 0x37800000, v63
	v_cndmask_b32_e32 v65, v74, v75, vcc
	s_waitcnt vmcnt(3)
	v_cvt_f32_f16_e32 v80, v99
	v_add_f32_e32 v62, v62, v63
	s_waitcnt vmcnt(1)
	v_cvt_f32_f16_e32 v63, v100
	v_cndmask_b32_e32 v64, v70, v71, vcc
	v_cndmask_b32_e64 v65, v65, v76, s[2:3]
	v_cndmask_b32_e64 v64, v64, v72, s[2:3]
	v_cndmask_b32_e64 v65, v65, v77, s[6:7]
	v_cndmask_b32_e64 v64, v64, v73, s[6:7]
	v_mul_f32_e32 v65, 0x37800000, v65
	v_add_f32_e32 v64, v64, v65
	v_mul_f32_e32 v62, v62, v80
	v_mul_f32_e32 v63, v64, v63
	v_add_f32_e32 v90, v62, v63
	s_and_saveexec_b64 s[54:55], s[0:1]
	s_cbranch_execz .LBB0_29
; %bb.20:
	v_pk_mov_b32 v[62:63], v[12:13], v[12:13] op_sel:[1,0]
	v_and_b32_e32 v62, 0x7c00, v62
	v_cmp_ne_u16_e64 s[24:25], 0, v62
	v_and_b32_e32 v62, 0x7c00, v2
	v_lshrrev_b32_e32 v80, 16, v16
	v_cmp_ne_u16_e64 s[26:27], 0, v62
	v_and_b32_e32 v62, 0x7c00, v3
	v_lshrrev_b32_e32 v76, 16, v17
	v_cmp_ne_u16_e64 s[28:29], 0, v62
	v_and_b32_e32 v62, 0x7c00, v80
	v_lshrrev_b32_e32 v81, 16, v10
	v_cmp_ne_u16_e64 s[30:31], 0, v62
	v_and_b32_e32 v62, 0x7c00, v76
	v_lshrrev_b32_e32 v77, 16, v11
	v_cmp_ne_u16_e64 s[34:35], 0, v62
	v_and_b32_e32 v62, 0x7c00, v81
	v_lshrrev_b32_e32 v75, 16, v12
	v_cmp_ne_u16_e64 s[36:37], 0, v62
	v_and_b32_e32 v62, 0x7c00, v77
	v_lshrrev_b32_e32 v82, 16, v13
	v_cmp_ne_u16_e64 s[38:39], 0, v62
	v_and_b32_e32 v62, 0x7c00, v75
	v_lshrrev_b32_e32 v83, 16, v2
	v_cmp_ne_u16_e64 s[40:41], 0, v62
	v_and_b32_e32 v62, 0x7c00, v82
	v_lshrrev_b32_e32 v84, 16, v3
	v_cmp_ne_u16_e64 s[42:43], 0, v62
	v_and_b32_e32 v62, 0x7c00, v83
	v_cmp_ne_u16_e64 s[44:45], 0, v62
	v_and_b32_e32 v62, 0x7c00, v84
	v_cmp_ne_u16_e64 s[46:47], 0, v62
	v_and_b32_e32 v62, 0x7c00, v4
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v70, 16, v26
	v_cmp_ne_u16_e64 s[48:49], 0, v62
	v_and_b32_e32 v62, 0x7c00, v5
	v_and_b32_e32 v63, 0x7c00, v26
	v_cmp_ne_u16_e64 s[50:51], 0, v62
	v_and_b32_e32 v62, 0x7c00, v70
	s_movk_i32 s33, 0x7c00
	v_cmp_ne_u16_e32 vcc, 0, v63
	v_and_b32_e32 v63, 0x7c00, v27
	v_cmp_ne_u16_e64 s[52:53], 0, v62
	v_cmp_ne_u16_e64 s[2:3], 0, v63
	s_and_b64 s[52:53], vcc, s[52:53]
	v_and_b32_sdwa v62, v27, s33 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_and_b32_e32 v63, 0x7c00, v28
	s_and_b64 s[2:3], s[2:3], s[52:53]
	v_cmp_ne_u16_e32 vcc, 0, v62
	v_cmp_ne_u16_e64 s[6:7], 0, v63
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_sdwa v62, v28, s33 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshrrev_b32_e32 v72, 16, v29
	v_and_b32_e32 v63, 0x7c00, v29
	s_and_b64 s[2:3], s[6:7], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	v_cmp_ne_u16_e64 s[8:9], 0, v63
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v62, 0x7c00, v72
	v_lshrrev_b32_e32 v73, 16, v14
	v_and_b32_e32 v63, 0x7c00, v14
	s_and_b64 s[2:3], s[8:9], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	v_cmp_ne_u16_e64 s[10:11], 0, v63
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v62, 0x7c00, v73
	v_lshrrev_b32_e32 v74, 16, v15
	v_and_b32_e32 v63, 0x7c00, v15
	s_and_b64 s[2:3], s[10:11], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	v_cmp_ne_u16_e64 s[12:13], 0, v63
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v62, 0x7c00, v74
	v_and_b32_e32 v63, 0x7c00, v16
	s_and_b64 s[2:3], s[12:13], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	v_cmp_ne_u16_e64 s[14:15], 0, v63
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v63, 0x7c00, v17
	s_and_b64 s[2:3], s[14:15], s[2:3]
	v_cmp_ne_u16_e64 s[16:17], 0, v63
	s_and_b64 s[2:3], s[30:31], s[2:3]
	v_and_b32_e32 v63, 0x7c00, v10
	s_and_b64 s[2:3], s[16:17], s[2:3]
	v_cmp_ne_u16_e64 s[18:19], 0, v63
	s_and_b64 s[2:3], s[34:35], s[2:3]
	v_and_b32_e32 v63, 0x7c00, v11
	s_and_b64 s[2:3], s[18:19], s[2:3]
	v_cmp_ne_u16_e64 s[20:21], 0, v63
	s_and_b64 s[2:3], s[36:37], s[2:3]
	v_and_b32_e32 v63, 0x7c00, v12
	s_and_b64 s[2:3], s[20:21], s[2:3]
	v_cmp_ne_u16_e64 s[22:23], 0, v63
	s_and_b64 s[2:3], s[38:39], s[2:3]
	s_and_b64 s[2:3], s[22:23], s[2:3]
	s_and_b64 s[2:3], s[40:41], s[2:3]
	s_and_b64 s[2:3], s[24:25], s[2:3]
	s_and_b64 s[2:3], s[42:43], s[2:3]
	s_and_b64 s[2:3], s[26:27], s[2:3]
	s_and_b64 s[2:3], s[44:45], s[2:3]
	s_and_b64 s[2:3], s[28:29], s[2:3]
	s_and_b64 s[2:3], s[46:47], s[2:3]
	v_and_b32_sdwa v62, v4, s33 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshrrev_b32_e32 v71, 16, v5
	s_and_b64 s[2:3], s[48:49], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v62, 0x7c00, v71
	s_and_b64 s[2:3], s[50:51], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v62
	s_and_b64 s[2:3], vcc, s[2:3]
                                        ; implicit-def: $vgpr65
	s_and_saveexec_b64 s[6:7], s[2:3]
	s_xor_b64 s[2:3], exec, s[6:7]
	s_cbranch_execz .LBB0_22
; %bb.21:
	v_lshrrev_b32_e32 v65, 1, v6
	v_and_b32_e32 v62, 0x7070707, v6
	s_mov_b32 s6, 0x42424242
	v_mov_b32_e32 v68, 0x4241413f
	s_mov_b32 s7, 0xc1c1c2c2
	v_mov_b32_e32 v69, 0xc2c2c2c2
	v_and_b32_e32 v65, 0x4040404, v65
	v_perm_b32 v63, s6, v68, v62
	v_perm_b32 v64, s7, v69, v62
	v_or_b32_e32 v65, 0x3020100, v65
	s_mov_b32 s8, 0xe2b28a54
	v_mov_b32_e32 v70, 0x18c85080
	s_mov_b32 s9, 0x20b00c44
	v_mov_b32_e32 v71, 0x82a6d0fe
	v_lshrrev_b32_e32 v73, 1, v7
	v_perm_b32 v64, v63, v64, v65
	v_perm_b32 v63, s8, v70, v62
	v_perm_b32 v62, s9, v71, v62
	v_and_b32_e32 v66, 0x7070707, v7
	v_and_b32_e32 v73, 0x4040404, v73
	v_perm_b32 v62, v63, v62, v65
	s_mov_b32 s10, 0x7030602
	s_mov_b32 s11, 0x5010400
	v_perm_b32 v67, s6, v68, v66
	v_perm_b32 v72, s7, v69, v66
	v_or_b32_e32 v73, 0x3020100, v73
	v_perm_b32 v63, v64, v62, s10
	v_perm_b32 v62, v64, v62, s11
	v_perm_b32 v72, v67, v72, v73
	v_perm_b32 v67, s8, v70, v66
	v_perm_b32 v66, s9, v71, v66
	v_perm_b32 v66, v67, v66, v73
	v_perm_b32 v67, v72, v66, s10
	v_perm_b32 v66, v72, v66, s11
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[62:63], v[26:27], 0
	v_lshrrev_b32_e32 v73, 1, v8
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[28:29], v[62:65]
	v_and_b32_e32 v66, 0x7070707, v8
	v_and_b32_e32 v73, 0x4040404, v73
	v_perm_b32 v67, s6, v68, v66
	v_perm_b32 v72, s7, v69, v66
	v_or_b32_e32 v73, 0x3020100, v73
	v_perm_b32 v72, v67, v72, v73
	v_perm_b32 v67, s8, v70, v66
	v_perm_b32 v66, s9, v71, v66
	v_perm_b32 v66, v67, v66, v73
	v_perm_b32 v67, v72, v66, s10
	v_perm_b32 v66, v72, v66, s11
	v_lshrrev_b32_e32 v73, 1, v9
	v_and_b32_e32 v73, 0x4040404, v73
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[14:15], v[62:65]
	v_and_b32_e32 v66, 0x7070707, v9
	v_perm_b32 v67, s6, v68, v66
	v_perm_b32 v72, s7, v69, v66
	v_or_b32_e32 v73, 0x3020100, v73
	v_perm_b32 v72, v67, v72, v73
	v_perm_b32 v67, s8, v70, v66
	v_perm_b32 v66, s9, v71, v66
	v_perm_b32 v66, v67, v66, v73
	v_perm_b32 v67, v72, v66, s10
	v_perm_b32 v66, v72, v66, s11
	v_lshrrev_b32_e32 v73, 5, v6
	v_and_b32_e32 v73, 0x4040404, v73
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[16:17], v[62:65]
	v_lshrrev_b32_e32 v66, 4, v6
	v_and_b32_e32 v66, 0x7070707, v66
	v_perm_b32 v67, s6, v68, v66
	v_perm_b32 v72, s7, v69, v66
	v_or_b32_e32 v73, 0x3020100, v73
	v_perm_b32 v72, v67, v72, v73
	v_perm_b32 v67, s8, v70, v66
	v_perm_b32 v66, s9, v71, v66
	v_perm_b32 v66, v67, v66, v73
	v_perm_b32 v67, v72, v66, s10
	v_perm_b32 v66, v72, v66, s11
	v_lshrrev_b32_e32 v73, 5, v7
	v_and_b32_e32 v73, 0x4040404, v73
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[10:11], v[62:65]
	v_lshrrev_b32_e32 v66, 4, v7
	v_and_b32_e32 v66, 0x7070707, v66
	v_perm_b32 v67, s6, v68, v66
	v_perm_b32 v72, s7, v69, v66
	v_or_b32_e32 v73, 0x3020100, v73
	v_perm_b32 v72, v67, v72, v73
	v_perm_b32 v67, s8, v70, v66
	v_perm_b32 v66, s9, v71, v66
	v_perm_b32 v66, v67, v66, v73
	v_perm_b32 v67, v72, v66, s10
	v_perm_b32 v66, v72, v66, s11
	v_lshrrev_b32_e32 v73, 5, v8
	v_and_b32_e32 v73, 0x4040404, v73
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[12:13], v[62:65]
	v_lshrrev_b32_e32 v66, 4, v8
	v_and_b32_e32 v66, 0x7070707, v66
	v_perm_b32 v67, s6, v68, v66
	v_perm_b32 v72, s7, v69, v66
	v_or_b32_e32 v73, 0x3020100, v73
	v_perm_b32 v72, v67, v72, v73
	v_perm_b32 v67, s8, v70, v66
	v_perm_b32 v66, s9, v71, v66
	v_perm_b32 v66, v67, v66, v73
	v_perm_b32 v67, v72, v66, s10
	v_perm_b32 v66, v72, v66, s11
                                        ; implicit-def: $vgpr72
                                        ; implicit-def: $vgpr73
                                        ; implicit-def: $vgpr74
                                        ; implicit-def: $vgpr80
                                        ; implicit-def: $vgpr76
                                        ; implicit-def: $vgpr81
                                        ; implicit-def: $vgpr77
                                        ; implicit-def: $vgpr75
                                        ; implicit-def: $vgpr82
                                        ; implicit-def: $vgpr83
                                        ; implicit-def: $vgpr84
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[2:3], v[62:65]
	v_lshrrev_b32_e32 v66, 4, v9
	v_and_b32_e32 v66, 0x7070707, v66
	v_perm_b32 v67, s6, v68, v66
	v_perm_b32 v68, s7, v69, v66
	v_lshrrev_b32_e32 v69, 5, v9
	v_and_b32_e32 v69, 0x4040404, v69
	v_or_b32_e32 v69, 0x3020100, v69
	v_perm_b32 v68, v67, v68, v69
	v_perm_b32 v67, s8, v70, v66
	v_perm_b32 v66, s9, v71, v66
	v_perm_b32 v66, v67, v66, v69
	v_perm_b32 v67, v68, v66, s10
	v_perm_b32 v66, v68, v66, s11
                                        ; implicit-def: $vgpr71
                                        ; implicit-def: $vgpr70
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[4:5], v[62:65]
.LBB0_22:
	s_or_saveexec_b64 s[12:13], s[2:3]
	v_mov_b32_e32 v66, 0
	v_mov_b32_e32 v67, 0
	v_mov_b32_e32 v68, 0
	v_mov_b32_e32 v69, 0
	s_xor_b64 exec, exec, s[12:13]
	s_cbranch_execz .LBB0_28
; %bb.23:
	s_mov_b32 s2, 0x5040100
	v_or3_b32 v70, v70, v10, v81
	v_perm_b32 v62, v5, v4, s2
	v_perm_b32 v63, v26, v27, s2
	v_perm_b32 v64, v28, v29, s2
	v_or_b32_sdwa v67, v4, v17 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or3_b32 v73, v73, v2, v83
	v_lshlrev_b32_e32 v70, 16, v70
	v_perm_b32 v65, v14, v15, s2
	v_or_b32_sdwa v68, v27, v11 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshlrev_b32_e32 v73, 16, v73
	v_or_b32_e32 v70, v70, v63
	v_or3_b32 v67, v67, v76, v62
	v_or_b32_e32 v62, v64, v62
	v_or_b32_sdwa v66, v28, v12 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or3_b32 v63, v68, v77, v63
	v_or3_b32 v68, v73, v65, v70
	v_lshrrev_b32_e32 v62, 16, v62
	v_or3_b32 v69, v71, v16, v80
	v_or3_b32 v71, v74, v3, v84
	v_or3_b32 v72, v72, v13, v82
	v_lshrrev_b32_e32 v68, 16, v68
	v_or3_b32 v62, v66, v75, v62
	v_or3_b32 v67, v72, v64, v67
	v_or3_b32 v63, v71, v65, v63
	v_or3_b32 v62, v62, v69, v68
	v_or3_b32 v62, v63, v67, v62
	v_and_b32_e32 v62, 0x7c00, v62
	v_lshrrev_b32_e32 v67, 1, v6
	v_cmp_ne_u16_e64 s[2:3], 0, v62
	v_and_b32_e32 v65, 0x7070707, v6
	s_mov_b32 s17, 0x42424242
	v_mov_b32_e32 v62, 0x4241413f
	s_mov_b32 s18, 0xc1c1c2c2
	v_mov_b32_e32 v63, 0xc2c2c2c2
	v_and_b32_e32 v67, 0x4040404, v67
	v_perm_b32 v64, s17, v62, v65
	v_perm_b32 v66, s18, v63, v65
	v_or_b32_e32 v67, 0x3020100, v67
	v_perm_b32 v68, v64, v66, v67
	s_mov_b32 s19, 0xe2b28a54
	v_mov_b32_e32 v64, 0x18c85080
	s_mov_b32 s20, 0x20b00c44
	v_mov_b32_e32 v66, 0x82a6d0fe
	v_perm_b32 v69, s19, v64, v65
	v_perm_b32 v65, s20, v66, v65
	v_perm_b32 v65, v69, v65, v67
	s_mov_b32 s21, 0x7030602
	s_mov_b32 s22, 0x5010400
	v_perm_b32 v87, v68, v65, s21
	v_perm_b32 v86, v68, v65, s22
	v_and_b32_e32 v65, 0x7c00, v26
	v_cmp_eq_u32_e32 vcc, 0, v65
	v_lshlrev_b32_e32 v89, 16, v27
	v_lshlrev_b32_e32 v88, 16, v26
	v_lshlrev_b32_e32 v85, 16, v29
	v_lshlrev_b32_e32 v84, 16, v28
	v_lshlrev_b32_e32 v83, 16, v15
	v_lshlrev_b32_e32 v82, 16, v14
	v_lshlrev_b32_e32 v81, 16, v17
	v_lshlrev_b32_e32 v80, 16, v16
	v_lshlrev_b32_e32 v77, 16, v11
	v_lshlrev_b32_e32 v76, 16, v10
	v_lshlrev_b32_e32 v75, 16, v13
	v_lshlrev_b32_e32 v74, 16, v12
	v_lshlrev_b32_e32 v73, 16, v3
	v_lshlrev_b32_e32 v72, 16, v2
	v_lshlrev_b32_e32 v71, 16, v5
	v_lshlrev_b32_e32 v70, 16, v4
                                        ; implicit-def: $vgpr65
                                        ; implicit-def: $vgpr69
	s_and_saveexec_b64 s[6:7], s[2:3]
	s_xor_b64 s[14:15], exec, s[6:7]
	s_cbranch_execz .LBB0_25
; %bb.24:
	v_and_b32_e32 v65, 0x7c000000, v27
	v_and_b32_e32 v67, 0x7c000000, v26
	v_and_b32_e32 v91, 0x7c00, v27
	v_and_b32_e32 v68, 0xffff, v26
	v_cndmask_b32_e64 v92, v68, 0, vcc
	v_and_b32_e32 v69, 0xffff0000, v27
	v_and_b32_e32 v68, 0xffff0000, v26
	v_and_b32_e32 v93, 0xffff, v27
	v_cmp_eq_u32_e64 s[2:3], 0, v91
	v_cmp_eq_u32_e64 s[6:7], 0, v67
	v_cmp_eq_u32_e64 s[8:9], 0, v65
	s_mov_b32 s16, 0x47800000
	v_cndmask_b32_e64 v91, v93, 0, s[2:3]
	v_cndmask_b32_e64 v67, v68, 0, s[6:7]
	v_cndmask_b32_e64 v65, v69, 0, s[8:9]
	v_pk_mul_f32 v[88:89], v[88:89], s[16:17] op_sel_hi:[1,0]
	v_pk_mul_f32 v[68:69], v[68:69], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v92, v67, v92
	v_or_b32_e32 v93, v65, v91
	v_lshrrev_b32_e32 v65, 16, v88
	v_lshrrev_b32_e32 v67, 16, v89
	v_and_b32_e32 v69, 0xffff0000, v69
	v_and_b32_e32 v68, 0xffff0000, v68
	v_cndmask_b32_e64 v67, 0, v67, s[2:3]
	v_cndmask_b32_e32 v65, 0, v65, vcc
	v_cndmask_b32_e64 v69, 0, v69, s[8:9]
	v_cndmask_b32_e64 v68, 0, v68, s[6:7]
	v_or_b32_e32 v69, v69, v67
	v_or_b32_e32 v68, v68, v65
	v_mfma_f32_4x4x4bf16_1k v[92:95], v[86:87], v[92:93], 0
	v_and_b32_e32 v65, 0x7070707, v7
	v_mfma_f32_4x4x4bf16_1k v[86:89], v[86:87], v[68:69], 0
	v_lshrrev_b32_e32 v69, 1, v7
	v_and_b32_e32 v69, 0x4040404, v69
	v_perm_b32 v67, s17, v62, v65
	v_perm_b32 v68, s18, v63, v65
	v_or_b32_e32 v69, 0x3020100, v69
	v_perm_b32 v67, v67, v68, v69
	v_perm_b32 v68, s19, v64, v65
	v_perm_b32 v65, s20, v66, v65
	v_perm_b32 v65, v68, v65, v69
	v_perm_b32 v69, v67, v65, s21
	v_perm_b32 v68, v67, v65, s22
	v_and_b32_e32 v65, 0x7c00, v29
	v_and_b32_e32 v67, 0x7c00, v28
	v_and_b32_e32 v91, 0x7c000000, v29
	v_and_b32_e32 v101, 0x7c000000, v28
	v_and_b32_e32 v102, 0xffff, v29
	v_and_b32_e32 v103, 0xffff, v28
	v_and_b32_e32 v97, 0xffff0000, v29
	v_and_b32_e32 v96, 0xffff0000, v28
	v_cmp_eq_u32_e64 s[2:3], 0, v65
	v_cmp_eq_u32_e64 s[6:7], 0, v67
	v_cmp_eq_u32_e64 s[8:9], 0, v91
	v_cmp_eq_u32_e64 s[10:11], 0, v101
	v_cndmask_b32_e64 v65, v102, 0, s[2:3]
	v_cndmask_b32_e64 v67, v103, 0, s[6:7]
	v_cndmask_b32_e64 v91, v97, 0, s[8:9]
	v_cndmask_b32_e64 v101, v96, 0, s[10:11]
	v_pk_mul_f32 v[84:85], v[84:85], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v103, v91, v65
	v_or_b32_e32 v102, v101, v67
	v_lshrrev_b32_e32 v65, 16, v84
	v_lshrrev_b32_e32 v67, 16, v85
	v_pk_mul_f32 v[84:85], v[96:97], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v85, 0xffff0000, v85
	v_and_b32_e32 v84, 0xffff0000, v84
	v_cndmask_b32_e64 v67, 0, v67, s[2:3]
	v_cndmask_b32_e64 v65, 0, v65, s[6:7]
	v_cndmask_b32_e64 v85, 0, v85, s[8:9]
	v_cndmask_b32_e64 v84, 0, v84, s[10:11]
	v_or_b32_e32 v85, v85, v67
	v_or_b32_e32 v84, v84, v65
	v_mfma_f32_4x4x4bf16_1k v[92:95], v[68:69], v[102:103], v[92:95]
	v_and_b32_e32 v65, 0x7070707, v8
	v_mfma_f32_4x4x4bf16_1k v[84:87], v[68:69], v[84:85], v[86:89]
	v_lshrrev_b32_e32 v69, 1, v8
	v_and_b32_e32 v69, 0x4040404, v69
	v_perm_b32 v67, s17, v62, v65
	v_perm_b32 v68, s18, v63, v65
	v_or_b32_e32 v69, 0x3020100, v69
	v_perm_b32 v67, v67, v68, v69
	v_perm_b32 v68, s19, v64, v65
	v_perm_b32 v65, s20, v66, v65
	v_perm_b32 v65, v68, v65, v69
	v_perm_b32 v69, v67, v65, s21
	v_perm_b32 v68, v67, v65, s22
	v_and_b32_e32 v65, 0x7c00, v15
	v_and_b32_e32 v67, 0x7c00, v14
	v_and_b32_e32 v91, 0x7c000000, v15
	v_and_b32_e32 v96, 0x7c000000, v14
	v_and_b32_e32 v97, 0xffff, v15
	v_and_b32_e32 v101, 0xffff, v14
	v_and_b32_e32 v89, 0xffff0000, v15
	v_and_b32_e32 v88, 0xffff0000, v14
	v_cmp_eq_u32_e64 s[2:3], 0, v65
	v_cmp_eq_u32_e64 s[6:7], 0, v67
	v_cmp_eq_u32_e64 s[8:9], 0, v91
	v_cmp_eq_u32_e64 s[10:11], 0, v96
	v_cndmask_b32_e64 v65, v97, 0, s[2:3]
	v_cndmask_b32_e64 v67, v101, 0, s[6:7]
	v_cndmask_b32_e64 v91, v89, 0, s[8:9]
	v_cndmask_b32_e64 v96, v88, 0, s[10:11]
	v_pk_mul_f32 v[82:83], v[82:83], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v97, v91, v65
	v_or_b32_e32 v96, v96, v67
	v_lshrrev_b32_e32 v65, 16, v82
	v_lshrrev_b32_e32 v67, 16, v83
	v_pk_mul_f32 v[82:83], v[88:89], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v83, 0xffff0000, v83
	v_and_b32_e32 v82, 0xffff0000, v82
	v_cndmask_b32_e64 v67, 0, v67, s[2:3]
	v_cndmask_b32_e64 v65, 0, v65, s[6:7]
	v_cndmask_b32_e64 v83, 0, v83, s[8:9]
	v_cndmask_b32_e64 v82, 0, v82, s[10:11]
	v_or_b32_e32 v83, v83, v67
	v_or_b32_e32 v82, v82, v65
	v_mfma_f32_4x4x4bf16_1k v[92:95], v[68:69], v[96:97], v[92:95]
	v_and_b32_e32 v65, 0x7070707, v9
	v_mfma_f32_4x4x4bf16_1k v[82:85], v[68:69], v[82:83], v[84:87]
	v_lshrrev_b32_e32 v69, 1, v9
	v_and_b32_e32 v69, 0x4040404, v69
	v_perm_b32 v67, s17, v62, v65
	v_perm_b32 v68, s18, v63, v65
	v_or_b32_e32 v69, 0x3020100, v69
	v_perm_b32 v67, v67, v68, v69
	v_perm_b32 v68, s19, v64, v65
	v_perm_b32 v65, s20, v66, v65
	v_perm_b32 v65, v68, v65, v69
	v_perm_b32 v69, v67, v65, s21
	v_perm_b32 v68, v67, v65, s22
	v_and_b32_e32 v65, 0x7c00, v17
	v_and_b32_e32 v67, 0x7c00, v16
	v_and_b32_e32 v86, 0x7c000000, v17
	v_and_b32_e32 v87, 0x7c000000, v16
	v_and_b32_e32 v88, 0xffff, v17
	v_and_b32_e32 v89, 0xffff, v16
	v_and_b32_e32 v97, 0xffff0000, v17
	v_and_b32_e32 v96, 0xffff0000, v16
	v_cmp_eq_u32_e64 s[2:3], 0, v65
	v_cmp_eq_u32_e64 s[6:7], 0, v67
	v_cmp_eq_u32_e64 s[8:9], 0, v86
	v_cmp_eq_u32_e64 s[10:11], 0, v87
	v_cndmask_b32_e64 v65, v88, 0, s[2:3]
	v_cndmask_b32_e64 v67, v89, 0, s[6:7]
	v_cndmask_b32_e64 v86, v97, 0, s[8:9]
	v_cndmask_b32_e64 v88, v96, 0, s[10:11]
	v_pk_mul_f32 v[80:81], v[80:81], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v87, v86, v65
	v_or_b32_e32 v86, v88, v67
	v_lshrrev_b32_e32 v65, 16, v80
	v_lshrrev_b32_e32 v67, 16, v81
	v_pk_mul_f32 v[80:81], v[96:97], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v81, 0xffff0000, v81
	v_and_b32_e32 v80, 0xffff0000, v80
	v_cndmask_b32_e64 v67, 0, v67, s[2:3]
	v_cndmask_b32_e64 v65, 0, v65, s[6:7]
	v_cndmask_b32_e64 v81, 0, v81, s[8:9]
	v_cndmask_b32_e64 v80, 0, v80, s[10:11]
	v_or_b32_e32 v81, v81, v67
	v_or_b32_e32 v80, v80, v65
	v_mfma_f32_4x4x4bf16_1k v[86:89], v[68:69], v[86:87], v[92:95]
	v_lshrrev_b32_e32 v65, 4, v6
	v_mfma_f32_4x4x4bf16_1k v[80:83], v[68:69], v[80:81], v[82:85]
	v_lshrrev_b32_e32 v69, 5, v6
	v_and_b32_e32 v65, 0x7070707, v65
	v_and_b32_e32 v69, 0x4040404, v69
	v_perm_b32 v67, s17, v62, v65
	v_perm_b32 v68, s18, v63, v65
	v_or_b32_e32 v69, 0x3020100, v69
	v_perm_b32 v67, v67, v68, v69
	v_perm_b32 v68, s19, v64, v65
	v_perm_b32 v65, s20, v66, v65
	v_perm_b32 v65, v68, v65, v69
	v_perm_b32 v69, v67, v65, s21
	v_perm_b32 v68, v67, v65, s22
	v_and_b32_e32 v65, 0x7c00, v11
	v_and_b32_e32 v67, 0x7c00, v10
	v_and_b32_e32 v84, 0x7c000000, v11
	v_and_b32_e32 v85, 0x7c000000, v10
	v_and_b32_e32 v91, 0xffff, v11
	v_and_b32_e32 v94, 0xffff, v10
	v_and_b32_e32 v93, 0xffff0000, v11
	v_and_b32_e32 v92, 0xffff0000, v10
	v_cmp_eq_u32_e64 s[2:3], 0, v65
	v_cmp_eq_u32_e64 s[6:7], 0, v67
	v_cmp_eq_u32_e64 s[8:9], 0, v84
	v_cmp_eq_u32_e64 s[10:11], 0, v85
	v_cndmask_b32_e64 v65, v91, 0, s[2:3]
	v_cndmask_b32_e64 v67, v94, 0, s[6:7]
	v_cndmask_b32_e64 v84, v93, 0, s[8:9]
	v_cndmask_b32_e64 v91, v92, 0, s[10:11]
	v_pk_mul_f32 v[76:77], v[76:77], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v85, v84, v65
	v_or_b32_e32 v84, v91, v67
	v_lshrrev_b32_e32 v65, 16, v76
	v_lshrrev_b32_e32 v67, 16, v77
	v_pk_mul_f32 v[76:77], v[92:93], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v77, 0xffff0000, v77
	v_and_b32_e32 v76, 0xffff0000, v76
	v_cndmask_b32_e64 v67, 0, v67, s[2:3]
	v_cndmask_b32_e64 v65, 0, v65, s[6:7]
	v_cndmask_b32_e64 v77, 0, v77, s[8:9]
	v_cndmask_b32_e64 v76, 0, v76, s[10:11]
	v_or_b32_e32 v77, v77, v67
	v_or_b32_e32 v76, v76, v65
	v_mfma_f32_4x4x4bf16_1k v[84:87], v[68:69], v[84:85], v[86:89]
	v_lshrrev_b32_e32 v65, 4, v7
	v_mfma_f32_4x4x4bf16_1k v[80:83], v[68:69], v[76:77], v[80:83]
	v_lshrrev_b32_e32 v69, 5, v7
	v_and_b32_e32 v65, 0x7070707, v65
	v_and_b32_e32 v69, 0x4040404, v69
	v_perm_b32 v67, s17, v62, v65
	v_perm_b32 v68, s18, v63, v65
	v_or_b32_e32 v69, 0x3020100, v69
	v_perm_b32 v67, v67, v68, v69
	v_perm_b32 v68, s19, v64, v65
	v_perm_b32 v65, s20, v66, v65
	v_perm_b32 v65, v68, v65, v69
	v_perm_b32 v69, v67, v65, s21
	v_perm_b32 v68, v67, v65, s22
	v_and_b32_e32 v65, 0x7c00, v13
	v_and_b32_e32 v67, 0x7c00, v12
	v_and_b32_e32 v88, 0x7c000000, v13
	v_and_b32_e32 v89, 0x7c000000, v12
	v_and_b32_e32 v91, 0xffff, v13
	v_and_b32_e32 v92, 0xffff, v12
	v_and_b32_e32 v77, 0xffff0000, v13
	v_and_b32_e32 v76, 0xffff0000, v12
	v_cmp_eq_u32_e64 s[2:3], 0, v65
	v_cmp_eq_u32_e64 s[6:7], 0, v67
	v_cmp_eq_u32_e64 s[8:9], 0, v88
	v_cmp_eq_u32_e64 s[10:11], 0, v89
	v_cndmask_b32_e64 v65, v91, 0, s[2:3]
	v_cndmask_b32_e64 v67, v92, 0, s[6:7]
	v_cndmask_b32_e64 v88, v77, 0, s[8:9]
	v_cndmask_b32_e64 v91, v76, 0, s[10:11]
	v_pk_mul_f32 v[74:75], v[74:75], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v89, v88, v65
	v_or_b32_e32 v88, v91, v67
	v_lshrrev_b32_e32 v65, 16, v74
	v_lshrrev_b32_e32 v67, 16, v75
	v_pk_mul_f32 v[74:75], v[76:77], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v75, 0xffff0000, v75
	v_and_b32_e32 v74, 0xffff0000, v74
	v_cndmask_b32_e64 v67, 0, v67, s[2:3]
	v_cndmask_b32_e64 v65, 0, v65, s[6:7]
	v_cndmask_b32_e64 v75, 0, v75, s[8:9]
	v_cndmask_b32_e64 v74, 0, v74, s[10:11]
	v_or_b32_e32 v75, v75, v67
	v_or_b32_e32 v74, v74, v65
	v_mfma_f32_4x4x4bf16_1k v[84:87], v[68:69], v[88:89], v[84:87]
	v_lshrrev_b32_e32 v65, 4, v8
	v_mfma_f32_4x4x4bf16_1k v[74:77], v[68:69], v[74:75], v[80:83]
	v_lshrrev_b32_e32 v69, 5, v8
	v_and_b32_e32 v65, 0x7070707, v65
	v_and_b32_e32 v69, 0x4040404, v69
	v_perm_b32 v67, s17, v62, v65
	v_perm_b32 v68, s18, v63, v65
	v_or_b32_e32 v69, 0x3020100, v69
	v_perm_b32 v67, v67, v68, v69
	v_perm_b32 v68, s19, v64, v65
	v_perm_b32 v65, s20, v66, v65
	v_perm_b32 v65, v68, v65, v69
	v_perm_b32 v69, v67, v65, s21
	v_perm_b32 v68, v67, v65, s22
	v_and_b32_e32 v65, 0x7c00, v3
	v_and_b32_e32 v67, 0x7c00, v2
	v_and_b32_e32 v80, 0x7c000000, v3
	v_and_b32_e32 v81, 0x7c000000, v2
	v_and_b32_e32 v82, 0xffff, v3
	v_and_b32_e32 v83, 0xffff, v2
	v_and_b32_e32 v89, 0xffff0000, v3
	v_and_b32_e32 v88, 0xffff0000, v2
	v_cmp_eq_u32_e64 s[2:3], 0, v65
	v_cmp_eq_u32_e64 s[6:7], 0, v67
	v_cmp_eq_u32_e64 s[8:9], 0, v80
	v_cmp_eq_u32_e64 s[10:11], 0, v81
	v_cndmask_b32_e64 v65, v82, 0, s[2:3]
	v_cndmask_b32_e64 v67, v83, 0, s[6:7]
	v_cndmask_b32_e64 v80, v89, 0, s[8:9]
	v_cndmask_b32_e64 v82, v88, 0, s[10:11]
	v_pk_mul_f32 v[72:73], v[72:73], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v81, v80, v65
	v_or_b32_e32 v80, v82, v67
	v_lshrrev_b32_e32 v65, 16, v72
	v_lshrrev_b32_e32 v67, 16, v73
	v_pk_mul_f32 v[72:73], v[88:89], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v73, 0xffff0000, v73
	v_and_b32_e32 v72, 0xffff0000, v72
	v_cndmask_b32_e64 v67, 0, v67, s[2:3]
	v_cndmask_b32_e64 v65, 0, v65, s[6:7]
	v_cndmask_b32_e64 v73, 0, v73, s[8:9]
	v_cndmask_b32_e64 v72, 0, v72, s[10:11]
	v_or_b32_e32 v73, v73, v67
	v_or_b32_e32 v72, v72, v65
	v_lshrrev_b32_e32 v65, 4, v9
	v_lshrrev_b32_e32 v67, 5, v9
	v_and_b32_e32 v65, 0x7070707, v65
	v_and_b32_e32 v67, 0x4040404, v67
	v_perm_b32 v62, s17, v62, v65
	v_perm_b32 v63, s18, v63, v65
	v_or_b32_e32 v67, 0x3020100, v67
	v_perm_b32 v62, v62, v63, v67
	v_perm_b32 v63, s19, v64, v65
	v_perm_b32 v64, s20, v66, v65
	v_perm_b32 v63, v63, v64, v67
	v_and_b32_e32 v64, 0x7c000000, v5
	v_and_b32_e32 v65, 0x7c000000, v4
	v_mfma_f32_4x4x4bf16_1k v[80:83], v[68:69], v[80:81], v[84:87]
	v_perm_b32 v67, v62, v63, s21
	v_mfma_f32_4x4x4bf16_1k v[72:75], v[68:69], v[72:73], v[74:77]
	v_perm_b32 v66, v62, v63, s22
	v_and_b32_e32 v63, 0x7c00, v4
	v_and_b32_e32 v69, 0xffff0000, v5
	v_and_b32_e32 v68, 0xffff0000, v4
	v_cmp_eq_u32_e64 s[8:9], 0, v64
	v_cmp_eq_u32_e64 s[10:11], 0, v65
	v_and_b32_e32 v62, 0x7c00, v5
	v_cmp_eq_u32_e64 s[6:7], 0, v63
	v_cndmask_b32_e64 v63, v69, 0, s[8:9]
	v_cndmask_b32_e64 v64, v68, 0, s[10:11]
	v_pk_mul_f32 v[70:71], v[70:71], s[16:17] op_sel_hi:[1,0]
	v_pk_mul_f32 v[68:69], v[68:69], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v76, 0xffff, v5
	v_and_b32_e32 v77, 0xffff, v4
	v_cmp_eq_u32_e64 s[2:3], 0, v62
	v_lshrrev_b32_e32 v70, 16, v70
	v_lshrrev_b32_e32 v71, 16, v71
	v_and_b32_e32 v69, 0xffff0000, v69
	v_and_b32_e32 v68, 0xffff0000, v68
	v_cndmask_b32_e64 v62, v76, 0, s[2:3]
	v_cndmask_b32_e64 v76, v77, 0, s[6:7]
	v_cndmask_b32_e64 v71, 0, v71, s[2:3]
	v_cndmask_b32_e64 v70, 0, v70, s[6:7]
	v_cndmask_b32_e64 v69, 0, v69, s[8:9]
	v_cndmask_b32_e64 v68, 0, v68, s[10:11]
	v_or_b32_e32 v63, v63, v62
	v_or_b32_e32 v62, v64, v76
	v_or_b32_e32 v69, v69, v71
	v_or_b32_e32 v68, v68, v70
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[66:67], v[62:63], v[80:83]
                                        ; implicit-def: $vgpr86_vgpr87
                                        ; implicit-def: $vgpr89
                                        ; implicit-def: $vgpr85
                                        ; implicit-def: $vgpr83
                                        ; implicit-def: $vgpr81
                                        ; implicit-def: $vgpr77
                                        ; implicit-def: $vgpr71
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[66:67], v[68:69], v[72:75]
                                        ; implicit-def: $vgpr75
                                        ; implicit-def: $vgpr73
.LBB0_25:
	s_andn2_saveexec_b64 s[6:7], s[14:15]
	s_cbranch_execz .LBB0_27
; %bb.26:
	s_mov_b32 s8, 0x47800000
	v_and_b32_e32 v63, 0xffff0000, v27
	v_and_b32_e32 v62, 0xffff0000, v26
	v_pk_mul_f32 v[64:65], v[88:89], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v66, 0x7c000000, v27
	v_lshrrev_b32_e32 v64, 16, v64
	v_pk_mul_f32 v[62:63], v[62:63], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v67, 0x7c000000, v26
	v_and_b32_e32 v68, 0x7c00, v27
	v_and_b32_e32 v63, 0xffff0000, v63
	v_cndmask_b32_e32 v64, 0, v64, vcc
	v_cmp_eq_u32_e32 vcc, 0, v66
	v_lshrrev_b32_e32 v65, 16, v65
	v_and_b32_e32 v62, 0xffff0000, v62
	v_cmp_eq_u32_e64 s[2:3], 0, v68
	v_cndmask_b32_e32 v63, 0, v63, vcc
	v_cmp_eq_u32_e32 vcc, 0, v67
	v_cndmask_b32_e64 v65, 0, v65, s[2:3]
	v_cndmask_b32_e32 v62, 0, v62, vcc
	v_or_b32_e32 v63, v63, v65
	v_or_b32_e32 v62, v62, v64
	s_mov_b32 s2, 0x42424242
	v_mov_b32_e32 v64, 0x4241413f
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[86:87], v[62:63], 0
	v_lshrrev_b32_e32 v87, 1, v7
	v_and_b32_e32 v62, 0x7070707, v7
	s_mov_b32 s3, 0xc1c1c2c2
	v_mov_b32_e32 v88, 0xc2c2c2c2
	v_and_b32_e32 v87, 0x4040404, v87
	v_perm_b32 v63, s2, v64, v62
	v_perm_b32 v86, s3, v88, v62
	v_or_b32_e32 v87, 0x3020100, v87
	s_mov_b32 s9, 0xe2b28a54
	v_mov_b32_e32 v89, 0x18c85080
	s_mov_b32 s10, 0x20b00c44
	v_mov_b32_e32 v91, 0x82a6d0fe
	v_perm_b32 v86, v63, v86, v87
	v_perm_b32 v63, s9, v89, v62
	v_perm_b32 v62, s10, v91, v62
	v_perm_b32 v62, v63, v62, v87
	s_mov_b32 s11, 0x7030602
	s_mov_b32 s14, 0x5010400
	v_and_b32_e32 v92, 0x7c00, v29
	v_pk_mul_f32 v[84:85], v[84:85], s[8:9] op_sel_hi:[1,0]
	v_perm_b32 v63, v86, v62, s11
	v_perm_b32 v62, v86, v62, s14
	v_and_b32_e32 v93, 0x7c00, v28
	v_and_b32_e32 v87, 0xffff0000, v29
	v_and_b32_e32 v86, 0xffff0000, v28
	v_lshrrev_b32_e32 v97, 16, v85
	v_cmp_eq_u32_e32 vcc, 0, v92
	v_and_b32_e32 v94, 0x7c000000, v29
	v_lshrrev_b32_e32 v96, 16, v84
	v_pk_mul_f32 v[84:85], v[86:87], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v86, 0, v97, vcc
	v_cmp_eq_u32_e32 vcc, 0, v93
	v_and_b32_e32 v95, 0x7c000000, v28
	v_and_b32_e32 v85, 0xffff0000, v85
	v_cndmask_b32_e32 v87, 0, v96, vcc
	v_cmp_eq_u32_e32 vcc, 0, v94
	v_and_b32_e32 v84, 0xffff0000, v84
	v_cndmask_b32_e32 v85, 0, v85, vcc
	v_cmp_eq_u32_e32 vcc, 0, v95
	v_cndmask_b32_e32 v84, 0, v84, vcc
	v_or_b32_e32 v85, v85, v86
	v_or_b32_e32 v84, v84, v87
	v_and_b32_e32 v86, 0x7c00, v15
	v_pk_mul_f32 v[82:83], v[82:83], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[62:63], v[84:85], v[66:69]
	v_lshrrev_b32_e32 v85, 1, v8
	v_and_b32_e32 v62, 0x7070707, v8
	v_and_b32_e32 v85, 0x4040404, v85
	v_perm_b32 v63, s2, v64, v62
	v_perm_b32 v84, s3, v88, v62
	v_or_b32_e32 v85, 0x3020100, v85
	v_perm_b32 v84, v63, v84, v85
	v_perm_b32 v63, s9, v89, v62
	v_perm_b32 v62, s10, v91, v62
	v_perm_b32 v62, v63, v62, v85
	v_perm_b32 v63, v84, v62, s11
	v_perm_b32 v62, v84, v62, s14
	v_and_b32_e32 v87, 0x7c00, v14
	v_and_b32_e32 v85, 0xffff0000, v15
	v_and_b32_e32 v84, 0xffff0000, v14
	v_lshrrev_b32_e32 v95, 16, v83
	v_cmp_eq_u32_e32 vcc, 0, v86
	v_and_b32_e32 v92, 0x7c000000, v15
	v_lshrrev_b32_e32 v94, 16, v82
	v_pk_mul_f32 v[82:83], v[84:85], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v84, 0, v95, vcc
	v_cmp_eq_u32_e32 vcc, 0, v87
	v_and_b32_e32 v93, 0x7c000000, v14
	v_and_b32_e32 v83, 0xffff0000, v83
	v_cndmask_b32_e32 v85, 0, v94, vcc
	v_cmp_eq_u32_e32 vcc, 0, v92
	v_and_b32_e32 v82, 0xffff0000, v82
	v_cndmask_b32_e32 v83, 0, v83, vcc
	v_cmp_eq_u32_e32 vcc, 0, v93
	v_cndmask_b32_e32 v82, 0, v82, vcc
	v_or_b32_e32 v83, v83, v84
	v_or_b32_e32 v82, v82, v85
	v_and_b32_e32 v84, 0x7c00, v17
	v_pk_mul_f32 v[80:81], v[80:81], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[62:63], v[82:83], v[66:69]
	v_lshrrev_b32_e32 v83, 1, v9
	v_and_b32_e32 v62, 0x7070707, v9
	v_and_b32_e32 v83, 0x4040404, v83
	v_perm_b32 v63, s2, v64, v62
	v_perm_b32 v82, s3, v88, v62
	v_or_b32_e32 v83, 0x3020100, v83
	v_perm_b32 v82, v63, v82, v83
	v_perm_b32 v63, s9, v89, v62
	v_perm_b32 v62, s10, v91, v62
	v_perm_b32 v62, v63, v62, v83
	v_perm_b32 v63, v82, v62, s11
	v_perm_b32 v62, v82, v62, s14
	v_and_b32_e32 v85, 0x7c00, v16
	v_and_b32_e32 v83, 0xffff0000, v17
	v_and_b32_e32 v82, 0xffff0000, v16
	v_lshrrev_b32_e32 v93, 16, v81
	v_cmp_eq_u32_e32 vcc, 0, v84
	v_and_b32_e32 v86, 0x7c000000, v17
	v_lshrrev_b32_e32 v92, 16, v80
	v_pk_mul_f32 v[80:81], v[82:83], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v82, 0, v93, vcc
	v_cmp_eq_u32_e32 vcc, 0, v85
	v_and_b32_e32 v87, 0x7c000000, v16
	v_and_b32_e32 v81, 0xffff0000, v81
	v_cndmask_b32_e32 v83, 0, v92, vcc
	v_cmp_eq_u32_e32 vcc, 0, v86
	v_and_b32_e32 v80, 0xffff0000, v80
	v_cndmask_b32_e32 v81, 0, v81, vcc
	v_cmp_eq_u32_e32 vcc, 0, v87
	v_cndmask_b32_e32 v80, 0, v80, vcc
	v_or_b32_e32 v81, v81, v82
	v_or_b32_e32 v80, v80, v83
	v_and_b32_e32 v82, 0x7c00, v11
	v_pk_mul_f32 v[76:77], v[76:77], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[62:63], v[80:81], v[66:69]
	v_lshrrev_b32_e32 v62, 4, v6
	v_lshrrev_b32_e32 v81, 5, v6
	v_and_b32_e32 v62, 0x7070707, v62
	v_and_b32_e32 v81, 0x4040404, v81
	v_perm_b32 v63, s2, v64, v62
	v_perm_b32 v80, s3, v88, v62
	v_or_b32_e32 v81, 0x3020100, v81
	v_perm_b32 v80, v63, v80, v81
	v_perm_b32 v63, s9, v89, v62
	v_perm_b32 v62, s10, v91, v62
	v_perm_b32 v62, v63, v62, v81
	v_perm_b32 v63, v80, v62, s11
	v_perm_b32 v62, v80, v62, s14
	v_and_b32_e32 v83, 0x7c00, v10
	v_and_b32_e32 v81, 0xffff0000, v11
	v_and_b32_e32 v80, 0xffff0000, v10
	v_lshrrev_b32_e32 v87, 16, v77
	v_cmp_eq_u32_e32 vcc, 0, v82
	v_and_b32_e32 v84, 0x7c000000, v11
	v_lshrrev_b32_e32 v86, 16, v76
	v_pk_mul_f32 v[76:77], v[80:81], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v80, 0, v87, vcc
	v_cmp_eq_u32_e32 vcc, 0, v83
	v_and_b32_e32 v85, 0x7c000000, v10
	v_and_b32_e32 v77, 0xffff0000, v77
	v_cndmask_b32_e32 v81, 0, v86, vcc
	v_cmp_eq_u32_e32 vcc, 0, v84
	v_and_b32_e32 v76, 0xffff0000, v76
	v_cndmask_b32_e32 v77, 0, v77, vcc
	v_cmp_eq_u32_e32 vcc, 0, v85
	v_cndmask_b32_e32 v76, 0, v76, vcc
	v_or_b32_e32 v77, v77, v80
	v_or_b32_e32 v76, v76, v81
	v_and_b32_e32 v80, 0x7c00, v13
	v_pk_mul_f32 v[74:75], v[74:75], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[62:63], v[76:77], v[66:69]
	v_lshrrev_b32_e32 v62, 4, v7
	v_lshrrev_b32_e32 v77, 5, v7
	v_and_b32_e32 v62, 0x7070707, v62
	v_and_b32_e32 v77, 0x4040404, v77
	v_perm_b32 v63, s2, v64, v62
	v_perm_b32 v76, s3, v88, v62
	v_or_b32_e32 v77, 0x3020100, v77
	v_perm_b32 v76, v63, v76, v77
	v_perm_b32 v63, s9, v89, v62
	v_perm_b32 v62, s10, v91, v62
	v_perm_b32 v62, v63, v62, v77
	v_perm_b32 v63, v76, v62, s11
	v_perm_b32 v62, v76, v62, s14
	v_and_b32_e32 v81, 0x7c00, v12
	v_and_b32_e32 v77, 0xffff0000, v13
	v_and_b32_e32 v76, 0xffff0000, v12
	v_lshrrev_b32_e32 v85, 16, v75
	v_cmp_eq_u32_e32 vcc, 0, v80
	v_and_b32_e32 v82, 0x7c000000, v13
	v_lshrrev_b32_e32 v84, 16, v74
	v_pk_mul_f32 v[74:75], v[76:77], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v76, 0, v85, vcc
	v_cmp_eq_u32_e32 vcc, 0, v81
	v_and_b32_e32 v83, 0x7c000000, v12
	v_and_b32_e32 v75, 0xffff0000, v75
	v_cndmask_b32_e32 v77, 0, v84, vcc
	v_cmp_eq_u32_e32 vcc, 0, v82
	v_and_b32_e32 v74, 0xffff0000, v74
	v_cndmask_b32_e32 v75, 0, v75, vcc
	v_cmp_eq_u32_e32 vcc, 0, v83
	v_cndmask_b32_e32 v74, 0, v74, vcc
	v_or_b32_e32 v75, v75, v76
	v_or_b32_e32 v74, v74, v77
	v_and_b32_e32 v76, 0x7c00, v3
	v_pk_mul_f32 v[72:73], v[72:73], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[62:63], v[74:75], v[66:69]
	v_lshrrev_b32_e32 v62, 4, v8
	v_lshrrev_b32_e32 v75, 5, v8
	v_and_b32_e32 v62, 0x7070707, v62
	v_and_b32_e32 v75, 0x4040404, v75
	v_perm_b32 v63, s2, v64, v62
	v_perm_b32 v74, s3, v88, v62
	v_or_b32_e32 v75, 0x3020100, v75
	v_perm_b32 v74, v63, v74, v75
	v_perm_b32 v63, s9, v89, v62
	v_perm_b32 v62, s10, v91, v62
	v_perm_b32 v62, v63, v62, v75
	v_perm_b32 v63, v74, v62, s11
	v_perm_b32 v62, v74, v62, s14
	v_and_b32_e32 v77, 0x7c00, v2
	v_and_b32_e32 v75, 0xffff0000, v3
	v_and_b32_e32 v74, 0xffff0000, v2
	v_lshrrev_b32_e32 v83, 16, v73
	v_cmp_eq_u32_e32 vcc, 0, v76
	v_and_b32_e32 v80, 0x7c000000, v3
	v_lshrrev_b32_e32 v82, 16, v72
	v_pk_mul_f32 v[72:73], v[74:75], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v74, 0, v83, vcc
	v_cmp_eq_u32_e32 vcc, 0, v77
	v_and_b32_e32 v81, 0x7c000000, v2
	v_and_b32_e32 v73, 0xffff0000, v73
	v_cndmask_b32_e32 v75, 0, v82, vcc
	v_cmp_eq_u32_e32 vcc, 0, v80
	v_and_b32_e32 v72, 0xffff0000, v72
	v_cndmask_b32_e32 v73, 0, v73, vcc
	v_cmp_eq_u32_e32 vcc, 0, v81
	v_cndmask_b32_e32 v72, 0, v72, vcc
	v_or_b32_e32 v73, v73, v74
	v_or_b32_e32 v72, v72, v75
	v_pk_mul_f32 v[70:71], v[70:71], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v74, 0x7c00, v4
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[62:63], v[72:73], v[66:69]
	v_lshrrev_b32_e32 v62, 4, v9
	v_lshrrev_b32_e32 v72, 5, v9
	v_and_b32_e32 v62, 0x7070707, v62
	v_and_b32_e32 v72, 0x4040404, v72
	v_perm_b32 v63, s2, v64, v62
	v_perm_b32 v64, s3, v88, v62
	v_or_b32_e32 v72, 0x3020100, v72
	v_perm_b32 v64, v63, v64, v72
	v_perm_b32 v63, s9, v89, v62
	v_perm_b32 v62, s10, v91, v62
	v_perm_b32 v62, v63, v62, v72
	v_perm_b32 v63, v64, v62, s11
	v_perm_b32 v62, v64, v62, s14
	v_and_b32_e32 v64, 0x7c00, v5
	v_and_b32_e32 v73, 0xffff0000, v5
	v_and_b32_e32 v72, 0xffff0000, v4
	v_lshrrev_b32_e32 v80, 16, v71
	v_cmp_eq_u32_e32 vcc, 0, v64
	v_and_b32_e32 v75, 0x7c000000, v5
	v_lshrrev_b32_e32 v77, 16, v70
	v_pk_mul_f32 v[70:71], v[72:73], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v64, 0, v80, vcc
	v_cmp_eq_u32_e32 vcc, 0, v74
	v_and_b32_e32 v76, 0x7c000000, v4
	v_and_b32_e32 v71, 0xffff0000, v71
	v_cndmask_b32_e32 v72, 0, v77, vcc
	v_cmp_eq_u32_e32 vcc, 0, v75
	v_and_b32_e32 v70, 0xffff0000, v70
	v_cndmask_b32_e32 v71, 0, v71, vcc
	v_cmp_eq_u32_e32 vcc, 0, v76
	v_cndmask_b32_e32 v70, 0, v70, vcc
	v_or_b32_e32 v71, v71, v64
	v_or_b32_e32 v70, v70, v72
	v_mov_b32_e32 v65, 0
	v_mov_b32_e32 v64, v65
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[62:63], v[70:71], v[66:69]
	v_mov_b32_e32 v63, v65
	v_mov_b32_e32 v62, v65
.LBB0_27:
	s_or_b64 exec, exec, s[6:7]
.LBB0_28:
	s_or_b64 exec, exec, s[12:13]
	v_cmp_eq_u32_e32 vcc, 1, v79
	v_cndmask_b32_e32 v62, v62, v63, vcc
	v_cmp_eq_u32_e64 s[2:3], 2, v79
	v_cndmask_b32_e32 v63, v66, v67, vcc
	v_cmp_eq_u32_e64 s[6:7], 3, v79
	v_cndmask_b32_e64 v63, v63, v68, s[2:3]
	v_cndmask_b32_e64 v62, v62, v64, s[2:3]
	v_cndmask_b32_e64 v63, v63, v69, s[6:7]
	v_cndmask_b32_e64 v62, v62, v65, s[6:7]
	v_mul_f32_e32 v63, 0x37800000, v63
	v_add_f32_e32 v62, v62, v63
	v_mul_f32_e32 v62, v98, v62
	v_add_f32_e32 v90, v90, v62
.LBB0_29:
	s_or_b64 exec, exec, s[54:55]
	s_branch .LBB0_34
.LBB0_30:
                                        ; implicit-def: $vgpr90
	s_and_b64 vcc, exec, s[2:3]
	s_cbranch_vccz .LBB0_34
; %bb.31:
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v66, 1, v34
	v_and_b32_e32 v68, 0x7070707, v34
	s_mov_b32 s8, 0x42424242
	v_mov_b32_e32 v62, 0x4241413f
	s_mov_b32 s9, 0xc1c1c2c2
	v_mov_b32_e32 v63, 0xc2c2c2c2
	v_and_b32_e32 v66, 0x4040404, v66
	v_lshrrev_b32_e32 v72, 1, v30
	v_perm_b32 v64, s8, v62, v68
	v_perm_b32 v65, s9, v63, v68
	v_or_b32_e32 v69, 0x3020100, v66
	v_and_b32_e32 v66, 0x7070707, v30
	v_and_b32_e32 v72, 0x4040404, v72
	v_perm_b32 v70, v64, v65, v69
	s_mov_b32 s10, 0xe2b28a54
	v_mov_b32_e32 v64, 0x18c85080
	s_mov_b32 s11, 0x20b00c44
	v_mov_b32_e32 v65, 0x82a6d0fe
	v_perm_b32 v67, s8, v62, v66
	v_perm_b32 v71, s9, v63, v66
	v_or_b32_e32 v72, 0x3020100, v72
	v_perm_b32 v71, v67, v71, v72
	v_perm_b32 v67, s10, v64, v66
	v_perm_b32 v66, s11, v65, v66
	s_mov_b32 s12, 0x7030602
	s_mov_b32 s13, 0x5010400
	v_perm_b32 v66, v67, v66, v72
	v_perm_b32 v67, v71, v66, s12
	v_perm_b32 v66, v71, v66, s13
	v_perm_b32 v71, s10, v64, v68
	v_perm_b32 v68, s11, v65, v68
	v_perm_b32 v72, v71, v68, v69
	v_perm_b32 v71, v70, v72, s12
	v_perm_b32 v70, v70, v72, s13
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[66:67], v[54:55], 0
	v_lshrrev_b32_e32 v76, 1, v31
	v_mfma_f32_4x4x4bf16_1k v[70:73], v[70:71], v[58:59], 0
	v_lshrrev_b32_e32 v59, 1, v35
	v_and_b32_e32 v58, 0x7070707, v35
	v_and_b32_e32 v59, 0x4040404, v59
	v_perm_b32 v54, s8, v62, v58
	v_perm_b32 v55, s9, v63, v58
	v_or_b32_e32 v59, 0x3020100, v59
	v_perm_b32 v74, v54, v55, v59
	v_and_b32_e32 v54, 0x7070707, v31
	v_and_b32_e32 v76, 0x4040404, v76
	v_perm_b32 v55, s8, v62, v54
	v_perm_b32 v75, s9, v63, v54
	v_or_b32_e32 v76, 0x3020100, v76
	v_perm_b32 v75, v55, v75, v76
	v_perm_b32 v55, s10, v64, v54
	v_perm_b32 v54, s11, v65, v54
	v_perm_b32 v54, v55, v54, v76
	v_perm_b32 v55, v75, v54, s12
	v_perm_b32 v54, v75, v54, s13
	v_perm_b32 v75, s10, v64, v58
	v_perm_b32 v58, s11, v65, v58
	v_perm_b32 v58, v75, v58, v59
	v_perm_b32 v59, v74, v58, s12
	v_perm_b32 v58, v74, v58, s13
	v_mfma_f32_4x4x4bf16_1k v[54:57], v[54:55], v[56:57], v[66:69]
	v_cmp_eq_u32_e32 vcc, 1, v79
	v_lshrrev_b32_e32 v69, 1, v36
	v_and_b32_e32 v68, 0x7070707, v36
	v_and_b32_e32 v69, 0x4040404, v69
	v_mfma_f32_4x4x4bf16_1k v[58:61], v[58:59], v[60:61], v[70:73]
	v_perm_b32 v66, s8, v62, v68
	v_perm_b32 v67, s9, v63, v68
	v_or_b32_e32 v69, 0x3020100, v69
	v_lshrrev_b32_e32 v72, 1, v32
	v_perm_b32 v70, v66, v67, v69
	v_and_b32_e32 v66, 0x7070707, v32
	v_and_b32_e32 v72, 0x4040404, v72
	v_perm_b32 v67, s8, v62, v66
	v_perm_b32 v71, s9, v63, v66
	v_or_b32_e32 v72, 0x3020100, v72
	v_perm_b32 v71, v67, v71, v72
	v_perm_b32 v67, s10, v64, v66
	v_perm_b32 v66, s11, v65, v66
	v_perm_b32 v66, v67, v66, v72
	v_perm_b32 v67, v71, v66, s12
	v_perm_b32 v66, v71, v66, s13
	v_perm_b32 v71, s10, v64, v68
	v_perm_b32 v68, s11, v65, v68
	v_perm_b32 v68, v71, v68, v69
	v_perm_b32 v69, v70, v68, s12
	v_perm_b32 v68, v70, v68, s13
	v_mfma_f32_4x4x4bf16_1k v[54:57], v[66:67], v[46:47], v[54:57]
	v_cmp_eq_u32_e64 s[2:3], 2, v79
	v_mfma_f32_4x4x4bf16_1k v[58:61], v[68:69], v[50:51], v[58:61]
	v_lshrrev_b32_e32 v51, 1, v37
	v_and_b32_e32 v50, 0x7070707, v37
	v_and_b32_e32 v51, 0x4040404, v51
	v_perm_b32 v46, s8, v62, v50
	v_perm_b32 v47, s9, v63, v50
	v_or_b32_e32 v51, 0x3020100, v51
	v_lshrrev_b32_e32 v68, 1, v33
	v_perm_b32 v66, v46, v47, v51
	v_and_b32_e32 v46, 0x7070707, v33
	v_and_b32_e32 v68, 0x4040404, v68
	v_perm_b32 v47, s8, v62, v46
	v_perm_b32 v67, s9, v63, v46
	v_or_b32_e32 v68, 0x3020100, v68
	v_perm_b32 v67, v47, v67, v68
	v_perm_b32 v47, s10, v64, v46
	v_perm_b32 v46, s11, v65, v46
	v_perm_b32 v46, v47, v46, v68
	v_perm_b32 v47, v67, v46, s12
	v_perm_b32 v46, v67, v46, s13
	v_perm_b32 v67, s10, v64, v50
	v_perm_b32 v50, s11, v65, v50
	v_perm_b32 v50, v67, v50, v51
	v_perm_b32 v51, v66, v50, s12
	v_perm_b32 v50, v66, v50, s13
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[46:47], v[48:49], v[54:57]
	v_cmp_eq_u32_e64 s[6:7], 3, v79
	v_lshrrev_b32_e32 v54, 4, v34
	v_lshrrev_b32_e32 v34, 5, v34
	v_and_b32_e32 v56, 0x7070707, v54
	v_and_b32_e32 v34, 0x4040404, v34
	v_perm_b32 v54, s8, v62, v56
	v_perm_b32 v55, s9, v63, v56
	v_or_b32_e32 v34, 0x3020100, v34
	v_mfma_f32_4x4x4bf16_1k v[50:53], v[50:51], v[52:53], v[58:61]
	s_nop 0
	v_perm_b32 v58, v54, v55, v34
	v_lshrrev_b32_e32 v54, 4, v30
	v_lshrrev_b32_e32 v30, 5, v30
	v_and_b32_e32 v54, 0x7070707, v54
	v_and_b32_e32 v30, 0x4040404, v30
	v_perm_b32 v55, s8, v62, v54
	v_perm_b32 v57, s9, v63, v54
	v_or_b32_e32 v30, 0x3020100, v30
	v_perm_b32 v57, v55, v57, v30
	v_perm_b32 v55, s10, v64, v54
	v_perm_b32 v54, s11, v65, v54
	v_perm_b32 v30, v55, v54, v30
	v_perm_b32 v55, v57, v30, s12
	v_perm_b32 v54, v57, v30, s13
	v_perm_b32 v30, s10, v64, v56
	v_perm_b32 v56, s11, v65, v56
	v_perm_b32 v30, v30, v56, v34
	v_perm_b32 v57, v58, v30, s12
	v_perm_b32 v56, v58, v30, s13
	v_lshrrev_b32_e32 v30, 4, v35
	v_lshrrev_b32_e32 v35, 5, v35
	v_and_b32_e32 v34, 0x7070707, v30
	v_and_b32_e32 v35, 0x4040404, v35
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[54:55], v[38:39], v[46:49]
	v_perm_b32 v30, s8, v62, v34
	v_perm_b32 v38, s9, v63, v34
	v_or_b32_e32 v35, 0x3020100, v35
	v_mfma_f32_4x4x4bf16_1k v[50:53], v[56:57], v[42:43], v[50:53]
	v_perm_b32 v42, v30, v38, v35
	v_lshrrev_b32_e32 v30, 4, v31
	v_lshrrev_b32_e32 v31, 5, v31
	v_and_b32_e32 v30, 0x7070707, v30
	v_and_b32_e32 v31, 0x4040404, v31
	v_perm_b32 v38, s8, v62, v30
	v_perm_b32 v39, s9, v63, v30
	v_or_b32_e32 v31, 0x3020100, v31
	v_perm_b32 v38, v38, v39, v31
	v_perm_b32 v39, s10, v64, v30
	v_perm_b32 v30, s11, v65, v30
	v_perm_b32 v30, v39, v30, v31
	v_perm_b32 v31, v38, v30, s12
	v_perm_b32 v30, v38, v30, s13
	v_perm_b32 v38, s10, v64, v34
	v_perm_b32 v34, s11, v65, v34
	v_perm_b32 v34, v38, v34, v35
	v_perm_b32 v35, v42, v34, s12
	v_perm_b32 v34, v42, v34, s13
	v_mfma_f32_4x4x4bf16_1k v[38:41], v[30:31], v[40:41], v[46:49]
	v_lshrrev_b32_e32 v30, 4, v36
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[34:35], v[44:45], v[50:53]
	v_lshrrev_b32_e32 v35, 5, v36
	v_and_b32_e32 v34, 0x7070707, v30
	v_and_b32_e32 v35, 0x4040404, v35
	v_perm_b32 v30, s8, v62, v34
	v_perm_b32 v31, s9, v63, v34
	v_or_b32_e32 v35, 0x3020100, v35
	v_perm_b32 v36, v30, v31, v35
	v_lshrrev_b32_e32 v30, 4, v32
	v_lshrrev_b32_e32 v32, 5, v32
	v_and_b32_e32 v30, 0x7070707, v30
	v_and_b32_e32 v32, 0x4040404, v32
	v_perm_b32 v31, s8, v62, v30
	v_perm_b32 v46, s9, v63, v30
	v_or_b32_e32 v32, 0x3020100, v32
	v_perm_b32 v46, v31, v46, v32
	v_perm_b32 v31, s10, v64, v30
	v_perm_b32 v30, s11, v65, v30
	v_perm_b32 v30, v31, v30, v32
	v_perm_b32 v32, s10, v64, v34
	v_perm_b32 v34, s11, v65, v34
	v_perm_b32 v32, v32, v34, v35
	v_perm_b32 v31, v46, v30, s12
	v_perm_b32 v30, v46, v30, s13
	v_perm_b32 v35, v36, v32, s12
	v_perm_b32 v34, v36, v32, s13
	v_mfma_f32_4x4x4bf16_1k v[38:41], v[30:31], v[18:19], v[38:41]
	v_lshrrev_b32_e32 v18, 4, v37
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[34:35], v[22:23], v[42:45]
	v_lshrrev_b32_e32 v23, 5, v37
	v_and_b32_e32 v22, 0x7070707, v18
	v_and_b32_e32 v23, 0x4040404, v23
	v_perm_b32 v18, s8, v62, v22
	v_perm_b32 v19, s9, v63, v22
	v_or_b32_e32 v23, 0x3020100, v23
	v_perm_b32 v30, v18, v19, v23
	v_lshrrev_b32_e32 v18, 4, v33
	v_lshrrev_b32_e32 v32, 5, v33
	v_and_b32_e32 v18, 0x7070707, v18
	v_and_b32_e32 v32, 0x4040404, v32
	v_perm_b32 v19, s8, v62, v18
	v_perm_b32 v31, s9, v63, v18
	v_or_b32_e32 v32, 0x3020100, v32
	v_perm_b32 v31, v19, v31, v32
	v_perm_b32 v19, s10, v64, v18
	v_perm_b32 v18, s11, v65, v18
	v_perm_b32 v18, v19, v18, v32
	v_perm_b32 v19, v31, v18, s12
	v_perm_b32 v18, v31, v18, s13
	v_perm_b32 v31, s10, v64, v22
	v_perm_b32 v22, s11, v65, v22
	v_perm_b32 v22, v31, v22, v23
	v_perm_b32 v23, v30, v22, s12
	v_perm_b32 v22, v30, v22, s13
	v_mfma_f32_4x4x4bf16_1k v[18:21], v[18:19], v[20:21], v[38:41]
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[22:25], v[22:23], v[24:25], v[42:45]
	s_nop 2
	v_cndmask_b32_e32 v18, v18, v19, vcc
	v_cndmask_b32_e64 v18, v18, v20, s[2:3]
	v_cndmask_b32_e64 v18, v18, v21, s[6:7]
	v_cvt_f32_f16_e32 v21, v100
	v_cvt_f32_f16_e32 v20, v99
	v_cndmask_b32_e32 v19, v22, v23, vcc
	v_cndmask_b32_e64 v19, v19, v24, s[2:3]
	v_cndmask_b32_e64 v19, v19, v25, s[6:7]
	v_pk_mul_f32 v[18:19], v[18:19], v[20:21]
	v_add_f32_e32 v90, v18, v19
	s_and_saveexec_b64 s[2:3], s[0:1]
	s_cbranch_execz .LBB0_33
; %bb.32:
	v_lshrrev_b32_e32 v21, 1, v6
	v_and_b32_e32 v18, 0x7070707, v6
	v_and_b32_e32 v21, 0x4040404, v21
	v_perm_b32 v19, s8, v62, v18
	v_perm_b32 v20, s9, v63, v18
	v_or_b32_e32 v21, 0x3020100, v21
	v_lshrrev_b32_e32 v25, 1, v7
	v_perm_b32 v20, v19, v20, v21
	v_perm_b32 v19, s10, v64, v18
	v_perm_b32 v18, s11, v65, v18
	v_and_b32_e32 v22, 0x7070707, v7
	v_and_b32_e32 v25, 0x4040404, v25
	v_perm_b32 v18, v19, v18, v21
	v_perm_b32 v23, s8, v62, v22
	v_perm_b32 v24, s9, v63, v22
	v_or_b32_e32 v25, 0x3020100, v25
	v_perm_b32 v19, v20, v18, s12
	v_perm_b32 v18, v20, v18, s13
	v_perm_b32 v24, v23, v24, v25
	v_perm_b32 v23, s10, v64, v22
	v_perm_b32 v22, s11, v65, v22
	v_perm_b32 v22, v23, v22, v25
	v_perm_b32 v23, v24, v22, s12
	v_perm_b32 v22, v24, v22, s13
	v_mfma_f32_4x4x4bf16_1k v[18:21], v[18:19], v[26:27], 0
	v_lshrrev_b32_e32 v25, 1, v8
	v_mfma_f32_4x4x4bf16_1k v[18:21], v[22:23], v[28:29], v[18:21]
	v_and_b32_e32 v22, 0x7070707, v8
	v_and_b32_e32 v25, 0x4040404, v25
	v_perm_b32 v23, s8, v62, v22
	v_perm_b32 v24, s9, v63, v22
	v_or_b32_e32 v25, 0x3020100, v25
	v_perm_b32 v24, v23, v24, v25
	v_perm_b32 v23, s10, v64, v22
	v_perm_b32 v22, s11, v65, v22
	v_perm_b32 v22, v23, v22, v25
	v_perm_b32 v23, v24, v22, s12
	v_perm_b32 v22, v24, v22, s13
	v_cmp_eq_u32_e32 vcc, 1, v79
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[18:21], v[22:23], v[14:15], v[18:21]
	v_lshrrev_b32_e32 v23, 1, v9
	v_and_b32_e32 v14, 0x7070707, v9
	v_and_b32_e32 v23, 0x4040404, v23
	v_perm_b32 v15, s8, v62, v14
	v_perm_b32 v22, s9, v63, v14
	v_or_b32_e32 v23, 0x3020100, v23
	v_perm_b32 v22, v15, v22, v23
	v_perm_b32 v15, s10, v64, v14
	v_perm_b32 v14, s11, v65, v14
	v_perm_b32 v14, v15, v14, v23
	v_perm_b32 v15, v22, v14, s12
	v_perm_b32 v14, v22, v14, s13
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[14:17], v[14:15], v[16:17], v[18:21]
	s_nop 0
	v_lshrrev_b32_e32 v18, 4, v6
	v_lshrrev_b32_e32 v6, 5, v6
	v_and_b32_e32 v18, 0x7070707, v18
	v_and_b32_e32 v6, 0x4040404, v6
	v_perm_b32 v19, s8, v62, v18
	v_perm_b32 v20, s9, v63, v18
	v_or_b32_e32 v6, 0x3020100, v6
	v_perm_b32 v20, v19, v20, v6
	v_perm_b32 v19, s10, v64, v18
	v_perm_b32 v18, s11, v65, v18
	v_perm_b32 v6, v19, v18, v6
	v_perm_b32 v19, v20, v6, s12
	v_perm_b32 v18, v20, v6, s13
	v_lshrrev_b32_e32 v6, 4, v7
	v_lshrrev_b32_e32 v7, 5, v7
	v_and_b32_e32 v6, 0x7070707, v6
	v_and_b32_e32 v7, 0x4040404, v7
	v_mfma_f32_4x4x4bf16_1k v[14:17], v[18:19], v[10:11], v[14:17]
	v_perm_b32 v10, s8, v62, v6
	v_perm_b32 v11, s9, v63, v6
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v10, v10, v11, v7
	v_perm_b32 v11, s10, v64, v6
	v_perm_b32 v6, s11, v65, v6
	v_perm_b32 v6, v11, v6, v7
	v_perm_b32 v7, v10, v6, s12
	v_perm_b32 v6, v10, v6, s13
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[10:13], v[6:7], v[12:13], v[14:17]
	v_lshrrev_b32_e32 v6, 4, v8
	v_lshrrev_b32_e32 v8, 5, v8
	v_and_b32_e32 v6, 0x7070707, v6
	v_and_b32_e32 v8, 0x4040404, v8
	v_perm_b32 v7, s8, v62, v6
	v_perm_b32 v14, s9, v63, v6
	v_or_b32_e32 v8, 0x3020100, v8
	v_perm_b32 v14, v7, v14, v8
	v_perm_b32 v7, s10, v64, v6
	v_perm_b32 v6, s11, v65, v6
	v_perm_b32 v6, v7, v6, v8
	v_perm_b32 v7, v14, v6, s12
	v_perm_b32 v6, v14, v6, s13
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[10:13], v[6:7], v[2:3], v[10:13]
	v_lshrrev_b32_e32 v2, 4, v9
	v_lshrrev_b32_e32 v7, 5, v9
	v_and_b32_e32 v2, 0x7070707, v2
	v_and_b32_e32 v7, 0x4040404, v7
	v_perm_b32 v3, s8, v62, v2
	v_perm_b32 v6, s9, v63, v2
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v6, v3, v6, v7
	v_perm_b32 v3, s10, v64, v2
	v_perm_b32 v2, s11, v65, v2
	v_perm_b32 v2, v3, v2, v7
	v_perm_b32 v3, v6, v2, s12
	v_perm_b32 v2, v6, v2, s13
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[2:5], v[2:3], v[4:5], v[10:13]
	s_nop 4
	v_cndmask_b32_e32 v2, v2, v3, vcc
	v_cmp_eq_u32_e32 vcc, 2, v79
	v_cndmask_b32_e32 v2, v2, v4, vcc
	v_cmp_eq_u32_e32 vcc, 3, v79
	v_cndmask_b32_e32 v2, v2, v5, vcc
	v_mul_f32_e32 v2, v98, v2
	v_add_f32_e32 v90, v90, v2
.LBB0_33:
	s_or_b64 exec, exec, s[2:3]
.LBB0_34:
	s_waitcnt vmcnt(3)
	v_xor_b32_e32 v2, 32, v1
	ds_bpermute_b32 v2, v2, v90
	v_xor_b32_e32 v3, 64, v1
	v_xor_b32_e32 v1, 0x80, v1
	v_cmp_gt_u32_e32 vcc, 8, v0
	s_waitcnt lgkmcnt(0)
	v_add_f32_e32 v2, v90, v2
	ds_bpermute_b32 v3, v3, v2
	s_waitcnt lgkmcnt(0)
	v_add_f32_e32 v2, v2, v3
	ds_bpermute_b32 v1, v1, v2
	s_and_saveexec_b64 s[0:1], vcc
	s_cbranch_execz .LBB0_40
; %bb.35:
	s_load_dwordx2 s[0:1], s[4:5], 0x10
	s_waitcnt lgkmcnt(0)
	v_add_f32_e32 v1, v2, v1
	s_mov_b32 s2, 0x7f800000
	v_and_b32_e32 v0, 0x7f800000, v1
	v_ashrrev_i32_e32 v79, 31, v78
	v_cmp_ne_u32_e32 vcc, s2, v0
                                        ; implicit-def: $vgpr0
	s_and_saveexec_b64 s[2:3], vcc
	s_xor_b64 s[2:3], exec, s[2:3]
; %bb.36:
	v_bfe_u32 v0, v1, 16, 1
	s_movk_i32 s4, 0x7fff
	v_add3_u32 v0, v1, v0, s4
                                        ; implicit-def: $vgpr1
; %bb.37:
	s_andn2_saveexec_b64 s[2:3], s[2:3]
; %bb.38:
	v_mov_b32_e32 v0, 0
	v_or_b32_e32 v2, 0x10000, v1
	v_cmp_eq_u32_sdwa vcc, v1, v0 src0_sel:WORD_0 src1_sel:DWORD
	v_cndmask_b32_e32 v0, v2, v1, vcc
; %bb.39:
	s_or_b64 exec, exec, s[2:3]
	v_lshlrev_b64 v[2:3], 1, v[78:79]
	v_mov_b32_e32 v1, s1
	v_add_co_u32_e32 v2, vcc, s0, v2
	v_addc_co_u32_e32 v3, vcc, v1, v3, vcc
	global_store_short_d16_hi v[2:3], v0, off
.LBB0_40:
	s_endpgm
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel c252_iq4nl_dense_p011
		.amdhsa_group_segment_fixed_size 0
		.amdhsa_private_segment_fixed_size 0
		.amdhsa_kernarg_size 24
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
		.amdhsa_next_free_vgpr 111
		.amdhsa_next_free_sgpr 56
		.amdhsa_accum_offset 112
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
	.size	c252_iq4nl_dense_p011, .Lfunc_end0-c252_iq4nl_dense_p011
                                        ; -- End function
	.set c252_iq4nl_dense_p011.num_vgpr, 111
	.set c252_iq4nl_dense_p011.num_agpr, 0
	.set c252_iq4nl_dense_p011.numbered_sgpr, 56
	.set c252_iq4nl_dense_p011.num_named_barrier, 0
	.set c252_iq4nl_dense_p011.private_seg_size, 0
	.set c252_iq4nl_dense_p011.uses_vcc, 1
	.set c252_iq4nl_dense_p011.uses_flat_scratch, 0
	.set c252_iq4nl_dense_p011.has_dyn_sized_stack, 0
	.set c252_iq4nl_dense_p011.has_recursion, 0
	.set c252_iq4nl_dense_p011.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 23020
; TotalNumSgprs: 60
; NumVgprs: 111
; NumAgprs: 0
; TotalNumVgprs: 111
; ScratchSize: 0
; MemoryBound: 1
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 0 bytes/workgroup (compile time only)
; SGPRBlocks: 7
; VGPRBlocks: 13
; NumSGPRsForWavesPerEU: 60
; NumVGPRsForWavesPerEU: 111
; AccumOffset: 112
; Occupancy: 4
; WaveLimiterHint : 1
; COMPUTE_PGM_RSRC2:SCRATCH_EN: 0
; COMPUTE_PGM_RSRC2:USER_SGPR: 6
; COMPUTE_PGM_RSRC2:TRAP_HANDLER: 0
; COMPUTE_PGM_RSRC2:TGID_X_EN: 1
; COMPUTE_PGM_RSRC2:TGID_Y_EN: 0
; COMPUTE_PGM_RSRC2:TGID_Z_EN: 0
; COMPUTE_PGM_RSRC2:TIDIG_COMP_CNT: 0
; COMPUTE_PGM_RSRC3_GFX90A:ACCUM_OFFSET: 27
; COMPUTE_PGM_RSRC3_GFX90A:TG_SPLIT: 0
	.text
	.protected	c252_iq4nl_dense_p027   ; -- Begin function c252_iq4nl_dense_p027
	.globl	c252_iq4nl_dense_p027
	.p2align	8
	.type	c252_iq4nl_dense_p027,@function
c252_iq4nl_dense_p027:                  ; @c252_iq4nl_dense_p027
; %bb.0:
	s_load_dwordx4 s[20:23], s[4:5], 0x0
	v_lshlrev_b32_e32 v1, 2, v0
	v_and_b32_e32 v51, 3, v0
	v_lshrrev_b32_e32 v5, 2, v0
	s_movk_i32 s0, 0x168
	s_waitcnt lgkmcnt(0)
	global_load_dword v4, v1, s[22:23]
	global_load_dword v8, v1, s[22:23] offset:256
	global_load_dword v9, v1, s[22:23] offset:512
	global_load_dword v10, v1, s[22:23] offset:768
	global_load_dword v11, v1, s[22:23] offset:1024
	v_lshl_or_b32 v50, s6, 2, v51
	v_lshlrev_b32_e32 v6, 6, v5
	v_pk_mov_b32 v[2:3], s[20:21], s[20:21] op_sel:[0,1]
	global_load_dwordx4 v[18:21], v6, s[22:23] offset:48
	global_load_dwordx4 v[26:29], v6, s[22:23] offset:32
	global_load_dwordx4 v[34:37], v6, s[22:23] offset:16
	global_load_dwordx4 v[38:41], v6, s[22:23]
	v_mad_i64_i32 v[2:3], s[0:1], v50, s0, v[2:3]
	v_mad_u64_u32 v[6:7], s[0:1], v5, 18, v[2:3]
	global_load_ushort v71, v[6:7], off
	global_load_dwordx4 v[22:25], v[6:7], off offset:2
	v_cmp_gt_u32_e64 s[0:1], 16, v0
                                        ; implicit-def: $vgpr70
                                        ; implicit-def: $vgpr32
	s_mov_b32 s20, 0x04000400
	s_waitcnt vmcnt(10)
	v_and_b32_e32 v4, 0x7c007c00, v4
	s_waitcnt vmcnt(9)
	v_and_b32_e32 v8, 0x7c007c00, v8
	v_pk_min_u16 v4, v4, v8
	s_waitcnt vmcnt(8)
	v_and_b32_e32 v9, 0x7c007c00, v9
	v_pk_min_u16 v4, v4, v9
	s_waitcnt vmcnt(7)
	v_and_b32_e32 v10, 0x7c007c00, v10
	v_pk_min_u16 v4, v4, v10
	s_waitcnt vmcnt(6)
	v_and_b32_e32 v11, 0x7c007c00, v11
	v_pk_min_u16 v4, v4, v11
	v_pk_min_u16 v4, v4, s20
	v_cmp_eq_u32_e64 s[2:3], s20, v4
	v_cndmask_b32_e64 v4, 0, 1, s[2:3]
	v_cmp_ne_u32_e32 vcc, 0, v4
                                        ; implicit-def: $vgpr6
                                        ; implicit-def: $vgpr4
                                        ; implicit-def: $vgpr12
                                        ; implicit-def: $vgpr16
	s_and_saveexec_b64 s[2:3], s[0:1]
	s_cbranch_execz .LBB1_2
; %bb.1:
	v_or_b32_e32 v4, 16, v5
	v_mad_u64_u32 v[42:43], s[6:7], v4, 18, v[2:3]
	v_lshlrev_b32_e32 v44, 6, v4
	global_load_ushort v45, v[42:43], off
	global_load_dwordx4 v[6:9], v[42:43], off offset:2
	global_load_dwordx4 v[2:5], v44, s[22:23] offset:48
	global_load_dwordx4 v[10:13], v44, s[22:23] offset:32
	global_load_dwordx4 v[14:17], v44, s[22:23] offset:16
	global_load_dwordx4 v[30:33], v44, s[22:23]
	s_waitcnt vmcnt(5)
	v_cvt_f32_f16_e32 v70, v45
.LBB1_2:
	s_or_b64 exec, exec, s[2:3]
	s_cmp_lg_u64 vcc, -1
	s_mov_b64 s[2:3], -1
	s_cbranch_scc0 .LBB1_22
; %bb.3:
	s_waitcnt vmcnt(2)
	v_pk_mov_b32 v[42:43], v[38:39], v[38:39] op_sel:[1,0]
	v_and_b32_e32 v42, 0x7c00, v42
	v_cmp_ne_u16_e64 s[2:3], 0, v42
	v_and_b32_e32 v42, 0x7c00, v40
	v_cmp_ne_u16_e64 s[6:7], 0, v42
	v_and_b32_e32 v42, 0x7c00, v41
	v_cmp_ne_u16_e64 s[8:9], 0, v42
	v_and_b32_e32 v42, 0x7c00, v34
	v_cmp_ne_u16_e64 s[10:11], 0, v42
	v_and_b32_e32 v42, 0x7c00, v35
	v_cmp_ne_u16_e64 s[12:13], 0, v42
	v_and_b32_e32 v42, 0x7c00, v36
	v_lshrrev_b32_e32 v59, 16, v38
	v_cmp_ne_u16_e64 s[14:15], 0, v42
	v_and_b32_e32 v42, 0x7c00, v37
	v_and_b32_e32 v43, 0x7c00, v38
	v_cmp_ne_u16_e64 s[16:17], 0, v42
	v_and_b32_e32 v42, 0x7c00, v59
	v_cmp_ne_u16_e32 vcc, 0, v43
	v_lshrrev_b32_e32 v58, 16, v39
	v_cmp_ne_u16_e64 s[18:19], 0, v42
	s_and_b64 s[18:19], vcc, s[18:19]
	v_and_b32_e32 v42, 0x7c00, v58
	v_lshrrev_b32_e32 v57, 16, v40
	s_and_b64 s[2:3], s[2:3], s[18:19]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v42, 0x7c00, v57
	v_lshrrev_b32_e32 v52, 16, v41
	s_and_b64 s[2:3], s[6:7], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v42, 0x7c00, v52
	v_lshrrev_b32_e32 v54, 16, v34
	s_and_b64 s[2:3], s[8:9], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v42, 0x7c00, v54
	v_lshrrev_b32_e32 v56, 16, v35
	s_and_b64 s[2:3], s[10:11], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v42, 0x7c00, v56
	v_lshrrev_b32_e32 v53, 16, v36
	s_and_b64 s[2:3], s[12:13], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v42, 0x7c00, v53
	v_lshrrev_b32_e32 v55, 16, v37
	s_and_b64 s[2:3], s[14:15], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v42, 0x7c00, v55
	s_and_b64 s[2:3], s[16:17], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	v_and_b32_e32 v42, 0x7c00, v26
	s_and_b64 s[2:3], vcc, s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	v_and_b32_e32 v42, 0x7c00, v27
	s_and_b64 s[18:19], vcc, s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	v_and_b32_e32 v42, 0x7c00, v28
	v_cmp_ne_u16_e64 s[2:3], 0, v42
	v_and_b32_e32 v42, 0x7c00, v29
	v_cmp_ne_u16_e64 s[6:7], 0, v42
	v_and_b32_e32 v42, 0x7c00, v18
	v_cmp_ne_u16_e64 s[8:9], 0, v42
	v_and_b32_e32 v42, 0x7c00, v19
	v_cmp_ne_u16_e64 s[10:11], 0, v42
	v_and_b32_e32 v42, 0x7c00, v20
	v_lshrrev_b32_e32 v64, 16, v26
	v_cmp_ne_u16_e64 s[12:13], 0, v42
	v_and_b32_e32 v42, 0x7c00, v21
	v_cmp_ne_u16_e64 s[14:15], 0, v42
	v_and_b32_e32 v42, 0x7c00, v64
	v_lshrrev_b32_e32 v63, 16, v27
	v_cmp_ne_u16_e64 s[16:17], 0, v42
	s_and_b64 s[16:17], s[16:17], s[18:19]
	v_and_b32_e32 v42, 0x7c00, v63
	v_lshrrev_b32_e32 v62, 16, v28
	s_and_b64 s[16:17], vcc, s[16:17]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[16:17], vcc, s[16:17]
	v_and_b32_e32 v42, 0x7c00, v62
	s_movk_i32 s20, 0x7c00
	s_and_b64 s[2:3], s[2:3], s[16:17]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_sdwa v42, v29, s20 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	s_and_b64 s[2:3], s[6:7], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_sdwa v42, v18, s20 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshrrev_b32_e32 v60, 16, v19
	s_and_b64 s[2:3], s[8:9], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v42, 0x7c00, v60
	s_and_b64 s[2:3], s[10:11], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_sdwa v42, v20, s20 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshrrev_b32_e32 v61, 16, v21
	s_and_b64 s[2:3], s[12:13], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v42, 0x7c00, v61
	s_and_b64 s[2:3], s[14:15], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[2:3], vcc, s[2:3]
                                        ; implicit-def: $vgpr45
	s_and_saveexec_b64 s[6:7], s[2:3]
	s_xor_b64 s[2:3], exec, s[6:7]
	s_cbranch_execz .LBB1_5
; %bb.4:
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v45, 1, v22
	v_and_b32_e32 v42, 0x7070707, v22
	s_mov_b32 s6, 0x42424242
	v_mov_b32_e32 v48, 0x4241413f
	s_mov_b32 s7, 0xc1c1c2c2
	v_mov_b32_e32 v49, 0xc2c2c2c2
	v_and_b32_e32 v45, 0x4040404, v45
	v_perm_b32 v43, s6, v48, v42
	v_perm_b32 v44, s7, v49, v42
	v_or_b32_e32 v45, 0x3020100, v45
	s_mov_b32 s8, 0xe2b28a54
	v_mov_b32_e32 v52, 0x18c85080
	s_mov_b32 s9, 0x20b00c44
	v_mov_b32_e32 v53, 0x82a6d0fe
	v_lshrrev_b32_e32 v55, 1, v23
	v_perm_b32 v44, v43, v44, v45
	v_perm_b32 v43, s8, v52, v42
	v_perm_b32 v42, s9, v53, v42
	v_and_b32_e32 v46, 0x7070707, v23
	v_and_b32_e32 v55, 0x4040404, v55
	v_perm_b32 v42, v43, v42, v45
	s_mov_b32 s10, 0x7030602
	s_mov_b32 s11, 0x5010400
	v_perm_b32 v47, s6, v48, v46
	v_perm_b32 v54, s7, v49, v46
	v_or_b32_e32 v55, 0x3020100, v55
	v_perm_b32 v43, v44, v42, s10
	v_perm_b32 v42, v44, v42, s11
	v_perm_b32 v54, v47, v54, v55
	v_perm_b32 v47, s8, v52, v46
	v_perm_b32 v46, s9, v53, v46
	v_perm_b32 v46, v47, v46, v55
	v_perm_b32 v47, v54, v46, s10
	v_perm_b32 v46, v54, v46, s11
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[42:43], v[38:39], 0
	v_lshrrev_b32_e32 v55, 1, v24
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[40:41], v[42:45]
	v_and_b32_e32 v46, 0x7070707, v24
	v_and_b32_e32 v55, 0x4040404, v55
	v_perm_b32 v47, s6, v48, v46
	v_perm_b32 v54, s7, v49, v46
	v_or_b32_e32 v55, 0x3020100, v55
	v_perm_b32 v54, v47, v54, v55
	v_perm_b32 v47, s8, v52, v46
	v_perm_b32 v46, s9, v53, v46
	v_perm_b32 v46, v47, v46, v55
	v_perm_b32 v47, v54, v46, s10
	v_perm_b32 v46, v54, v46, s11
	v_lshrrev_b32_e32 v55, 1, v25
	v_and_b32_e32 v55, 0x4040404, v55
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[34:35], v[42:45]
	v_and_b32_e32 v46, 0x7070707, v25
	v_perm_b32 v47, s6, v48, v46
	v_perm_b32 v54, s7, v49, v46
	v_or_b32_e32 v55, 0x3020100, v55
	v_perm_b32 v54, v47, v54, v55
	v_perm_b32 v47, s8, v52, v46
	v_perm_b32 v46, s9, v53, v46
	v_perm_b32 v46, v47, v46, v55
	v_perm_b32 v47, v54, v46, s10
	v_perm_b32 v46, v54, v46, s11
	v_lshrrev_b32_e32 v55, 5, v22
	v_and_b32_e32 v55, 0x4040404, v55
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[36:37], v[42:45]
	v_lshrrev_b32_e32 v46, 4, v22
	v_and_b32_e32 v46, 0x7070707, v46
	v_perm_b32 v47, s6, v48, v46
	v_perm_b32 v54, s7, v49, v46
	v_or_b32_e32 v55, 0x3020100, v55
	v_perm_b32 v54, v47, v54, v55
	v_perm_b32 v47, s8, v52, v46
	v_perm_b32 v46, s9, v53, v46
	v_perm_b32 v46, v47, v46, v55
	v_perm_b32 v47, v54, v46, s10
	v_perm_b32 v46, v54, v46, s11
	v_lshrrev_b32_e32 v55, 5, v23
	v_and_b32_e32 v55, 0x4040404, v55
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[26:27], v[42:45]
	v_lshrrev_b32_e32 v46, 4, v23
	v_and_b32_e32 v46, 0x7070707, v46
	v_perm_b32 v47, s6, v48, v46
	v_perm_b32 v54, s7, v49, v46
	v_or_b32_e32 v55, 0x3020100, v55
	v_perm_b32 v54, v47, v54, v55
	v_perm_b32 v47, s8, v52, v46
	v_perm_b32 v46, s9, v53, v46
	v_perm_b32 v46, v47, v46, v55
	v_perm_b32 v47, v54, v46, s10
	v_perm_b32 v46, v54, v46, s11
	v_lshrrev_b32_e32 v55, 5, v24
	v_and_b32_e32 v55, 0x4040404, v55
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[28:29], v[42:45]
	v_lshrrev_b32_e32 v46, 4, v24
	v_and_b32_e32 v46, 0x7070707, v46
	v_perm_b32 v47, s6, v48, v46
	v_perm_b32 v54, s7, v49, v46
	v_or_b32_e32 v55, 0x3020100, v55
	v_perm_b32 v54, v47, v54, v55
	v_perm_b32 v47, s8, v52, v46
	v_perm_b32 v46, s9, v53, v46
	v_perm_b32 v46, v47, v46, v55
	v_perm_b32 v47, v54, v46, s10
	v_perm_b32 v46, v54, v46, s11
                                        ; implicit-def: $vgpr55
                                        ; implicit-def: $vgpr56
                                        ; implicit-def: $vgpr54
                                        ; implicit-def: $vgpr57
                                        ; implicit-def: $vgpr58
                                        ; implicit-def: $vgpr59
                                        ; implicit-def: $vgpr61
                                        ; implicit-def: $vgpr60
                                        ; implicit-def: $vgpr62
                                        ; implicit-def: $vgpr63
                                        ; implicit-def: $vgpr64
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[18:19], v[42:45]
	v_lshrrev_b32_e32 v46, 4, v25
	v_and_b32_e32 v46, 0x7070707, v46
	v_perm_b32 v47, s6, v48, v46
	v_perm_b32 v48, s7, v49, v46
	v_lshrrev_b32_e32 v49, 5, v25
	v_and_b32_e32 v49, 0x4040404, v49
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v48, v47, v48, v49
	v_perm_b32 v47, s8, v52, v46
	v_perm_b32 v46, s9, v53, v46
	v_perm_b32 v46, v47, v46, v49
	v_perm_b32 v47, v48, v46, s10
	v_perm_b32 v46, v48, v46, s11
                                        ; implicit-def: $vgpr53
                                        ; implicit-def: $vgpr52
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[20:21], v[42:45]
.LBB1_5:
	s_or_saveexec_b64 s[12:13], s[2:3]
	v_mov_b32_e32 v46, 0
	v_mov_b32_e32 v47, 0
	v_mov_b32_e32 v48, 0
	v_mov_b32_e32 v49, 0
	s_xor_b64 exec, exec, s[12:13]
	s_cbranch_execz .LBB1_11
; %bb.6:
	s_mov_b32 s2, 0x5040100
	v_or3_b32 v56, v60, v35, v56
	v_perm_b32 v42, v21, v20, s2
	v_perm_b32 v43, v19, v18, s2
	v_perm_b32 v44, v29, v28, s2
	v_or_b32_sdwa v47, v20, v36 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or3_b32 v58, v63, v38, v58
	v_lshlrev_b32_e32 v56, 16, v56
	v_perm_b32 v45, v27, v26, s2
	v_or_b32_sdwa v48, v18, v34 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshlrev_b32_e32 v58, 16, v58
	v_or_b32_e32 v56, v56, v43
	v_or3_b32 v47, v47, v53, v42
	v_or_b32_e32 v42, v44, v42
	v_or_b32_sdwa v46, v29, v41 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or3_b32 v43, v48, v54, v43
	v_or3_b32 v48, v58, v45, v56
	v_lshrrev_b32_e32 v42, 16, v42
	v_or3_b32 v49, v61, v37, v55
	v_or3_b32 v55, v64, v39, v59
	v_or3_b32 v57, v62, v40, v57
	v_lshrrev_b32_e32 v48, 16, v48
	v_or3_b32 v42, v46, v52, v42
	v_or3_b32 v47, v57, v44, v47
	v_or3_b32 v43, v55, v45, v43
	v_or3_b32 v42, v42, v49, v48
	v_or3_b32 v42, v43, v47, v42
	v_and_b32_e32 v42, 0x7c00, v42
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v47, 1, v22
	v_cmp_ne_u16_e64 s[2:3], 0, v42
	v_and_b32_e32 v45, 0x7070707, v22
	s_mov_b32 s17, 0x42424242
	v_mov_b32_e32 v42, 0x4241413f
	s_mov_b32 s18, 0xc1c1c2c2
	v_mov_b32_e32 v43, 0xc2c2c2c2
	v_and_b32_e32 v47, 0x4040404, v47
	v_perm_b32 v44, s17, v42, v45
	v_perm_b32 v46, s18, v43, v45
	v_or_b32_e32 v47, 0x3020100, v47
	v_perm_b32 v48, v44, v46, v47
	s_mov_b32 s19, 0xe2b28a54
	v_mov_b32_e32 v44, 0x18c85080
	s_mov_b32 s20, 0x20b00c44
	v_mov_b32_e32 v46, 0x82a6d0fe
	v_perm_b32 v49, s19, v44, v45
	v_perm_b32 v45, s20, v46, v45
	v_perm_b32 v45, v49, v45, v47
	s_mov_b32 s21, 0x7030602
	s_mov_b32 s22, 0x5010400
	v_perm_b32 v67, v48, v45, s21
	v_perm_b32 v66, v48, v45, s22
	v_and_b32_e32 v45, 0x7c00, v38
	v_cmp_eq_u32_e32 vcc, 0, v45
	v_lshlrev_b32_e32 v69, 16, v39
	v_lshlrev_b32_e32 v68, 16, v38
	v_lshlrev_b32_e32 v65, 16, v41
	v_lshlrev_b32_e32 v64, 16, v40
	v_lshlrev_b32_e32 v63, 16, v35
	v_lshlrev_b32_e32 v62, 16, v34
	v_lshlrev_b32_e32 v61, 16, v37
	v_lshlrev_b32_e32 v60, 16, v36
	v_lshlrev_b32_e32 v59, 16, v27
	v_lshlrev_b32_e32 v58, 16, v26
	v_lshlrev_b32_e32 v57, 16, v29
	v_lshlrev_b32_e32 v56, 16, v28
	v_lshlrev_b32_e32 v55, 16, v19
	v_lshlrev_b32_e32 v54, 16, v18
	v_lshlrev_b32_e32 v53, 16, v21
	v_lshlrev_b32_e32 v52, 16, v20
                                        ; implicit-def: $vgpr45
                                        ; implicit-def: $vgpr49
	s_and_saveexec_b64 s[6:7], s[2:3]
	s_xor_b64 s[14:15], exec, s[6:7]
	s_cbranch_execz .LBB1_8
; %bb.7:
	v_and_b32_e32 v45, 0x7c000000, v39
	v_and_b32_e32 v47, 0x7c000000, v38
	v_and_b32_e32 v72, 0x7c00, v39
	v_and_b32_e32 v48, 0xffff, v38
	v_cndmask_b32_e64 v73, v48, 0, vcc
	v_and_b32_e32 v49, 0xffff0000, v39
	v_and_b32_e32 v48, 0xffff0000, v38
	v_and_b32_e32 v74, 0xffff, v39
	v_cmp_eq_u32_e64 s[2:3], 0, v72
	v_cmp_eq_u32_e64 s[6:7], 0, v47
	v_cmp_eq_u32_e64 s[8:9], 0, v45
	s_mov_b32 s16, 0x47800000
	v_cndmask_b32_e64 v74, v74, 0, s[2:3]
	v_cndmask_b32_e64 v47, v48, 0, s[6:7]
	v_cndmask_b32_e64 v45, v49, 0, s[8:9]
	v_pk_mul_f32 v[68:69], v[68:69], s[16:17] op_sel_hi:[1,0]
	v_pk_mul_f32 v[48:49], v[48:49], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v72, v47, v73
	v_or_b32_e32 v73, v45, v74
	v_lshrrev_b32_e32 v45, 16, v68
	v_lshrrev_b32_e32 v47, 16, v69
	v_and_b32_e32 v49, 0xffff0000, v49
	v_and_b32_e32 v48, 0xffff0000, v48
	v_cndmask_b32_e64 v47, 0, v47, s[2:3]
	v_cndmask_b32_e32 v45, 0, v45, vcc
	v_cndmask_b32_e64 v49, 0, v49, s[8:9]
	v_cndmask_b32_e64 v48, 0, v48, s[6:7]
	v_or_b32_e32 v49, v49, v47
	v_or_b32_e32 v48, v48, v45
	v_mfma_f32_4x4x4bf16_1k v[72:75], v[66:67], v[72:73], 0
	v_and_b32_e32 v45, 0x7070707, v23
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[66:67], v[48:49], 0
	v_lshrrev_b32_e32 v49, 1, v23
	v_and_b32_e32 v49, 0x4040404, v49
	v_perm_b32 v47, s17, v42, v45
	v_perm_b32 v48, s18, v43, v45
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v47, v47, v48, v49
	v_perm_b32 v48, s19, v44, v45
	v_perm_b32 v45, s20, v46, v45
	v_perm_b32 v45, v48, v45, v49
	v_perm_b32 v49, v47, v45, s21
	v_perm_b32 v48, v47, v45, s22
	v_and_b32_e32 v45, 0x7c00, v41
	v_and_b32_e32 v47, 0x7c00, v40
	v_and_b32_e32 v78, 0x7c000000, v41
	v_and_b32_e32 v79, 0x7c000000, v40
	v_and_b32_e32 v80, 0xffff, v41
	v_and_b32_e32 v81, 0xffff, v40
	v_and_b32_e32 v77, 0xffff0000, v41
	v_and_b32_e32 v76, 0xffff0000, v40
	v_cmp_eq_u32_e64 s[2:3], 0, v45
	v_cmp_eq_u32_e64 s[6:7], 0, v47
	v_cmp_eq_u32_e64 s[8:9], 0, v78
	v_cmp_eq_u32_e64 s[10:11], 0, v79
	v_cndmask_b32_e64 v45, v80, 0, s[2:3]
	v_cndmask_b32_e64 v47, v81, 0, s[6:7]
	v_cndmask_b32_e64 v78, v77, 0, s[8:9]
	v_cndmask_b32_e64 v80, v76, 0, s[10:11]
	v_pk_mul_f32 v[64:65], v[64:65], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v79, v78, v45
	v_or_b32_e32 v78, v80, v47
	v_lshrrev_b32_e32 v45, 16, v64
	v_lshrrev_b32_e32 v47, 16, v65
	v_pk_mul_f32 v[64:65], v[76:77], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v65, 0xffff0000, v65
	v_and_b32_e32 v64, 0xffff0000, v64
	v_cndmask_b32_e64 v47, 0, v47, s[2:3]
	v_cndmask_b32_e64 v45, 0, v45, s[6:7]
	v_cndmask_b32_e64 v65, 0, v65, s[8:9]
	v_cndmask_b32_e64 v64, 0, v64, s[10:11]
	v_or_b32_e32 v65, v65, v47
	v_or_b32_e32 v64, v64, v45
	v_mfma_f32_4x4x4bf16_1k v[72:75], v[48:49], v[78:79], v[72:75]
	v_and_b32_e32 v45, 0x7070707, v24
	v_mfma_f32_4x4x4bf16_1k v[64:67], v[48:49], v[64:65], v[66:69]
	v_lshrrev_b32_e32 v49, 1, v24
	v_and_b32_e32 v49, 0x4040404, v49
	v_perm_b32 v47, s17, v42, v45
	v_perm_b32 v48, s18, v43, v45
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v47, v47, v48, v49
	v_perm_b32 v48, s19, v44, v45
	v_perm_b32 v45, s20, v46, v45
	v_perm_b32 v45, v48, v45, v49
	v_perm_b32 v49, v47, v45, s21
	v_perm_b32 v48, v47, v45, s22
	v_and_b32_e32 v45, 0x7c00, v35
	v_and_b32_e32 v47, 0x7c00, v34
	v_and_b32_e32 v76, 0x7c000000, v35
	v_and_b32_e32 v77, 0x7c000000, v34
	v_and_b32_e32 v78, 0xffff, v35
	v_and_b32_e32 v79, 0xffff, v34
	v_and_b32_e32 v69, 0xffff0000, v35
	v_and_b32_e32 v68, 0xffff0000, v34
	v_cmp_eq_u32_e64 s[2:3], 0, v45
	v_cmp_eq_u32_e64 s[6:7], 0, v47
	v_cmp_eq_u32_e64 s[8:9], 0, v76
	v_cmp_eq_u32_e64 s[10:11], 0, v77
	v_cndmask_b32_e64 v45, v78, 0, s[2:3]
	v_cndmask_b32_e64 v47, v79, 0, s[6:7]
	v_cndmask_b32_e64 v76, v69, 0, s[8:9]
	v_cndmask_b32_e64 v78, v68, 0, s[10:11]
	v_pk_mul_f32 v[62:63], v[62:63], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v77, v76, v45
	v_or_b32_e32 v76, v78, v47
	v_lshrrev_b32_e32 v45, 16, v62
	v_lshrrev_b32_e32 v47, 16, v63
	v_pk_mul_f32 v[62:63], v[68:69], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v63, 0xffff0000, v63
	v_and_b32_e32 v62, 0xffff0000, v62
	v_cndmask_b32_e64 v47, 0, v47, s[2:3]
	v_cndmask_b32_e64 v45, 0, v45, s[6:7]
	v_cndmask_b32_e64 v63, 0, v63, s[8:9]
	v_cndmask_b32_e64 v62, 0, v62, s[10:11]
	v_or_b32_e32 v63, v63, v47
	v_or_b32_e32 v62, v62, v45
	v_mfma_f32_4x4x4bf16_1k v[72:75], v[48:49], v[76:77], v[72:75]
	v_and_b32_e32 v45, 0x7070707, v25
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[48:49], v[62:63], v[64:67]
	v_lshrrev_b32_e32 v49, 1, v25
	v_and_b32_e32 v49, 0x4040404, v49
	v_perm_b32 v47, s17, v42, v45
	v_perm_b32 v48, s18, v43, v45
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v47, v47, v48, v49
	v_perm_b32 v48, s19, v44, v45
	v_perm_b32 v45, s20, v46, v45
	v_perm_b32 v45, v48, v45, v49
	v_perm_b32 v49, v47, v45, s21
	v_perm_b32 v48, v47, v45, s22
	v_and_b32_e32 v45, 0x7c00, v37
	v_and_b32_e32 v47, 0x7c00, v36
	v_and_b32_e32 v66, 0x7c000000, v37
	v_and_b32_e32 v67, 0x7c000000, v36
	v_and_b32_e32 v68, 0xffff, v37
	v_and_b32_e32 v69, 0xffff, v36
	v_and_b32_e32 v77, 0xffff0000, v37
	v_and_b32_e32 v76, 0xffff0000, v36
	v_cmp_eq_u32_e64 s[2:3], 0, v45
	v_cmp_eq_u32_e64 s[6:7], 0, v47
	v_cmp_eq_u32_e64 s[8:9], 0, v66
	v_cmp_eq_u32_e64 s[10:11], 0, v67
	v_cndmask_b32_e64 v45, v68, 0, s[2:3]
	v_cndmask_b32_e64 v47, v69, 0, s[6:7]
	v_cndmask_b32_e64 v66, v77, 0, s[8:9]
	v_cndmask_b32_e64 v68, v76, 0, s[10:11]
	v_pk_mul_f32 v[60:61], v[60:61], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v67, v66, v45
	v_or_b32_e32 v66, v68, v47
	v_lshrrev_b32_e32 v45, 16, v60
	v_lshrrev_b32_e32 v47, 16, v61
	v_pk_mul_f32 v[60:61], v[76:77], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v61, 0xffff0000, v61
	v_and_b32_e32 v60, 0xffff0000, v60
	v_cndmask_b32_e64 v47, 0, v47, s[2:3]
	v_cndmask_b32_e64 v45, 0, v45, s[6:7]
	v_cndmask_b32_e64 v61, 0, v61, s[8:9]
	v_cndmask_b32_e64 v60, 0, v60, s[10:11]
	v_or_b32_e32 v61, v61, v47
	v_or_b32_e32 v60, v60, v45
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[48:49], v[66:67], v[72:75]
	v_lshrrev_b32_e32 v45, 4, v22
	v_mfma_f32_4x4x4bf16_1k v[60:63], v[48:49], v[60:61], v[62:65]
	v_lshrrev_b32_e32 v49, 5, v22
	v_and_b32_e32 v45, 0x7070707, v45
	v_and_b32_e32 v49, 0x4040404, v49
	v_perm_b32 v47, s17, v42, v45
	v_perm_b32 v48, s18, v43, v45
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v47, v47, v48, v49
	v_perm_b32 v48, s19, v44, v45
	v_perm_b32 v45, s20, v46, v45
	v_perm_b32 v45, v48, v45, v49
	v_perm_b32 v49, v47, v45, s21
	v_perm_b32 v48, v47, v45, s22
	v_and_b32_e32 v45, 0x7c00, v27
	v_and_b32_e32 v47, 0x7c00, v26
	v_and_b32_e32 v64, 0x7c000000, v27
	v_and_b32_e32 v65, 0x7c000000, v26
	v_and_b32_e32 v74, 0xffff, v27
	v_and_b32_e32 v75, 0xffff, v26
	v_and_b32_e32 v73, 0xffff0000, v27
	v_and_b32_e32 v72, 0xffff0000, v26
	v_cmp_eq_u32_e64 s[2:3], 0, v45
	v_cmp_eq_u32_e64 s[6:7], 0, v47
	v_cmp_eq_u32_e64 s[8:9], 0, v64
	v_cmp_eq_u32_e64 s[10:11], 0, v65
	v_cndmask_b32_e64 v45, v74, 0, s[2:3]
	v_cndmask_b32_e64 v47, v75, 0, s[6:7]
	v_cndmask_b32_e64 v64, v73, 0, s[8:9]
	v_cndmask_b32_e64 v74, v72, 0, s[10:11]
	v_pk_mul_f32 v[58:59], v[58:59], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v65, v64, v45
	v_or_b32_e32 v64, v74, v47
	v_lshrrev_b32_e32 v45, 16, v58
	v_lshrrev_b32_e32 v47, 16, v59
	v_pk_mul_f32 v[58:59], v[72:73], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v59, 0xffff0000, v59
	v_and_b32_e32 v58, 0xffff0000, v58
	v_cndmask_b32_e64 v47, 0, v47, s[2:3]
	v_cndmask_b32_e64 v45, 0, v45, s[6:7]
	v_cndmask_b32_e64 v59, 0, v59, s[8:9]
	v_cndmask_b32_e64 v58, 0, v58, s[10:11]
	v_or_b32_e32 v59, v59, v47
	v_or_b32_e32 v58, v58, v45
	v_mfma_f32_4x4x4bf16_1k v[64:67], v[48:49], v[64:65], v[66:69]
	v_lshrrev_b32_e32 v45, 4, v23
	v_mfma_f32_4x4x4bf16_1k v[58:61], v[48:49], v[58:59], v[60:63]
	v_lshrrev_b32_e32 v49, 5, v23
	v_and_b32_e32 v45, 0x7070707, v45
	v_and_b32_e32 v49, 0x4040404, v49
	v_perm_b32 v47, s17, v42, v45
	v_perm_b32 v48, s18, v43, v45
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v47, v47, v48, v49
	v_perm_b32 v48, s19, v44, v45
	v_perm_b32 v45, s20, v46, v45
	v_perm_b32 v45, v48, v45, v49
	v_perm_b32 v49, v47, v45, s21
	v_perm_b32 v48, v47, v45, s22
	v_and_b32_e32 v45, 0x7c00, v29
	v_and_b32_e32 v47, 0x7c00, v28
	v_and_b32_e32 v62, 0x7c000000, v29
	v_and_b32_e32 v63, 0x7c000000, v28
	v_and_b32_e32 v72, 0xffff, v29
	v_and_b32_e32 v73, 0xffff, v28
	v_and_b32_e32 v69, 0xffff0000, v29
	v_and_b32_e32 v68, 0xffff0000, v28
	v_cmp_eq_u32_e64 s[2:3], 0, v45
	v_cmp_eq_u32_e64 s[6:7], 0, v47
	v_cmp_eq_u32_e64 s[8:9], 0, v62
	v_cmp_eq_u32_e64 s[10:11], 0, v63
	v_cndmask_b32_e64 v45, v72, 0, s[2:3]
	v_cndmask_b32_e64 v47, v73, 0, s[6:7]
	v_cndmask_b32_e64 v62, v69, 0, s[8:9]
	v_cndmask_b32_e64 v72, v68, 0, s[10:11]
	v_pk_mul_f32 v[56:57], v[56:57], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v63, v62, v45
	v_or_b32_e32 v62, v72, v47
	v_lshrrev_b32_e32 v45, 16, v56
	v_lshrrev_b32_e32 v47, 16, v57
	v_pk_mul_f32 v[56:57], v[68:69], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v57, 0xffff0000, v57
	v_and_b32_e32 v56, 0xffff0000, v56
	v_cndmask_b32_e64 v47, 0, v47, s[2:3]
	v_cndmask_b32_e64 v45, 0, v45, s[6:7]
	v_cndmask_b32_e64 v57, 0, v57, s[8:9]
	v_cndmask_b32_e64 v56, 0, v56, s[10:11]
	v_or_b32_e32 v57, v57, v47
	v_or_b32_e32 v56, v56, v45
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[48:49], v[62:63], v[64:67]
	v_lshrrev_b32_e32 v45, 4, v24
	v_mfma_f32_4x4x4bf16_1k v[56:59], v[48:49], v[56:57], v[58:61]
	v_lshrrev_b32_e32 v49, 5, v24
	v_and_b32_e32 v45, 0x7070707, v45
	v_and_b32_e32 v49, 0x4040404, v49
	v_perm_b32 v47, s17, v42, v45
	v_perm_b32 v48, s18, v43, v45
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v47, v47, v48, v49
	v_perm_b32 v48, s19, v44, v45
	v_perm_b32 v45, s20, v46, v45
	v_perm_b32 v45, v48, v45, v49
	v_perm_b32 v49, v47, v45, s21
	v_perm_b32 v48, v47, v45, s22
	v_and_b32_e32 v45, 0x7c00, v19
	v_and_b32_e32 v47, 0x7c00, v18
	v_and_b32_e32 v60, 0x7c000000, v19
	v_and_b32_e32 v61, 0x7c000000, v18
	v_and_b32_e32 v68, 0xffff, v19
	v_and_b32_e32 v69, 0xffff, v18
	v_and_b32_e32 v67, 0xffff0000, v19
	v_and_b32_e32 v66, 0xffff0000, v18
	v_cmp_eq_u32_e64 s[2:3], 0, v45
	v_cmp_eq_u32_e64 s[6:7], 0, v47
	v_cmp_eq_u32_e64 s[8:9], 0, v60
	v_cmp_eq_u32_e64 s[10:11], 0, v61
	v_cndmask_b32_e64 v45, v68, 0, s[2:3]
	v_cndmask_b32_e64 v47, v69, 0, s[6:7]
	v_cndmask_b32_e64 v60, v67, 0, s[8:9]
	v_cndmask_b32_e64 v68, v66, 0, s[10:11]
	v_pk_mul_f32 v[54:55], v[54:55], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v61, v60, v45
	v_or_b32_e32 v60, v68, v47
	v_lshrrev_b32_e32 v45, 16, v54
	v_lshrrev_b32_e32 v47, 16, v55
	v_pk_mul_f32 v[54:55], v[66:67], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v55, 0xffff0000, v55
	v_and_b32_e32 v54, 0xffff0000, v54
	v_cndmask_b32_e64 v47, 0, v47, s[2:3]
	v_cndmask_b32_e64 v45, 0, v45, s[6:7]
	v_cndmask_b32_e64 v55, 0, v55, s[8:9]
	v_cndmask_b32_e64 v54, 0, v54, s[10:11]
	v_or_b32_e32 v55, v55, v47
	v_or_b32_e32 v54, v54, v45
	v_lshrrev_b32_e32 v45, 4, v25
	v_lshrrev_b32_e32 v47, 5, v25
	v_and_b32_e32 v45, 0x7070707, v45
	v_and_b32_e32 v47, 0x4040404, v47
	v_perm_b32 v42, s17, v42, v45
	v_perm_b32 v43, s18, v43, v45
	v_or_b32_e32 v47, 0x3020100, v47
	v_perm_b32 v42, v42, v43, v47
	v_perm_b32 v43, s19, v44, v45
	v_perm_b32 v44, s20, v46, v45
	v_perm_b32 v43, v43, v44, v47
	v_and_b32_e32 v44, 0x7c000000, v21
	v_and_b32_e32 v45, 0x7c000000, v20
	v_mfma_f32_4x4x4bf16_1k v[60:63], v[48:49], v[60:61], v[62:65]
	v_perm_b32 v47, v42, v43, s21
	v_mfma_f32_4x4x4bf16_1k v[54:57], v[48:49], v[54:55], v[56:59]
	v_perm_b32 v46, v42, v43, s22
	v_and_b32_e32 v43, 0x7c00, v20
	v_and_b32_e32 v49, 0xffff0000, v21
	v_and_b32_e32 v48, 0xffff0000, v20
	v_cmp_eq_u32_e64 s[8:9], 0, v44
	v_cmp_eq_u32_e64 s[10:11], 0, v45
	v_and_b32_e32 v42, 0x7c00, v21
	v_cmp_eq_u32_e64 s[6:7], 0, v43
	v_cndmask_b32_e64 v43, v49, 0, s[8:9]
	v_cndmask_b32_e64 v44, v48, 0, s[10:11]
	v_pk_mul_f32 v[52:53], v[52:53], s[16:17] op_sel_hi:[1,0]
	v_pk_mul_f32 v[48:49], v[48:49], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v58, 0xffff, v21
	v_and_b32_e32 v59, 0xffff, v20
	v_cmp_eq_u32_e64 s[2:3], 0, v42
	v_lshrrev_b32_e32 v52, 16, v52
	v_lshrrev_b32_e32 v53, 16, v53
	v_and_b32_e32 v49, 0xffff0000, v49
	v_and_b32_e32 v48, 0xffff0000, v48
	v_cndmask_b32_e64 v42, v58, 0, s[2:3]
	v_cndmask_b32_e64 v58, v59, 0, s[6:7]
	v_cndmask_b32_e64 v53, 0, v53, s[2:3]
	v_cndmask_b32_e64 v52, 0, v52, s[6:7]
	v_cndmask_b32_e64 v49, 0, v49, s[8:9]
	v_cndmask_b32_e64 v48, 0, v48, s[10:11]
	v_or_b32_e32 v43, v43, v42
	v_or_b32_e32 v42, v44, v58
	v_or_b32_e32 v49, v49, v53
	v_or_b32_e32 v48, v48, v52
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[42:43], v[60:63]
                                        ; implicit-def: $vgpr66_vgpr67
                                        ; implicit-def: $vgpr69
                                        ; implicit-def: $vgpr65
                                        ; implicit-def: $vgpr63
                                        ; implicit-def: $vgpr61
                                        ; implicit-def: $vgpr59
                                        ; implicit-def: $vgpr53
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[46:47], v[48:49], v[54:57]
                                        ; implicit-def: $vgpr57
                                        ; implicit-def: $vgpr55
.LBB1_8:
	s_andn2_saveexec_b64 s[6:7], s[14:15]
	s_cbranch_execz .LBB1_10
; %bb.9:
	s_mov_b32 s8, 0x47800000
	v_and_b32_e32 v43, 0xffff0000, v39
	v_and_b32_e32 v42, 0xffff0000, v38
	v_pk_mul_f32 v[44:45], v[68:69], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v46, 0x7c000000, v39
	v_lshrrev_b32_e32 v44, 16, v44
	v_pk_mul_f32 v[42:43], v[42:43], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v47, 0x7c000000, v38
	v_and_b32_e32 v48, 0x7c00, v39
	v_and_b32_e32 v43, 0xffff0000, v43
	v_cndmask_b32_e32 v44, 0, v44, vcc
	v_cmp_eq_u32_e32 vcc, 0, v46
	v_lshrrev_b32_e32 v45, 16, v45
	v_and_b32_e32 v42, 0xffff0000, v42
	v_cmp_eq_u32_e64 s[2:3], 0, v48
	v_cndmask_b32_e32 v43, 0, v43, vcc
	v_cmp_eq_u32_e32 vcc, 0, v47
	v_cndmask_b32_e64 v45, 0, v45, s[2:3]
	v_cndmask_b32_e32 v42, 0, v42, vcc
	v_or_b32_e32 v43, v43, v45
	v_or_b32_e32 v42, v42, v44
	s_mov_b32 s2, 0x42424242
	v_mov_b32_e32 v44, 0x4241413f
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[66:67], v[42:43], 0
	v_lshrrev_b32_e32 v67, 1, v23
	v_and_b32_e32 v42, 0x7070707, v23
	s_mov_b32 s3, 0xc1c1c2c2
	v_mov_b32_e32 v68, 0xc2c2c2c2
	v_and_b32_e32 v67, 0x4040404, v67
	v_perm_b32 v43, s2, v44, v42
	v_perm_b32 v66, s3, v68, v42
	v_or_b32_e32 v67, 0x3020100, v67
	s_mov_b32 s9, 0xe2b28a54
	v_mov_b32_e32 v69, 0x18c85080
	s_mov_b32 s10, 0x20b00c44
	v_mov_b32_e32 v72, 0x82a6d0fe
	v_perm_b32 v66, v43, v66, v67
	v_perm_b32 v43, s9, v69, v42
	v_perm_b32 v42, s10, v72, v42
	v_perm_b32 v42, v43, v42, v67
	s_mov_b32 s11, 0x7030602
	s_mov_b32 s14, 0x5010400
	v_and_b32_e32 v73, 0x7c00, v41
	v_pk_mul_f32 v[64:65], v[64:65], s[8:9] op_sel_hi:[1,0]
	v_perm_b32 v43, v66, v42, s11
	v_perm_b32 v42, v66, v42, s14
	v_and_b32_e32 v74, 0x7c00, v40
	v_and_b32_e32 v67, 0xffff0000, v41
	v_and_b32_e32 v66, 0xffff0000, v40
	v_lshrrev_b32_e32 v78, 16, v65
	v_cmp_eq_u32_e32 vcc, 0, v73
	v_and_b32_e32 v75, 0x7c000000, v41
	v_lshrrev_b32_e32 v77, 16, v64
	v_pk_mul_f32 v[64:65], v[66:67], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v66, 0, v78, vcc
	v_cmp_eq_u32_e32 vcc, 0, v74
	v_and_b32_e32 v76, 0x7c000000, v40
	v_and_b32_e32 v65, 0xffff0000, v65
	v_cndmask_b32_e32 v67, 0, v77, vcc
	v_cmp_eq_u32_e32 vcc, 0, v75
	v_and_b32_e32 v64, 0xffff0000, v64
	v_cndmask_b32_e32 v65, 0, v65, vcc
	v_cmp_eq_u32_e32 vcc, 0, v76
	v_cndmask_b32_e32 v64, 0, v64, vcc
	v_or_b32_e32 v65, v65, v66
	v_or_b32_e32 v64, v64, v67
	v_and_b32_e32 v66, 0x7c00, v35
	v_pk_mul_f32 v[62:63], v[62:63], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[42:43], v[64:65], v[46:49]
	v_lshrrev_b32_e32 v65, 1, v24
	v_and_b32_e32 v42, 0x7070707, v24
	v_and_b32_e32 v65, 0x4040404, v65
	v_perm_b32 v43, s2, v44, v42
	v_perm_b32 v64, s3, v68, v42
	v_or_b32_e32 v65, 0x3020100, v65
	v_perm_b32 v64, v43, v64, v65
	v_perm_b32 v43, s9, v69, v42
	v_perm_b32 v42, s10, v72, v42
	v_perm_b32 v42, v43, v42, v65
	v_perm_b32 v43, v64, v42, s11
	v_perm_b32 v42, v64, v42, s14
	v_and_b32_e32 v67, 0x7c00, v34
	v_and_b32_e32 v65, 0xffff0000, v35
	v_and_b32_e32 v64, 0xffff0000, v34
	v_lshrrev_b32_e32 v76, 16, v63
	v_cmp_eq_u32_e32 vcc, 0, v66
	v_and_b32_e32 v73, 0x7c000000, v35
	v_lshrrev_b32_e32 v75, 16, v62
	v_pk_mul_f32 v[62:63], v[64:65], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v64, 0, v76, vcc
	v_cmp_eq_u32_e32 vcc, 0, v67
	v_and_b32_e32 v74, 0x7c000000, v34
	v_and_b32_e32 v63, 0xffff0000, v63
	v_cndmask_b32_e32 v65, 0, v75, vcc
	v_cmp_eq_u32_e32 vcc, 0, v73
	v_and_b32_e32 v62, 0xffff0000, v62
	v_cndmask_b32_e32 v63, 0, v63, vcc
	v_cmp_eq_u32_e32 vcc, 0, v74
	v_cndmask_b32_e32 v62, 0, v62, vcc
	v_or_b32_e32 v63, v63, v64
	v_or_b32_e32 v62, v62, v65
	v_and_b32_e32 v64, 0x7c00, v37
	v_pk_mul_f32 v[60:61], v[60:61], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[42:43], v[62:63], v[46:49]
	v_lshrrev_b32_e32 v63, 1, v25
	v_and_b32_e32 v42, 0x7070707, v25
	v_and_b32_e32 v63, 0x4040404, v63
	v_perm_b32 v43, s2, v44, v42
	v_perm_b32 v62, s3, v68, v42
	v_or_b32_e32 v63, 0x3020100, v63
	v_perm_b32 v62, v43, v62, v63
	v_perm_b32 v43, s9, v69, v42
	v_perm_b32 v42, s10, v72, v42
	v_perm_b32 v42, v43, v42, v63
	v_perm_b32 v43, v62, v42, s11
	v_perm_b32 v42, v62, v42, s14
	v_and_b32_e32 v65, 0x7c00, v36
	v_and_b32_e32 v63, 0xffff0000, v37
	v_and_b32_e32 v62, 0xffff0000, v36
	v_lshrrev_b32_e32 v74, 16, v61
	v_cmp_eq_u32_e32 vcc, 0, v64
	v_and_b32_e32 v66, 0x7c000000, v37
	v_lshrrev_b32_e32 v73, 16, v60
	v_pk_mul_f32 v[60:61], v[62:63], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v62, 0, v74, vcc
	v_cmp_eq_u32_e32 vcc, 0, v65
	v_and_b32_e32 v67, 0x7c000000, v36
	v_and_b32_e32 v61, 0xffff0000, v61
	v_cndmask_b32_e32 v63, 0, v73, vcc
	v_cmp_eq_u32_e32 vcc, 0, v66
	v_and_b32_e32 v60, 0xffff0000, v60
	v_cndmask_b32_e32 v61, 0, v61, vcc
	v_cmp_eq_u32_e32 vcc, 0, v67
	v_cndmask_b32_e32 v60, 0, v60, vcc
	v_or_b32_e32 v61, v61, v62
	v_or_b32_e32 v60, v60, v63
	v_and_b32_e32 v62, 0x7c00, v27
	v_pk_mul_f32 v[58:59], v[58:59], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[42:43], v[60:61], v[46:49]
	v_lshrrev_b32_e32 v42, 4, v22
	v_lshrrev_b32_e32 v61, 5, v22
	v_and_b32_e32 v42, 0x7070707, v42
	v_and_b32_e32 v61, 0x4040404, v61
	v_perm_b32 v43, s2, v44, v42
	v_perm_b32 v60, s3, v68, v42
	v_or_b32_e32 v61, 0x3020100, v61
	v_perm_b32 v60, v43, v60, v61
	v_perm_b32 v43, s9, v69, v42
	v_perm_b32 v42, s10, v72, v42
	v_perm_b32 v42, v43, v42, v61
	v_perm_b32 v43, v60, v42, s11
	v_perm_b32 v42, v60, v42, s14
	v_and_b32_e32 v63, 0x7c00, v26
	v_and_b32_e32 v61, 0xffff0000, v27
	v_and_b32_e32 v60, 0xffff0000, v26
	v_lshrrev_b32_e32 v67, 16, v59
	v_cmp_eq_u32_e32 vcc, 0, v62
	v_and_b32_e32 v64, 0x7c000000, v27
	v_lshrrev_b32_e32 v66, 16, v58
	v_pk_mul_f32 v[58:59], v[60:61], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v60, 0, v67, vcc
	v_cmp_eq_u32_e32 vcc, 0, v63
	v_and_b32_e32 v65, 0x7c000000, v26
	v_and_b32_e32 v59, 0xffff0000, v59
	v_cndmask_b32_e32 v61, 0, v66, vcc
	v_cmp_eq_u32_e32 vcc, 0, v64
	v_and_b32_e32 v58, 0xffff0000, v58
	v_cndmask_b32_e32 v59, 0, v59, vcc
	v_cmp_eq_u32_e32 vcc, 0, v65
	v_cndmask_b32_e32 v58, 0, v58, vcc
	v_or_b32_e32 v59, v59, v60
	v_or_b32_e32 v58, v58, v61
	v_and_b32_e32 v60, 0x7c00, v29
	v_pk_mul_f32 v[56:57], v[56:57], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[42:43], v[58:59], v[46:49]
	v_lshrrev_b32_e32 v42, 4, v23
	v_lshrrev_b32_e32 v59, 5, v23
	v_and_b32_e32 v42, 0x7070707, v42
	v_and_b32_e32 v59, 0x4040404, v59
	v_perm_b32 v43, s2, v44, v42
	v_perm_b32 v58, s3, v68, v42
	v_or_b32_e32 v59, 0x3020100, v59
	v_perm_b32 v58, v43, v58, v59
	v_perm_b32 v43, s9, v69, v42
	v_perm_b32 v42, s10, v72, v42
	v_perm_b32 v42, v43, v42, v59
	v_perm_b32 v43, v58, v42, s11
	v_perm_b32 v42, v58, v42, s14
	v_and_b32_e32 v61, 0x7c00, v28
	v_and_b32_e32 v59, 0xffff0000, v29
	v_and_b32_e32 v58, 0xffff0000, v28
	v_lshrrev_b32_e32 v65, 16, v57
	v_cmp_eq_u32_e32 vcc, 0, v60
	v_and_b32_e32 v62, 0x7c000000, v29
	v_lshrrev_b32_e32 v64, 16, v56
	v_pk_mul_f32 v[56:57], v[58:59], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v58, 0, v65, vcc
	v_cmp_eq_u32_e32 vcc, 0, v61
	v_and_b32_e32 v63, 0x7c000000, v28
	v_and_b32_e32 v57, 0xffff0000, v57
	v_cndmask_b32_e32 v59, 0, v64, vcc
	v_cmp_eq_u32_e32 vcc, 0, v62
	v_and_b32_e32 v56, 0xffff0000, v56
	v_cndmask_b32_e32 v57, 0, v57, vcc
	v_cmp_eq_u32_e32 vcc, 0, v63
	v_cndmask_b32_e32 v56, 0, v56, vcc
	v_or_b32_e32 v57, v57, v58
	v_or_b32_e32 v56, v56, v59
	v_and_b32_e32 v58, 0x7c00, v19
	v_pk_mul_f32 v[54:55], v[54:55], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[42:43], v[56:57], v[46:49]
	v_lshrrev_b32_e32 v42, 4, v24
	v_lshrrev_b32_e32 v57, 5, v24
	v_and_b32_e32 v42, 0x7070707, v42
	v_and_b32_e32 v57, 0x4040404, v57
	v_perm_b32 v43, s2, v44, v42
	v_perm_b32 v56, s3, v68, v42
	v_or_b32_e32 v57, 0x3020100, v57
	v_perm_b32 v56, v43, v56, v57
	v_perm_b32 v43, s9, v69, v42
	v_perm_b32 v42, s10, v72, v42
	v_perm_b32 v42, v43, v42, v57
	v_perm_b32 v43, v56, v42, s11
	v_perm_b32 v42, v56, v42, s14
	v_and_b32_e32 v59, 0x7c00, v18
	v_and_b32_e32 v57, 0xffff0000, v19
	v_and_b32_e32 v56, 0xffff0000, v18
	v_lshrrev_b32_e32 v63, 16, v55
	v_cmp_eq_u32_e32 vcc, 0, v58
	v_and_b32_e32 v60, 0x7c000000, v19
	v_lshrrev_b32_e32 v62, 16, v54
	v_pk_mul_f32 v[54:55], v[56:57], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v56, 0, v63, vcc
	v_cmp_eq_u32_e32 vcc, 0, v59
	v_and_b32_e32 v61, 0x7c000000, v18
	v_and_b32_e32 v55, 0xffff0000, v55
	v_cndmask_b32_e32 v57, 0, v62, vcc
	v_cmp_eq_u32_e32 vcc, 0, v60
	v_and_b32_e32 v54, 0xffff0000, v54
	v_cndmask_b32_e32 v55, 0, v55, vcc
	v_cmp_eq_u32_e32 vcc, 0, v61
	v_cndmask_b32_e32 v54, 0, v54, vcc
	v_or_b32_e32 v55, v55, v56
	v_or_b32_e32 v54, v54, v57
	v_pk_mul_f32 v[52:53], v[52:53], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v56, 0x7c00, v20
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[42:43], v[54:55], v[46:49]
	v_lshrrev_b32_e32 v42, 4, v25
	v_lshrrev_b32_e32 v54, 5, v25
	v_and_b32_e32 v42, 0x7070707, v42
	v_and_b32_e32 v54, 0x4040404, v54
	v_perm_b32 v43, s2, v44, v42
	v_perm_b32 v44, s3, v68, v42
	v_or_b32_e32 v54, 0x3020100, v54
	v_perm_b32 v44, v43, v44, v54
	v_perm_b32 v43, s9, v69, v42
	v_perm_b32 v42, s10, v72, v42
	v_perm_b32 v42, v43, v42, v54
	v_perm_b32 v43, v44, v42, s11
	v_perm_b32 v42, v44, v42, s14
	v_and_b32_e32 v44, 0x7c00, v21
	v_and_b32_e32 v55, 0xffff0000, v21
	v_and_b32_e32 v54, 0xffff0000, v20
	v_lshrrev_b32_e32 v60, 16, v53
	v_cmp_eq_u32_e32 vcc, 0, v44
	v_and_b32_e32 v57, 0x7c000000, v21
	v_lshrrev_b32_e32 v59, 16, v52
	v_pk_mul_f32 v[52:53], v[54:55], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v44, 0, v60, vcc
	v_cmp_eq_u32_e32 vcc, 0, v56
	v_and_b32_e32 v58, 0x7c000000, v20
	v_and_b32_e32 v53, 0xffff0000, v53
	v_cndmask_b32_e32 v54, 0, v59, vcc
	v_cmp_eq_u32_e32 vcc, 0, v57
	v_and_b32_e32 v52, 0xffff0000, v52
	v_cndmask_b32_e32 v53, 0, v53, vcc
	v_cmp_eq_u32_e32 vcc, 0, v58
	v_cndmask_b32_e32 v52, 0, v52, vcc
	v_or_b32_e32 v53, v53, v44
	v_or_b32_e32 v52, v52, v54
	v_mov_b32_e32 v45, 0
	v_mov_b32_e32 v44, v45
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[42:43], v[52:53], v[46:49]
	v_mov_b32_e32 v43, v45
	v_mov_b32_e32 v42, v45
.LBB1_10:
	s_or_b64 exec, exec, s[6:7]
.LBB1_11:
	s_or_b64 exec, exec, s[12:13]
	v_cmp_eq_u32_e32 vcc, 1, v51
	v_cndmask_b32_e32 v42, v42, v43, vcc
	v_cmp_eq_u32_e64 s[2:3], 2, v51
	v_cndmask_b32_e32 v43, v46, v47, vcc
	s_waitcnt vmcnt(1)
	v_cvt_f32_f16_e32 v52, v71
	v_cmp_eq_u32_e64 s[6:7], 3, v51
	v_cndmask_b32_e64 v43, v43, v48, s[2:3]
	v_cndmask_b32_e64 v42, v42, v44, s[2:3]
	v_cndmask_b32_e64 v43, v43, v49, s[6:7]
	v_cndmask_b32_e64 v42, v42, v45, s[6:7]
	v_mul_f32_e32 v43, 0x37800000, v43
	v_add_f32_e32 v42, v42, v43
	v_mul_f32_e32 v72, v42, v52
	s_and_saveexec_b64 s[54:55], s[0:1]
	s_cbranch_execz .LBB1_21
; %bb.12:
	v_pk_mov_b32 v[42:43], v[12:13], v[12:13] op_sel:[1,0]
	v_and_b32_e32 v42, 0x7c00, v42
	v_cmp_ne_u16_e64 s[24:25], 0, v42
	v_and_b32_e32 v42, 0x7c00, v2
	v_lshrrev_b32_e32 v60, 16, v16
	v_cmp_ne_u16_e64 s[26:27], 0, v42
	v_and_b32_e32 v42, 0x7c00, v3
	v_lshrrev_b32_e32 v58, 16, v17
	v_cmp_ne_u16_e64 s[28:29], 0, v42
	v_and_b32_e32 v42, 0x7c00, v60
	v_lshrrev_b32_e32 v61, 16, v10
	v_cmp_ne_u16_e64 s[30:31], 0, v42
	v_and_b32_e32 v42, 0x7c00, v58
	v_lshrrev_b32_e32 v59, 16, v11
	v_cmp_ne_u16_e64 s[34:35], 0, v42
	v_and_b32_e32 v42, 0x7c00, v61
	v_lshrrev_b32_e32 v57, 16, v12
	v_cmp_ne_u16_e64 s[36:37], 0, v42
	v_and_b32_e32 v42, 0x7c00, v59
	v_lshrrev_b32_e32 v62, 16, v13
	v_cmp_ne_u16_e64 s[38:39], 0, v42
	v_and_b32_e32 v42, 0x7c00, v57
	v_lshrrev_b32_e32 v63, 16, v2
	v_cmp_ne_u16_e64 s[40:41], 0, v42
	v_and_b32_e32 v42, 0x7c00, v62
	v_lshrrev_b32_e32 v64, 16, v3
	v_cmp_ne_u16_e64 s[42:43], 0, v42
	v_and_b32_e32 v42, 0x7c00, v63
	v_cmp_ne_u16_e64 s[44:45], 0, v42
	v_and_b32_e32 v42, 0x7c00, v64
	v_cmp_ne_u16_e64 s[46:47], 0, v42
	v_and_b32_e32 v42, 0x7c00, v4
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v52, 16, v30
	v_cmp_ne_u16_e64 s[48:49], 0, v42
	v_and_b32_e32 v42, 0x7c00, v5
	v_and_b32_e32 v43, 0x7c00, v30
	v_cmp_ne_u16_e64 s[50:51], 0, v42
	v_and_b32_e32 v42, 0x7c00, v52
	s_movk_i32 s33, 0x7c00
	v_cmp_ne_u16_e32 vcc, 0, v43
	v_and_b32_e32 v43, 0x7c00, v31
	v_cmp_ne_u16_e64 s[52:53], 0, v42
	v_cmp_ne_u16_e64 s[2:3], 0, v43
	s_and_b64 s[52:53], vcc, s[52:53]
	v_and_b32_sdwa v42, v31, s33 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_and_b32_e32 v43, 0x7c00, v32
	s_and_b64 s[2:3], s[2:3], s[52:53]
	v_cmp_ne_u16_e32 vcc, 0, v42
	v_cmp_ne_u16_e64 s[6:7], 0, v43
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_sdwa v42, v32, s33 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshrrev_b32_e32 v54, 16, v33
	v_and_b32_e32 v43, 0x7c00, v33
	s_and_b64 s[2:3], s[6:7], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	v_cmp_ne_u16_e64 s[8:9], 0, v43
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v42, 0x7c00, v54
	v_lshrrev_b32_e32 v55, 16, v14
	v_and_b32_e32 v43, 0x7c00, v14
	s_and_b64 s[2:3], s[8:9], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	v_cmp_ne_u16_e64 s[10:11], 0, v43
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v42, 0x7c00, v55
	v_lshrrev_b32_e32 v56, 16, v15
	v_and_b32_e32 v43, 0x7c00, v15
	s_and_b64 s[2:3], s[10:11], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	v_cmp_ne_u16_e64 s[12:13], 0, v43
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v42, 0x7c00, v56
	v_and_b32_e32 v43, 0x7c00, v16
	s_and_b64 s[2:3], s[12:13], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	v_cmp_ne_u16_e64 s[14:15], 0, v43
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v43, 0x7c00, v17
	s_and_b64 s[2:3], s[14:15], s[2:3]
	v_cmp_ne_u16_e64 s[16:17], 0, v43
	s_and_b64 s[2:3], s[30:31], s[2:3]
	v_and_b32_e32 v43, 0x7c00, v10
	s_and_b64 s[2:3], s[16:17], s[2:3]
	v_cmp_ne_u16_e64 s[18:19], 0, v43
	s_and_b64 s[2:3], s[34:35], s[2:3]
	v_and_b32_e32 v43, 0x7c00, v11
	s_and_b64 s[2:3], s[18:19], s[2:3]
	v_cmp_ne_u16_e64 s[20:21], 0, v43
	s_and_b64 s[2:3], s[36:37], s[2:3]
	v_and_b32_e32 v43, 0x7c00, v12
	s_and_b64 s[2:3], s[20:21], s[2:3]
	v_cmp_ne_u16_e64 s[22:23], 0, v43
	s_and_b64 s[2:3], s[38:39], s[2:3]
	s_and_b64 s[2:3], s[22:23], s[2:3]
	s_and_b64 s[2:3], s[40:41], s[2:3]
	s_and_b64 s[2:3], s[24:25], s[2:3]
	s_and_b64 s[2:3], s[42:43], s[2:3]
	s_and_b64 s[2:3], s[26:27], s[2:3]
	s_and_b64 s[2:3], s[44:45], s[2:3]
	s_and_b64 s[2:3], s[28:29], s[2:3]
	s_and_b64 s[2:3], s[46:47], s[2:3]
	v_and_b32_sdwa v42, v4, s33 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshrrev_b32_e32 v53, 16, v5
	s_and_b64 s[2:3], s[48:49], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[2:3], vcc, s[2:3]
	v_and_b32_e32 v42, 0x7c00, v53
	s_and_b64 s[2:3], s[50:51], s[2:3]
	v_cmp_ne_u16_e32 vcc, 0, v42
	s_and_b64 s[2:3], vcc, s[2:3]
                                        ; implicit-def: $vgpr45
	s_and_saveexec_b64 s[6:7], s[2:3]
	s_xor_b64 s[2:3], exec, s[6:7]
	s_cbranch_execz .LBB1_14
; %bb.13:
	v_lshrrev_b32_e32 v45, 1, v6
	v_and_b32_e32 v42, 0x7070707, v6
	s_mov_b32 s6, 0x42424242
	v_mov_b32_e32 v48, 0x4241413f
	s_mov_b32 s7, 0xc1c1c2c2
	v_mov_b32_e32 v49, 0xc2c2c2c2
	v_and_b32_e32 v45, 0x4040404, v45
	v_perm_b32 v43, s6, v48, v42
	v_perm_b32 v44, s7, v49, v42
	v_or_b32_e32 v45, 0x3020100, v45
	s_mov_b32 s8, 0xe2b28a54
	v_mov_b32_e32 v52, 0x18c85080
	s_mov_b32 s9, 0x20b00c44
	v_mov_b32_e32 v53, 0x82a6d0fe
	v_lshrrev_b32_e32 v55, 1, v7
	v_perm_b32 v44, v43, v44, v45
	v_perm_b32 v43, s8, v52, v42
	v_perm_b32 v42, s9, v53, v42
	v_and_b32_e32 v46, 0x7070707, v7
	v_and_b32_e32 v55, 0x4040404, v55
	v_perm_b32 v42, v43, v42, v45
	s_mov_b32 s10, 0x7030602
	s_mov_b32 s11, 0x5010400
	v_perm_b32 v47, s6, v48, v46
	v_perm_b32 v54, s7, v49, v46
	v_or_b32_e32 v55, 0x3020100, v55
	v_perm_b32 v43, v44, v42, s10
	v_perm_b32 v42, v44, v42, s11
	v_perm_b32 v54, v47, v54, v55
	v_perm_b32 v47, s8, v52, v46
	v_perm_b32 v46, s9, v53, v46
	v_perm_b32 v46, v47, v46, v55
	v_perm_b32 v47, v54, v46, s10
	v_perm_b32 v46, v54, v46, s11
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[42:43], v[30:31], 0
	v_lshrrev_b32_e32 v55, 1, v8
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[32:33], v[42:45]
	v_and_b32_e32 v46, 0x7070707, v8
	v_and_b32_e32 v55, 0x4040404, v55
	v_perm_b32 v47, s6, v48, v46
	v_perm_b32 v54, s7, v49, v46
	v_or_b32_e32 v55, 0x3020100, v55
	v_perm_b32 v54, v47, v54, v55
	v_perm_b32 v47, s8, v52, v46
	v_perm_b32 v46, s9, v53, v46
	v_perm_b32 v46, v47, v46, v55
	v_perm_b32 v47, v54, v46, s10
	v_perm_b32 v46, v54, v46, s11
	v_lshrrev_b32_e32 v55, 1, v9
	v_and_b32_e32 v55, 0x4040404, v55
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[14:15], v[42:45]
	v_and_b32_e32 v46, 0x7070707, v9
	v_perm_b32 v47, s6, v48, v46
	v_perm_b32 v54, s7, v49, v46
	v_or_b32_e32 v55, 0x3020100, v55
	v_perm_b32 v54, v47, v54, v55
	v_perm_b32 v47, s8, v52, v46
	v_perm_b32 v46, s9, v53, v46
	v_perm_b32 v46, v47, v46, v55
	v_perm_b32 v47, v54, v46, s10
	v_perm_b32 v46, v54, v46, s11
	v_lshrrev_b32_e32 v55, 5, v6
	v_and_b32_e32 v55, 0x4040404, v55
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[16:17], v[42:45]
	v_lshrrev_b32_e32 v46, 4, v6
	v_and_b32_e32 v46, 0x7070707, v46
	v_perm_b32 v47, s6, v48, v46
	v_perm_b32 v54, s7, v49, v46
	v_or_b32_e32 v55, 0x3020100, v55
	v_perm_b32 v54, v47, v54, v55
	v_perm_b32 v47, s8, v52, v46
	v_perm_b32 v46, s9, v53, v46
	v_perm_b32 v46, v47, v46, v55
	v_perm_b32 v47, v54, v46, s10
	v_perm_b32 v46, v54, v46, s11
	v_lshrrev_b32_e32 v55, 5, v7
	v_and_b32_e32 v55, 0x4040404, v55
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[10:11], v[42:45]
	v_lshrrev_b32_e32 v46, 4, v7
	v_and_b32_e32 v46, 0x7070707, v46
	v_perm_b32 v47, s6, v48, v46
	v_perm_b32 v54, s7, v49, v46
	v_or_b32_e32 v55, 0x3020100, v55
	v_perm_b32 v54, v47, v54, v55
	v_perm_b32 v47, s8, v52, v46
	v_perm_b32 v46, s9, v53, v46
	v_perm_b32 v46, v47, v46, v55
	v_perm_b32 v47, v54, v46, s10
	v_perm_b32 v46, v54, v46, s11
	v_lshrrev_b32_e32 v55, 5, v8
	v_and_b32_e32 v55, 0x4040404, v55
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[12:13], v[42:45]
	v_lshrrev_b32_e32 v46, 4, v8
	v_and_b32_e32 v46, 0x7070707, v46
	v_perm_b32 v47, s6, v48, v46
	v_perm_b32 v54, s7, v49, v46
	v_or_b32_e32 v55, 0x3020100, v55
	v_perm_b32 v54, v47, v54, v55
	v_perm_b32 v47, s8, v52, v46
	v_perm_b32 v46, s9, v53, v46
	v_perm_b32 v46, v47, v46, v55
	v_perm_b32 v47, v54, v46, s10
	v_perm_b32 v46, v54, v46, s11
                                        ; implicit-def: $vgpr54
                                        ; implicit-def: $vgpr55
                                        ; implicit-def: $vgpr56
                                        ; implicit-def: $vgpr60
                                        ; implicit-def: $vgpr58
                                        ; implicit-def: $vgpr61
                                        ; implicit-def: $vgpr59
                                        ; implicit-def: $vgpr57
                                        ; implicit-def: $vgpr62
                                        ; implicit-def: $vgpr63
                                        ; implicit-def: $vgpr64
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[2:3], v[42:45]
	v_lshrrev_b32_e32 v46, 4, v9
	v_and_b32_e32 v46, 0x7070707, v46
	v_perm_b32 v47, s6, v48, v46
	v_perm_b32 v48, s7, v49, v46
	v_lshrrev_b32_e32 v49, 5, v9
	v_and_b32_e32 v49, 0x4040404, v49
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v48, v47, v48, v49
	v_perm_b32 v47, s8, v52, v46
	v_perm_b32 v46, s9, v53, v46
	v_perm_b32 v46, v47, v46, v49
	v_perm_b32 v47, v48, v46, s10
	v_perm_b32 v46, v48, v46, s11
                                        ; implicit-def: $vgpr53
                                        ; implicit-def: $vgpr52
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[4:5], v[42:45]
.LBB1_14:
	s_or_saveexec_b64 s[12:13], s[2:3]
	v_mov_b32_e32 v46, 0
	v_mov_b32_e32 v47, 0
	v_mov_b32_e32 v48, 0
	v_mov_b32_e32 v49, 0
	s_xor_b64 exec, exec, s[12:13]
	s_cbranch_execz .LBB1_20
; %bb.15:
	s_mov_b32 s2, 0x5040100
	v_or3_b32 v52, v52, v10, v61
	v_perm_b32 v42, v5, v4, s2
	v_perm_b32 v43, v30, v31, s2
	v_perm_b32 v44, v32, v33, s2
	v_or_b32_sdwa v47, v4, v17 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or3_b32 v55, v55, v2, v63
	v_lshlrev_b32_e32 v52, 16, v52
	v_perm_b32 v45, v14, v15, s2
	v_or_b32_sdwa v48, v31, v11 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_lshlrev_b32_e32 v55, 16, v55
	v_or_b32_e32 v52, v52, v43
	v_or3_b32 v47, v47, v58, v42
	v_or_b32_e32 v42, v44, v42
	v_or_b32_sdwa v46, v32, v12 dst_sel:DWORD dst_unused:UNUSED_PAD src0_sel:WORD_1 src1_sel:DWORD
	v_or3_b32 v43, v48, v59, v43
	v_or3_b32 v48, v55, v45, v52
	v_lshrrev_b32_e32 v42, 16, v42
	v_or3_b32 v49, v53, v16, v60
	v_or3_b32 v53, v56, v3, v64
	v_or3_b32 v54, v54, v13, v62
	v_lshrrev_b32_e32 v48, 16, v48
	v_or3_b32 v42, v46, v57, v42
	v_or3_b32 v47, v54, v44, v47
	v_or3_b32 v43, v53, v45, v43
	v_or3_b32 v42, v42, v49, v48
	v_or3_b32 v42, v43, v47, v42
	v_and_b32_e32 v42, 0x7c00, v42
	v_lshrrev_b32_e32 v47, 1, v6
	v_cmp_ne_u16_e64 s[2:3], 0, v42
	v_and_b32_e32 v45, 0x7070707, v6
	s_mov_b32 s17, 0x42424242
	v_mov_b32_e32 v42, 0x4241413f
	s_mov_b32 s18, 0xc1c1c2c2
	v_mov_b32_e32 v43, 0xc2c2c2c2
	v_and_b32_e32 v47, 0x4040404, v47
	v_perm_b32 v44, s17, v42, v45
	v_perm_b32 v46, s18, v43, v45
	v_or_b32_e32 v47, 0x3020100, v47
	v_perm_b32 v48, v44, v46, v47
	s_mov_b32 s19, 0xe2b28a54
	v_mov_b32_e32 v44, 0x18c85080
	s_mov_b32 s20, 0x20b00c44
	v_mov_b32_e32 v46, 0x82a6d0fe
	v_perm_b32 v49, s19, v44, v45
	v_perm_b32 v45, s20, v46, v45
	v_perm_b32 v45, v49, v45, v47
	s_mov_b32 s21, 0x7030602
	s_mov_b32 s22, 0x5010400
	v_perm_b32 v67, v48, v45, s21
	v_perm_b32 v66, v48, v45, s22
	v_and_b32_e32 v45, 0x7c00, v30
	v_cmp_eq_u32_e32 vcc, 0, v45
	v_lshlrev_b32_e32 v69, 16, v31
	v_lshlrev_b32_e32 v68, 16, v30
	v_lshlrev_b32_e32 v65, 16, v33
	v_lshlrev_b32_e32 v64, 16, v32
	v_lshlrev_b32_e32 v63, 16, v15
	v_lshlrev_b32_e32 v62, 16, v14
	v_lshlrev_b32_e32 v61, 16, v17
	v_lshlrev_b32_e32 v60, 16, v16
	v_lshlrev_b32_e32 v59, 16, v11
	v_lshlrev_b32_e32 v58, 16, v10
	v_lshlrev_b32_e32 v57, 16, v13
	v_lshlrev_b32_e32 v56, 16, v12
	v_lshlrev_b32_e32 v55, 16, v3
	v_lshlrev_b32_e32 v54, 16, v2
	v_lshlrev_b32_e32 v53, 16, v5
	v_lshlrev_b32_e32 v52, 16, v4
                                        ; implicit-def: $vgpr45
                                        ; implicit-def: $vgpr49
	s_and_saveexec_b64 s[6:7], s[2:3]
	s_xor_b64 s[14:15], exec, s[6:7]
	s_cbranch_execz .LBB1_17
; %bb.16:
	v_and_b32_e32 v45, 0x7c000000, v31
	v_and_b32_e32 v47, 0x7c000000, v30
	v_and_b32_e32 v73, 0x7c00, v31
	v_and_b32_e32 v48, 0xffff, v30
	v_cndmask_b32_e64 v74, v48, 0, vcc
	v_and_b32_e32 v49, 0xffff0000, v31
	v_and_b32_e32 v48, 0xffff0000, v30
	v_and_b32_e32 v75, 0xffff, v31
	v_cmp_eq_u32_e64 s[2:3], 0, v73
	v_cmp_eq_u32_e64 s[6:7], 0, v47
	v_cmp_eq_u32_e64 s[8:9], 0, v45
	s_mov_b32 s16, 0x47800000
	v_cndmask_b32_e64 v73, v75, 0, s[2:3]
	v_cndmask_b32_e64 v47, v48, 0, s[6:7]
	v_cndmask_b32_e64 v45, v49, 0, s[8:9]
	v_pk_mul_f32 v[68:69], v[68:69], s[16:17] op_sel_hi:[1,0]
	v_pk_mul_f32 v[48:49], v[48:49], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v74, v47, v74
	v_or_b32_e32 v75, v45, v73
	v_lshrrev_b32_e32 v45, 16, v68
	v_lshrrev_b32_e32 v47, 16, v69
	v_and_b32_e32 v49, 0xffff0000, v49
	v_and_b32_e32 v48, 0xffff0000, v48
	v_cndmask_b32_e64 v47, 0, v47, s[2:3]
	v_cndmask_b32_e32 v45, 0, v45, vcc
	v_cndmask_b32_e64 v49, 0, v49, s[8:9]
	v_cndmask_b32_e64 v48, 0, v48, s[6:7]
	v_or_b32_e32 v49, v49, v47
	v_or_b32_e32 v48, v48, v45
	v_mfma_f32_4x4x4bf16_1k v[74:77], v[66:67], v[74:75], 0
	v_and_b32_e32 v45, 0x7070707, v7
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[66:67], v[48:49], 0
	v_lshrrev_b32_e32 v49, 1, v7
	v_and_b32_e32 v49, 0x4040404, v49
	v_perm_b32 v47, s17, v42, v45
	v_perm_b32 v48, s18, v43, v45
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v47, v47, v48, v49
	v_perm_b32 v48, s19, v44, v45
	v_perm_b32 v45, s20, v46, v45
	v_perm_b32 v45, v48, v45, v49
	v_perm_b32 v49, v47, v45, s21
	v_perm_b32 v48, v47, v45, s22
	v_and_b32_e32 v45, 0x7c00, v33
	v_and_b32_e32 v47, 0x7c00, v32
	v_and_b32_e32 v73, 0x7c000000, v33
	v_and_b32_e32 v80, 0x7c000000, v32
	v_and_b32_e32 v81, 0xffff, v33
	v_and_b32_e32 v82, 0xffff, v32
	v_and_b32_e32 v79, 0xffff0000, v33
	v_and_b32_e32 v78, 0xffff0000, v32
	v_cmp_eq_u32_e64 s[2:3], 0, v45
	v_cmp_eq_u32_e64 s[6:7], 0, v47
	v_cmp_eq_u32_e64 s[8:9], 0, v73
	v_cmp_eq_u32_e64 s[10:11], 0, v80
	v_cndmask_b32_e64 v45, v81, 0, s[2:3]
	v_cndmask_b32_e64 v47, v82, 0, s[6:7]
	v_cndmask_b32_e64 v73, v79, 0, s[8:9]
	v_cndmask_b32_e64 v80, v78, 0, s[10:11]
	v_pk_mul_f32 v[64:65], v[64:65], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v81, v73, v45
	v_or_b32_e32 v80, v80, v47
	v_lshrrev_b32_e32 v45, 16, v64
	v_lshrrev_b32_e32 v47, 16, v65
	v_pk_mul_f32 v[64:65], v[78:79], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v65, 0xffff0000, v65
	v_and_b32_e32 v64, 0xffff0000, v64
	v_cndmask_b32_e64 v47, 0, v47, s[2:3]
	v_cndmask_b32_e64 v45, 0, v45, s[6:7]
	v_cndmask_b32_e64 v65, 0, v65, s[8:9]
	v_cndmask_b32_e64 v64, 0, v64, s[10:11]
	v_or_b32_e32 v65, v65, v47
	v_or_b32_e32 v64, v64, v45
	v_mfma_f32_4x4x4bf16_1k v[74:77], v[48:49], v[80:81], v[74:77]
	v_and_b32_e32 v45, 0x7070707, v8
	v_mfma_f32_4x4x4bf16_1k v[64:67], v[48:49], v[64:65], v[66:69]
	v_lshrrev_b32_e32 v49, 1, v8
	v_and_b32_e32 v49, 0x4040404, v49
	v_perm_b32 v47, s17, v42, v45
	v_perm_b32 v48, s18, v43, v45
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v47, v47, v48, v49
	v_perm_b32 v48, s19, v44, v45
	v_perm_b32 v45, s20, v46, v45
	v_perm_b32 v45, v48, v45, v49
	v_perm_b32 v49, v47, v45, s21
	v_perm_b32 v48, v47, v45, s22
	v_and_b32_e32 v45, 0x7c00, v15
	v_and_b32_e32 v47, 0x7c00, v14
	v_and_b32_e32 v73, 0x7c000000, v15
	v_and_b32_e32 v78, 0x7c000000, v14
	v_and_b32_e32 v79, 0xffff, v15
	v_and_b32_e32 v80, 0xffff, v14
	v_and_b32_e32 v69, 0xffff0000, v15
	v_and_b32_e32 v68, 0xffff0000, v14
	v_cmp_eq_u32_e64 s[2:3], 0, v45
	v_cmp_eq_u32_e64 s[6:7], 0, v47
	v_cmp_eq_u32_e64 s[8:9], 0, v73
	v_cmp_eq_u32_e64 s[10:11], 0, v78
	v_cndmask_b32_e64 v45, v79, 0, s[2:3]
	v_cndmask_b32_e64 v47, v80, 0, s[6:7]
	v_cndmask_b32_e64 v73, v69, 0, s[8:9]
	v_cndmask_b32_e64 v78, v68, 0, s[10:11]
	v_pk_mul_f32 v[62:63], v[62:63], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v79, v73, v45
	v_or_b32_e32 v78, v78, v47
	v_lshrrev_b32_e32 v45, 16, v62
	v_lshrrev_b32_e32 v47, 16, v63
	v_pk_mul_f32 v[62:63], v[68:69], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v63, 0xffff0000, v63
	v_and_b32_e32 v62, 0xffff0000, v62
	v_cndmask_b32_e64 v47, 0, v47, s[2:3]
	v_cndmask_b32_e64 v45, 0, v45, s[6:7]
	v_cndmask_b32_e64 v63, 0, v63, s[8:9]
	v_cndmask_b32_e64 v62, 0, v62, s[10:11]
	v_or_b32_e32 v63, v63, v47
	v_or_b32_e32 v62, v62, v45
	v_mfma_f32_4x4x4bf16_1k v[74:77], v[48:49], v[78:79], v[74:77]
	v_and_b32_e32 v45, 0x7070707, v9
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[48:49], v[62:63], v[64:67]
	v_lshrrev_b32_e32 v49, 1, v9
	v_and_b32_e32 v49, 0x4040404, v49
	v_perm_b32 v47, s17, v42, v45
	v_perm_b32 v48, s18, v43, v45
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v47, v47, v48, v49
	v_perm_b32 v48, s19, v44, v45
	v_perm_b32 v45, s20, v46, v45
	v_perm_b32 v45, v48, v45, v49
	v_perm_b32 v49, v47, v45, s21
	v_perm_b32 v48, v47, v45, s22
	v_and_b32_e32 v45, 0x7c00, v17
	v_and_b32_e32 v47, 0x7c00, v16
	v_and_b32_e32 v66, 0x7c000000, v17
	v_and_b32_e32 v67, 0x7c000000, v16
	v_and_b32_e32 v68, 0xffff, v17
	v_and_b32_e32 v69, 0xffff, v16
	v_and_b32_e32 v79, 0xffff0000, v17
	v_and_b32_e32 v78, 0xffff0000, v16
	v_cmp_eq_u32_e64 s[2:3], 0, v45
	v_cmp_eq_u32_e64 s[6:7], 0, v47
	v_cmp_eq_u32_e64 s[8:9], 0, v66
	v_cmp_eq_u32_e64 s[10:11], 0, v67
	v_cndmask_b32_e64 v45, v68, 0, s[2:3]
	v_cndmask_b32_e64 v47, v69, 0, s[6:7]
	v_cndmask_b32_e64 v66, v79, 0, s[8:9]
	v_cndmask_b32_e64 v68, v78, 0, s[10:11]
	v_pk_mul_f32 v[60:61], v[60:61], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v67, v66, v45
	v_or_b32_e32 v66, v68, v47
	v_lshrrev_b32_e32 v45, 16, v60
	v_lshrrev_b32_e32 v47, 16, v61
	v_pk_mul_f32 v[60:61], v[78:79], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v61, 0xffff0000, v61
	v_and_b32_e32 v60, 0xffff0000, v60
	v_cndmask_b32_e64 v47, 0, v47, s[2:3]
	v_cndmask_b32_e64 v45, 0, v45, s[6:7]
	v_cndmask_b32_e64 v61, 0, v61, s[8:9]
	v_cndmask_b32_e64 v60, 0, v60, s[10:11]
	v_or_b32_e32 v61, v61, v47
	v_or_b32_e32 v60, v60, v45
	v_mfma_f32_4x4x4bf16_1k v[66:69], v[48:49], v[66:67], v[74:77]
	v_lshrrev_b32_e32 v45, 4, v6
	v_mfma_f32_4x4x4bf16_1k v[60:63], v[48:49], v[60:61], v[62:65]
	v_lshrrev_b32_e32 v49, 5, v6
	v_and_b32_e32 v45, 0x7070707, v45
	v_and_b32_e32 v49, 0x4040404, v49
	v_perm_b32 v47, s17, v42, v45
	v_perm_b32 v48, s18, v43, v45
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v47, v47, v48, v49
	v_perm_b32 v48, s19, v44, v45
	v_perm_b32 v45, s20, v46, v45
	v_perm_b32 v45, v48, v45, v49
	v_perm_b32 v49, v47, v45, s21
	v_perm_b32 v48, v47, v45, s22
	v_and_b32_e32 v45, 0x7c00, v11
	v_and_b32_e32 v47, 0x7c00, v10
	v_and_b32_e32 v64, 0x7c000000, v11
	v_and_b32_e32 v65, 0x7c000000, v10
	v_and_b32_e32 v73, 0xffff, v11
	v_and_b32_e32 v76, 0xffff, v10
	v_and_b32_e32 v75, 0xffff0000, v11
	v_and_b32_e32 v74, 0xffff0000, v10
	v_cmp_eq_u32_e64 s[2:3], 0, v45
	v_cmp_eq_u32_e64 s[6:7], 0, v47
	v_cmp_eq_u32_e64 s[8:9], 0, v64
	v_cmp_eq_u32_e64 s[10:11], 0, v65
	v_cndmask_b32_e64 v45, v73, 0, s[2:3]
	v_cndmask_b32_e64 v47, v76, 0, s[6:7]
	v_cndmask_b32_e64 v64, v75, 0, s[8:9]
	v_cndmask_b32_e64 v73, v74, 0, s[10:11]
	v_pk_mul_f32 v[58:59], v[58:59], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v65, v64, v45
	v_or_b32_e32 v64, v73, v47
	v_lshrrev_b32_e32 v45, 16, v58
	v_lshrrev_b32_e32 v47, 16, v59
	v_pk_mul_f32 v[58:59], v[74:75], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v59, 0xffff0000, v59
	v_and_b32_e32 v58, 0xffff0000, v58
	v_cndmask_b32_e64 v47, 0, v47, s[2:3]
	v_cndmask_b32_e64 v45, 0, v45, s[6:7]
	v_cndmask_b32_e64 v59, 0, v59, s[8:9]
	v_cndmask_b32_e64 v58, 0, v58, s[10:11]
	v_or_b32_e32 v59, v59, v47
	v_or_b32_e32 v58, v58, v45
	v_mfma_f32_4x4x4bf16_1k v[64:67], v[48:49], v[64:65], v[66:69]
	v_lshrrev_b32_e32 v45, 4, v7
	v_mfma_f32_4x4x4bf16_1k v[58:61], v[48:49], v[58:59], v[60:63]
	v_lshrrev_b32_e32 v49, 5, v7
	v_and_b32_e32 v45, 0x7070707, v45
	v_and_b32_e32 v49, 0x4040404, v49
	v_perm_b32 v47, s17, v42, v45
	v_perm_b32 v48, s18, v43, v45
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v47, v47, v48, v49
	v_perm_b32 v48, s19, v44, v45
	v_perm_b32 v45, s20, v46, v45
	v_perm_b32 v45, v48, v45, v49
	v_perm_b32 v49, v47, v45, s21
	v_perm_b32 v48, v47, v45, s22
	v_and_b32_e32 v45, 0x7c00, v13
	v_and_b32_e32 v47, 0x7c00, v12
	v_and_b32_e32 v62, 0x7c000000, v13
	v_and_b32_e32 v63, 0x7c000000, v12
	v_and_b32_e32 v73, 0xffff, v13
	v_and_b32_e32 v74, 0xffff, v12
	v_and_b32_e32 v69, 0xffff0000, v13
	v_and_b32_e32 v68, 0xffff0000, v12
	v_cmp_eq_u32_e64 s[2:3], 0, v45
	v_cmp_eq_u32_e64 s[6:7], 0, v47
	v_cmp_eq_u32_e64 s[8:9], 0, v62
	v_cmp_eq_u32_e64 s[10:11], 0, v63
	v_cndmask_b32_e64 v45, v73, 0, s[2:3]
	v_cndmask_b32_e64 v47, v74, 0, s[6:7]
	v_cndmask_b32_e64 v62, v69, 0, s[8:9]
	v_cndmask_b32_e64 v73, v68, 0, s[10:11]
	v_pk_mul_f32 v[56:57], v[56:57], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v63, v62, v45
	v_or_b32_e32 v62, v73, v47
	v_lshrrev_b32_e32 v45, 16, v56
	v_lshrrev_b32_e32 v47, 16, v57
	v_pk_mul_f32 v[56:57], v[68:69], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v57, 0xffff0000, v57
	v_and_b32_e32 v56, 0xffff0000, v56
	v_cndmask_b32_e64 v47, 0, v47, s[2:3]
	v_cndmask_b32_e64 v45, 0, v45, s[6:7]
	v_cndmask_b32_e64 v57, 0, v57, s[8:9]
	v_cndmask_b32_e64 v56, 0, v56, s[10:11]
	v_or_b32_e32 v57, v57, v47
	v_or_b32_e32 v56, v56, v45
	v_mfma_f32_4x4x4bf16_1k v[62:65], v[48:49], v[62:63], v[64:67]
	v_lshrrev_b32_e32 v45, 4, v8
	v_mfma_f32_4x4x4bf16_1k v[56:59], v[48:49], v[56:57], v[58:61]
	v_lshrrev_b32_e32 v49, 5, v8
	v_and_b32_e32 v45, 0x7070707, v45
	v_and_b32_e32 v49, 0x4040404, v49
	v_perm_b32 v47, s17, v42, v45
	v_perm_b32 v48, s18, v43, v45
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v47, v47, v48, v49
	v_perm_b32 v48, s19, v44, v45
	v_perm_b32 v45, s20, v46, v45
	v_perm_b32 v45, v48, v45, v49
	v_perm_b32 v49, v47, v45, s21
	v_perm_b32 v48, v47, v45, s22
	v_and_b32_e32 v45, 0x7c00, v3
	v_and_b32_e32 v47, 0x7c00, v2
	v_and_b32_e32 v60, 0x7c000000, v3
	v_and_b32_e32 v61, 0x7c000000, v2
	v_and_b32_e32 v68, 0xffff, v3
	v_and_b32_e32 v69, 0xffff, v2
	v_and_b32_e32 v67, 0xffff0000, v3
	v_and_b32_e32 v66, 0xffff0000, v2
	v_cmp_eq_u32_e64 s[2:3], 0, v45
	v_cmp_eq_u32_e64 s[6:7], 0, v47
	v_cmp_eq_u32_e64 s[8:9], 0, v60
	v_cmp_eq_u32_e64 s[10:11], 0, v61
	v_cndmask_b32_e64 v45, v68, 0, s[2:3]
	v_cndmask_b32_e64 v47, v69, 0, s[6:7]
	v_cndmask_b32_e64 v60, v67, 0, s[8:9]
	v_cndmask_b32_e64 v68, v66, 0, s[10:11]
	v_pk_mul_f32 v[54:55], v[54:55], s[16:17] op_sel_hi:[1,0]
	v_or_b32_e32 v61, v60, v45
	v_or_b32_e32 v60, v68, v47
	v_lshrrev_b32_e32 v45, 16, v54
	v_lshrrev_b32_e32 v47, 16, v55
	v_pk_mul_f32 v[54:55], v[66:67], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v55, 0xffff0000, v55
	v_and_b32_e32 v54, 0xffff0000, v54
	v_cndmask_b32_e64 v47, 0, v47, s[2:3]
	v_cndmask_b32_e64 v45, 0, v45, s[6:7]
	v_cndmask_b32_e64 v55, 0, v55, s[8:9]
	v_cndmask_b32_e64 v54, 0, v54, s[10:11]
	v_or_b32_e32 v55, v55, v47
	v_or_b32_e32 v54, v54, v45
	v_lshrrev_b32_e32 v45, 4, v9
	v_lshrrev_b32_e32 v47, 5, v9
	v_and_b32_e32 v45, 0x7070707, v45
	v_and_b32_e32 v47, 0x4040404, v47
	v_perm_b32 v42, s17, v42, v45
	v_perm_b32 v43, s18, v43, v45
	v_or_b32_e32 v47, 0x3020100, v47
	v_perm_b32 v42, v42, v43, v47
	v_perm_b32 v43, s19, v44, v45
	v_perm_b32 v44, s20, v46, v45
	v_perm_b32 v43, v43, v44, v47
	v_and_b32_e32 v44, 0x7c000000, v5
	v_and_b32_e32 v45, 0x7c000000, v4
	v_mfma_f32_4x4x4bf16_1k v[60:63], v[48:49], v[60:61], v[62:65]
	v_perm_b32 v47, v42, v43, s21
	v_mfma_f32_4x4x4bf16_1k v[54:57], v[48:49], v[54:55], v[56:59]
	v_perm_b32 v46, v42, v43, s22
	v_and_b32_e32 v43, 0x7c00, v4
	v_and_b32_e32 v49, 0xffff0000, v5
	v_and_b32_e32 v48, 0xffff0000, v4
	v_cmp_eq_u32_e64 s[8:9], 0, v44
	v_cmp_eq_u32_e64 s[10:11], 0, v45
	v_and_b32_e32 v42, 0x7c00, v5
	v_cmp_eq_u32_e64 s[6:7], 0, v43
	v_cndmask_b32_e64 v43, v49, 0, s[8:9]
	v_cndmask_b32_e64 v44, v48, 0, s[10:11]
	v_pk_mul_f32 v[52:53], v[52:53], s[16:17] op_sel_hi:[1,0]
	v_pk_mul_f32 v[48:49], v[48:49], s[16:17] op_sel_hi:[1,0]
	v_and_b32_e32 v58, 0xffff, v5
	v_and_b32_e32 v59, 0xffff, v4
	v_cmp_eq_u32_e64 s[2:3], 0, v42
	v_lshrrev_b32_e32 v52, 16, v52
	v_lshrrev_b32_e32 v53, 16, v53
	v_and_b32_e32 v49, 0xffff0000, v49
	v_and_b32_e32 v48, 0xffff0000, v48
	v_cndmask_b32_e64 v42, v58, 0, s[2:3]
	v_cndmask_b32_e64 v58, v59, 0, s[6:7]
	v_cndmask_b32_e64 v53, 0, v53, s[2:3]
	v_cndmask_b32_e64 v52, 0, v52, s[6:7]
	v_cndmask_b32_e64 v49, 0, v49, s[8:9]
	v_cndmask_b32_e64 v48, 0, v48, s[10:11]
	v_or_b32_e32 v43, v43, v42
	v_or_b32_e32 v42, v44, v58
	v_or_b32_e32 v49, v49, v53
	v_or_b32_e32 v48, v48, v52
	v_mfma_f32_4x4x4bf16_1k v[42:45], v[46:47], v[42:43], v[60:63]
                                        ; implicit-def: $vgpr66_vgpr67
                                        ; implicit-def: $vgpr69
                                        ; implicit-def: $vgpr65
                                        ; implicit-def: $vgpr63
                                        ; implicit-def: $vgpr61
                                        ; implicit-def: $vgpr59
                                        ; implicit-def: $vgpr53
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[46:47], v[48:49], v[54:57]
                                        ; implicit-def: $vgpr57
                                        ; implicit-def: $vgpr55
.LBB1_17:
	s_andn2_saveexec_b64 s[6:7], s[14:15]
	s_cbranch_execz .LBB1_19
; %bb.18:
	s_mov_b32 s8, 0x47800000
	v_and_b32_e32 v43, 0xffff0000, v31
	v_and_b32_e32 v42, 0xffff0000, v30
	v_pk_mul_f32 v[44:45], v[68:69], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v46, 0x7c000000, v31
	v_lshrrev_b32_e32 v44, 16, v44
	v_pk_mul_f32 v[42:43], v[42:43], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v47, 0x7c000000, v30
	v_and_b32_e32 v48, 0x7c00, v31
	v_and_b32_e32 v43, 0xffff0000, v43
	v_cndmask_b32_e32 v44, 0, v44, vcc
	v_cmp_eq_u32_e32 vcc, 0, v46
	v_lshrrev_b32_e32 v45, 16, v45
	v_and_b32_e32 v42, 0xffff0000, v42
	v_cmp_eq_u32_e64 s[2:3], 0, v48
	v_cndmask_b32_e32 v43, 0, v43, vcc
	v_cmp_eq_u32_e32 vcc, 0, v47
	v_cndmask_b32_e64 v45, 0, v45, s[2:3]
	v_cndmask_b32_e32 v42, 0, v42, vcc
	v_or_b32_e32 v43, v43, v45
	v_or_b32_e32 v42, v42, v44
	s_mov_b32 s2, 0x42424242
	v_mov_b32_e32 v44, 0x4241413f
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[66:67], v[42:43], 0
	v_lshrrev_b32_e32 v67, 1, v7
	v_and_b32_e32 v42, 0x7070707, v7
	s_mov_b32 s3, 0xc1c1c2c2
	v_mov_b32_e32 v68, 0xc2c2c2c2
	v_and_b32_e32 v67, 0x4040404, v67
	v_perm_b32 v43, s2, v44, v42
	v_perm_b32 v66, s3, v68, v42
	v_or_b32_e32 v67, 0x3020100, v67
	s_mov_b32 s9, 0xe2b28a54
	v_mov_b32_e32 v69, 0x18c85080
	s_mov_b32 s10, 0x20b00c44
	v_mov_b32_e32 v73, 0x82a6d0fe
	v_perm_b32 v66, v43, v66, v67
	v_perm_b32 v43, s9, v69, v42
	v_perm_b32 v42, s10, v73, v42
	v_perm_b32 v42, v43, v42, v67
	s_mov_b32 s11, 0x7030602
	s_mov_b32 s14, 0x5010400
	v_and_b32_e32 v74, 0x7c00, v33
	v_pk_mul_f32 v[64:65], v[64:65], s[8:9] op_sel_hi:[1,0]
	v_perm_b32 v43, v66, v42, s11
	v_perm_b32 v42, v66, v42, s14
	v_and_b32_e32 v75, 0x7c00, v32
	v_and_b32_e32 v67, 0xffff0000, v33
	v_and_b32_e32 v66, 0xffff0000, v32
	v_lshrrev_b32_e32 v79, 16, v65
	v_cmp_eq_u32_e32 vcc, 0, v74
	v_and_b32_e32 v76, 0x7c000000, v33
	v_lshrrev_b32_e32 v78, 16, v64
	v_pk_mul_f32 v[64:65], v[66:67], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v66, 0, v79, vcc
	v_cmp_eq_u32_e32 vcc, 0, v75
	v_and_b32_e32 v77, 0x7c000000, v32
	v_and_b32_e32 v65, 0xffff0000, v65
	v_cndmask_b32_e32 v67, 0, v78, vcc
	v_cmp_eq_u32_e32 vcc, 0, v76
	v_and_b32_e32 v64, 0xffff0000, v64
	v_cndmask_b32_e32 v65, 0, v65, vcc
	v_cmp_eq_u32_e32 vcc, 0, v77
	v_cndmask_b32_e32 v64, 0, v64, vcc
	v_or_b32_e32 v65, v65, v66
	v_or_b32_e32 v64, v64, v67
	v_and_b32_e32 v66, 0x7c00, v15
	v_pk_mul_f32 v[62:63], v[62:63], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[42:43], v[64:65], v[46:49]
	v_lshrrev_b32_e32 v65, 1, v8
	v_and_b32_e32 v42, 0x7070707, v8
	v_and_b32_e32 v65, 0x4040404, v65
	v_perm_b32 v43, s2, v44, v42
	v_perm_b32 v64, s3, v68, v42
	v_or_b32_e32 v65, 0x3020100, v65
	v_perm_b32 v64, v43, v64, v65
	v_perm_b32 v43, s9, v69, v42
	v_perm_b32 v42, s10, v73, v42
	v_perm_b32 v42, v43, v42, v65
	v_perm_b32 v43, v64, v42, s11
	v_perm_b32 v42, v64, v42, s14
	v_and_b32_e32 v67, 0x7c00, v14
	v_and_b32_e32 v65, 0xffff0000, v15
	v_and_b32_e32 v64, 0xffff0000, v14
	v_lshrrev_b32_e32 v77, 16, v63
	v_cmp_eq_u32_e32 vcc, 0, v66
	v_and_b32_e32 v74, 0x7c000000, v15
	v_lshrrev_b32_e32 v76, 16, v62
	v_pk_mul_f32 v[62:63], v[64:65], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v64, 0, v77, vcc
	v_cmp_eq_u32_e32 vcc, 0, v67
	v_and_b32_e32 v75, 0x7c000000, v14
	v_and_b32_e32 v63, 0xffff0000, v63
	v_cndmask_b32_e32 v65, 0, v76, vcc
	v_cmp_eq_u32_e32 vcc, 0, v74
	v_and_b32_e32 v62, 0xffff0000, v62
	v_cndmask_b32_e32 v63, 0, v63, vcc
	v_cmp_eq_u32_e32 vcc, 0, v75
	v_cndmask_b32_e32 v62, 0, v62, vcc
	v_or_b32_e32 v63, v63, v64
	v_or_b32_e32 v62, v62, v65
	v_and_b32_e32 v64, 0x7c00, v17
	v_pk_mul_f32 v[60:61], v[60:61], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[42:43], v[62:63], v[46:49]
	v_lshrrev_b32_e32 v63, 1, v9
	v_and_b32_e32 v42, 0x7070707, v9
	v_and_b32_e32 v63, 0x4040404, v63
	v_perm_b32 v43, s2, v44, v42
	v_perm_b32 v62, s3, v68, v42
	v_or_b32_e32 v63, 0x3020100, v63
	v_perm_b32 v62, v43, v62, v63
	v_perm_b32 v43, s9, v69, v42
	v_perm_b32 v42, s10, v73, v42
	v_perm_b32 v42, v43, v42, v63
	v_perm_b32 v43, v62, v42, s11
	v_perm_b32 v42, v62, v42, s14
	v_and_b32_e32 v65, 0x7c00, v16
	v_and_b32_e32 v63, 0xffff0000, v17
	v_and_b32_e32 v62, 0xffff0000, v16
	v_lshrrev_b32_e32 v75, 16, v61
	v_cmp_eq_u32_e32 vcc, 0, v64
	v_and_b32_e32 v66, 0x7c000000, v17
	v_lshrrev_b32_e32 v74, 16, v60
	v_pk_mul_f32 v[60:61], v[62:63], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v62, 0, v75, vcc
	v_cmp_eq_u32_e32 vcc, 0, v65
	v_and_b32_e32 v67, 0x7c000000, v16
	v_and_b32_e32 v61, 0xffff0000, v61
	v_cndmask_b32_e32 v63, 0, v74, vcc
	v_cmp_eq_u32_e32 vcc, 0, v66
	v_and_b32_e32 v60, 0xffff0000, v60
	v_cndmask_b32_e32 v61, 0, v61, vcc
	v_cmp_eq_u32_e32 vcc, 0, v67
	v_cndmask_b32_e32 v60, 0, v60, vcc
	v_or_b32_e32 v61, v61, v62
	v_or_b32_e32 v60, v60, v63
	v_and_b32_e32 v62, 0x7c00, v11
	v_pk_mul_f32 v[58:59], v[58:59], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[42:43], v[60:61], v[46:49]
	v_lshrrev_b32_e32 v42, 4, v6
	v_lshrrev_b32_e32 v61, 5, v6
	v_and_b32_e32 v42, 0x7070707, v42
	v_and_b32_e32 v61, 0x4040404, v61
	v_perm_b32 v43, s2, v44, v42
	v_perm_b32 v60, s3, v68, v42
	v_or_b32_e32 v61, 0x3020100, v61
	v_perm_b32 v60, v43, v60, v61
	v_perm_b32 v43, s9, v69, v42
	v_perm_b32 v42, s10, v73, v42
	v_perm_b32 v42, v43, v42, v61
	v_perm_b32 v43, v60, v42, s11
	v_perm_b32 v42, v60, v42, s14
	v_and_b32_e32 v63, 0x7c00, v10
	v_and_b32_e32 v61, 0xffff0000, v11
	v_and_b32_e32 v60, 0xffff0000, v10
	v_lshrrev_b32_e32 v67, 16, v59
	v_cmp_eq_u32_e32 vcc, 0, v62
	v_and_b32_e32 v64, 0x7c000000, v11
	v_lshrrev_b32_e32 v66, 16, v58
	v_pk_mul_f32 v[58:59], v[60:61], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v60, 0, v67, vcc
	v_cmp_eq_u32_e32 vcc, 0, v63
	v_and_b32_e32 v65, 0x7c000000, v10
	v_and_b32_e32 v59, 0xffff0000, v59
	v_cndmask_b32_e32 v61, 0, v66, vcc
	v_cmp_eq_u32_e32 vcc, 0, v64
	v_and_b32_e32 v58, 0xffff0000, v58
	v_cndmask_b32_e32 v59, 0, v59, vcc
	v_cmp_eq_u32_e32 vcc, 0, v65
	v_cndmask_b32_e32 v58, 0, v58, vcc
	v_or_b32_e32 v59, v59, v60
	v_or_b32_e32 v58, v58, v61
	v_and_b32_e32 v60, 0x7c00, v13
	v_pk_mul_f32 v[56:57], v[56:57], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[42:43], v[58:59], v[46:49]
	v_lshrrev_b32_e32 v42, 4, v7
	v_lshrrev_b32_e32 v59, 5, v7
	v_and_b32_e32 v42, 0x7070707, v42
	v_and_b32_e32 v59, 0x4040404, v59
	v_perm_b32 v43, s2, v44, v42
	v_perm_b32 v58, s3, v68, v42
	v_or_b32_e32 v59, 0x3020100, v59
	v_perm_b32 v58, v43, v58, v59
	v_perm_b32 v43, s9, v69, v42
	v_perm_b32 v42, s10, v73, v42
	v_perm_b32 v42, v43, v42, v59
	v_perm_b32 v43, v58, v42, s11
	v_perm_b32 v42, v58, v42, s14
	v_and_b32_e32 v61, 0x7c00, v12
	v_and_b32_e32 v59, 0xffff0000, v13
	v_and_b32_e32 v58, 0xffff0000, v12
	v_lshrrev_b32_e32 v65, 16, v57
	v_cmp_eq_u32_e32 vcc, 0, v60
	v_and_b32_e32 v62, 0x7c000000, v13
	v_lshrrev_b32_e32 v64, 16, v56
	v_pk_mul_f32 v[56:57], v[58:59], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v58, 0, v65, vcc
	v_cmp_eq_u32_e32 vcc, 0, v61
	v_and_b32_e32 v63, 0x7c000000, v12
	v_and_b32_e32 v57, 0xffff0000, v57
	v_cndmask_b32_e32 v59, 0, v64, vcc
	v_cmp_eq_u32_e32 vcc, 0, v62
	v_and_b32_e32 v56, 0xffff0000, v56
	v_cndmask_b32_e32 v57, 0, v57, vcc
	v_cmp_eq_u32_e32 vcc, 0, v63
	v_cndmask_b32_e32 v56, 0, v56, vcc
	v_or_b32_e32 v57, v57, v58
	v_or_b32_e32 v56, v56, v59
	v_and_b32_e32 v58, 0x7c00, v3
	v_pk_mul_f32 v[54:55], v[54:55], s[8:9] op_sel_hi:[1,0]
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[42:43], v[56:57], v[46:49]
	v_lshrrev_b32_e32 v42, 4, v8
	v_lshrrev_b32_e32 v57, 5, v8
	v_and_b32_e32 v42, 0x7070707, v42
	v_and_b32_e32 v57, 0x4040404, v57
	v_perm_b32 v43, s2, v44, v42
	v_perm_b32 v56, s3, v68, v42
	v_or_b32_e32 v57, 0x3020100, v57
	v_perm_b32 v56, v43, v56, v57
	v_perm_b32 v43, s9, v69, v42
	v_perm_b32 v42, s10, v73, v42
	v_perm_b32 v42, v43, v42, v57
	v_perm_b32 v43, v56, v42, s11
	v_perm_b32 v42, v56, v42, s14
	v_and_b32_e32 v59, 0x7c00, v2
	v_and_b32_e32 v57, 0xffff0000, v3
	v_and_b32_e32 v56, 0xffff0000, v2
	v_lshrrev_b32_e32 v63, 16, v55
	v_cmp_eq_u32_e32 vcc, 0, v58
	v_and_b32_e32 v60, 0x7c000000, v3
	v_lshrrev_b32_e32 v62, 16, v54
	v_pk_mul_f32 v[54:55], v[56:57], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v56, 0, v63, vcc
	v_cmp_eq_u32_e32 vcc, 0, v59
	v_and_b32_e32 v61, 0x7c000000, v2
	v_and_b32_e32 v55, 0xffff0000, v55
	v_cndmask_b32_e32 v57, 0, v62, vcc
	v_cmp_eq_u32_e32 vcc, 0, v60
	v_and_b32_e32 v54, 0xffff0000, v54
	v_cndmask_b32_e32 v55, 0, v55, vcc
	v_cmp_eq_u32_e32 vcc, 0, v61
	v_cndmask_b32_e32 v54, 0, v54, vcc
	v_or_b32_e32 v55, v55, v56
	v_or_b32_e32 v54, v54, v57
	v_pk_mul_f32 v[52:53], v[52:53], s[8:9] op_sel_hi:[1,0]
	v_and_b32_e32 v56, 0x7c00, v4
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[42:43], v[54:55], v[46:49]
	v_lshrrev_b32_e32 v42, 4, v9
	v_lshrrev_b32_e32 v54, 5, v9
	v_and_b32_e32 v42, 0x7070707, v42
	v_and_b32_e32 v54, 0x4040404, v54
	v_perm_b32 v43, s2, v44, v42
	v_perm_b32 v44, s3, v68, v42
	v_or_b32_e32 v54, 0x3020100, v54
	v_perm_b32 v44, v43, v44, v54
	v_perm_b32 v43, s9, v69, v42
	v_perm_b32 v42, s10, v73, v42
	v_perm_b32 v42, v43, v42, v54
	v_perm_b32 v43, v44, v42, s11
	v_perm_b32 v42, v44, v42, s14
	v_and_b32_e32 v44, 0x7c00, v5
	v_and_b32_e32 v55, 0xffff0000, v5
	v_and_b32_e32 v54, 0xffff0000, v4
	v_lshrrev_b32_e32 v60, 16, v53
	v_cmp_eq_u32_e32 vcc, 0, v44
	v_and_b32_e32 v57, 0x7c000000, v5
	v_lshrrev_b32_e32 v59, 16, v52
	v_pk_mul_f32 v[52:53], v[54:55], s[8:9] op_sel_hi:[1,0]
	v_cndmask_b32_e32 v44, 0, v60, vcc
	v_cmp_eq_u32_e32 vcc, 0, v56
	v_and_b32_e32 v58, 0x7c000000, v4
	v_and_b32_e32 v53, 0xffff0000, v53
	v_cndmask_b32_e32 v54, 0, v59, vcc
	v_cmp_eq_u32_e32 vcc, 0, v57
	v_and_b32_e32 v52, 0xffff0000, v52
	v_cndmask_b32_e32 v53, 0, v53, vcc
	v_cmp_eq_u32_e32 vcc, 0, v58
	v_cndmask_b32_e32 v52, 0, v52, vcc
	v_or_b32_e32 v53, v53, v44
	v_or_b32_e32 v52, v52, v54
	v_mov_b32_e32 v45, 0
	v_mov_b32_e32 v44, v45
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[42:43], v[52:53], v[46:49]
	v_mov_b32_e32 v43, v45
	v_mov_b32_e32 v42, v45
.LBB1_19:
	s_or_b64 exec, exec, s[6:7]
.LBB1_20:
	s_or_b64 exec, exec, s[12:13]
	v_cmp_eq_u32_e32 vcc, 1, v51
	v_cndmask_b32_e32 v42, v42, v43, vcc
	v_cmp_eq_u32_e64 s[2:3], 2, v51
	v_cndmask_b32_e32 v43, v46, v47, vcc
	v_cmp_eq_u32_e64 s[6:7], 3, v51
	v_cndmask_b32_e64 v43, v43, v48, s[2:3]
	v_cndmask_b32_e64 v42, v42, v44, s[2:3]
	v_cndmask_b32_e64 v43, v43, v49, s[6:7]
	v_cndmask_b32_e64 v42, v42, v45, s[6:7]
	v_mul_f32_e32 v43, 0x37800000, v43
	v_add_f32_e32 v42, v42, v43
	v_mul_f32_e32 v42, v70, v42
	v_add_f32_e32 v72, v72, v42
.LBB1_21:
	s_or_b64 exec, exec, s[54:55]
	s_branch .LBB1_26
.LBB1_22:
                                        ; implicit-def: $vgpr72
	s_and_b64 vcc, exec, s[2:3]
	s_cbranch_vccz .LBB1_26
; %bb.23:
	s_waitcnt vmcnt(0)
	v_lshrrev_b32_e32 v47, 1, v22
	v_and_b32_e32 v46, 0x7070707, v22
	s_mov_b32 s6, 0x42424242
	v_mov_b32_e32 v42, 0x4241413f
	s_mov_b32 s7, 0xc1c1c2c2
	v_mov_b32_e32 v43, 0xc2c2c2c2
	v_and_b32_e32 v47, 0x4040404, v47
	v_perm_b32 v44, s6, v42, v46
	v_perm_b32 v45, s7, v43, v46
	v_or_b32_e32 v47, 0x3020100, v47
	v_perm_b32 v48, v44, v45, v47
	s_mov_b32 s8, 0xe2b28a54
	v_mov_b32_e32 v44, 0x18c85080
	s_mov_b32 s9, 0x20b00c44
	v_mov_b32_e32 v45, 0x82a6d0fe
	v_perm_b32 v49, s8, v44, v46
	v_perm_b32 v46, s9, v45, v46
	v_perm_b32 v46, v49, v46, v47
	s_mov_b32 s10, 0x7030602
	s_mov_b32 s11, 0x5010400
	v_perm_b32 v47, v48, v46, s10
	v_perm_b32 v46, v48, v46, s11
	v_lshrrev_b32_e32 v53, 1, v23
	v_and_b32_e32 v53, 0x4040404, v53
	v_mfma_f32_4x4x4bf16_1k v[46:49], v[46:47], v[38:39], 0
	v_and_b32_e32 v38, 0x7070707, v23
	v_perm_b32 v39, s6, v42, v38
	v_perm_b32 v52, s7, v43, v38
	v_or_b32_e32 v53, 0x3020100, v53
	v_perm_b32 v52, v39, v52, v53
	v_perm_b32 v39, s8, v44, v38
	v_perm_b32 v38, s9, v45, v38
	v_perm_b32 v38, v39, v38, v53
	v_perm_b32 v39, v52, v38, s10
	v_perm_b32 v38, v52, v38, s11
	v_cmp_eq_u32_e32 vcc, 1, v51
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[38:41], v[38:39], v[40:41], v[46:49]
	s_nop 0
	v_lshrrev_b32_e32 v49, 1, v24
	v_and_b32_e32 v46, 0x7070707, v24
	v_and_b32_e32 v49, 0x4040404, v49
	v_perm_b32 v47, s6, v42, v46
	v_perm_b32 v48, s7, v43, v46
	v_or_b32_e32 v49, 0x3020100, v49
	v_perm_b32 v48, v47, v48, v49
	v_perm_b32 v47, s8, v44, v46
	v_perm_b32 v46, s9, v45, v46
	v_perm_b32 v46, v47, v46, v49
	v_perm_b32 v47, v48, v46, s10
	v_perm_b32 v46, v48, v46, s11
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[38:41], v[46:47], v[34:35], v[38:41]
	v_lshrrev_b32_e32 v47, 1, v25
	v_and_b32_e32 v34, 0x7070707, v25
	v_and_b32_e32 v47, 0x4040404, v47
	v_perm_b32 v35, s6, v42, v34
	v_perm_b32 v46, s7, v43, v34
	v_or_b32_e32 v47, 0x3020100, v47
	v_perm_b32 v46, v35, v46, v47
	v_perm_b32 v35, s8, v44, v34
	v_perm_b32 v34, s9, v45, v34
	v_perm_b32 v34, v35, v34, v47
	v_perm_b32 v35, v46, v34, s10
	v_perm_b32 v34, v46, v34, s11
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[34:37], v[34:35], v[36:37], v[38:41]
	s_nop 0
	v_lshrrev_b32_e32 v38, 4, v22
	v_lshrrev_b32_e32 v22, 5, v22
	v_and_b32_e32 v38, 0x7070707, v38
	v_and_b32_e32 v22, 0x4040404, v22
	v_perm_b32 v39, s6, v42, v38
	v_perm_b32 v40, s7, v43, v38
	v_or_b32_e32 v22, 0x3020100, v22
	v_perm_b32 v40, v39, v40, v22
	v_perm_b32 v39, s8, v44, v38
	v_perm_b32 v38, s9, v45, v38
	v_perm_b32 v22, v39, v38, v22
	v_perm_b32 v39, v40, v22, s10
	v_perm_b32 v38, v40, v22, s11
	v_lshrrev_b32_e32 v22, 4, v23
	v_lshrrev_b32_e32 v23, 5, v23
	v_and_b32_e32 v22, 0x7070707, v22
	v_and_b32_e32 v23, 0x4040404, v23
	v_mfma_f32_4x4x4bf16_1k v[34:37], v[38:39], v[26:27], v[34:37]
	v_perm_b32 v26, s6, v42, v22
	v_perm_b32 v27, s7, v43, v22
	v_or_b32_e32 v23, 0x3020100, v23
	v_perm_b32 v26, v26, v27, v23
	v_perm_b32 v27, s8, v44, v22
	v_perm_b32 v22, s9, v45, v22
	v_perm_b32 v22, v27, v22, v23
	v_perm_b32 v23, v26, v22, s10
	v_perm_b32 v22, v26, v22, s11
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[26:29], v[22:23], v[28:29], v[34:37]
	v_lshrrev_b32_e32 v22, 4, v24
	v_lshrrev_b32_e32 v24, 5, v24
	v_and_b32_e32 v22, 0x7070707, v22
	v_and_b32_e32 v24, 0x4040404, v24
	v_perm_b32 v23, s6, v42, v22
	v_perm_b32 v34, s7, v43, v22
	v_or_b32_e32 v24, 0x3020100, v24
	v_perm_b32 v34, v23, v34, v24
	v_perm_b32 v23, s8, v44, v22
	v_perm_b32 v22, s9, v45, v22
	v_perm_b32 v22, v23, v22, v24
	v_perm_b32 v23, v34, v22, s10
	v_perm_b32 v22, v34, v22, s11
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[26:29], v[22:23], v[18:19], v[26:29]
	v_lshrrev_b32_e32 v18, 4, v25
	v_lshrrev_b32_e32 v23, 5, v25
	v_and_b32_e32 v18, 0x7070707, v18
	v_and_b32_e32 v23, 0x4040404, v23
	v_perm_b32 v19, s6, v42, v18
	v_perm_b32 v22, s7, v43, v18
	v_or_b32_e32 v23, 0x3020100, v23
	v_perm_b32 v22, v19, v22, v23
	v_perm_b32 v19, s8, v44, v18
	v_perm_b32 v18, s9, v45, v18
	v_perm_b32 v18, v19, v18, v23
	v_perm_b32 v19, v22, v18, s10
	v_perm_b32 v18, v22, v18, s11
	v_cvt_f32_f16_e32 v22, v71
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[18:21], v[18:19], v[20:21], v[26:29]
	s_nop 4
	v_cndmask_b32_e32 v18, v18, v19, vcc
	v_cmp_eq_u32_e32 vcc, 2, v51
	v_cndmask_b32_e32 v18, v18, v20, vcc
	v_cmp_eq_u32_e32 vcc, 3, v51
	v_cndmask_b32_e32 v18, v18, v21, vcc
	v_mul_f32_e32 v72, v18, v22
	s_and_saveexec_b64 s[2:3], s[0:1]
	s_cbranch_execz .LBB1_25
; %bb.24:
	v_lshrrev_b32_e32 v21, 1, v6
	v_and_b32_e32 v18, 0x7070707, v6
	v_and_b32_e32 v21, 0x4040404, v21
	v_perm_b32 v19, s6, v42, v18
	v_perm_b32 v20, s7, v43, v18
	v_or_b32_e32 v21, 0x3020100, v21
	v_lshrrev_b32_e32 v25, 1, v7
	v_perm_b32 v20, v19, v20, v21
	v_perm_b32 v19, s8, v44, v18
	v_perm_b32 v18, s9, v45, v18
	v_and_b32_e32 v22, 0x7070707, v7
	v_and_b32_e32 v25, 0x4040404, v25
	v_perm_b32 v18, v19, v18, v21
	v_perm_b32 v23, s6, v42, v22
	v_perm_b32 v24, s7, v43, v22
	v_or_b32_e32 v25, 0x3020100, v25
	v_perm_b32 v19, v20, v18, s10
	v_perm_b32 v18, v20, v18, s11
	v_perm_b32 v24, v23, v24, v25
	v_perm_b32 v23, s8, v44, v22
	v_perm_b32 v22, s9, v45, v22
	v_perm_b32 v22, v23, v22, v25
	v_perm_b32 v23, v24, v22, s10
	v_perm_b32 v22, v24, v22, s11
	v_mfma_f32_4x4x4bf16_1k v[18:21], v[18:19], v[30:31], 0
	v_lshrrev_b32_e32 v25, 1, v8
	v_mfma_f32_4x4x4bf16_1k v[18:21], v[22:23], v[32:33], v[18:21]
	v_and_b32_e32 v22, 0x7070707, v8
	v_and_b32_e32 v25, 0x4040404, v25
	v_perm_b32 v23, s6, v42, v22
	v_perm_b32 v24, s7, v43, v22
	v_or_b32_e32 v25, 0x3020100, v25
	v_perm_b32 v24, v23, v24, v25
	v_perm_b32 v23, s8, v44, v22
	v_perm_b32 v22, s9, v45, v22
	v_perm_b32 v22, v23, v22, v25
	v_perm_b32 v23, v24, v22, s10
	v_perm_b32 v22, v24, v22, s11
	v_cmp_eq_u32_e32 vcc, 1, v51
	s_nop 0
	v_mfma_f32_4x4x4bf16_1k v[18:21], v[22:23], v[14:15], v[18:21]
	v_lshrrev_b32_e32 v23, 1, v9
	v_and_b32_e32 v14, 0x7070707, v9
	v_and_b32_e32 v23, 0x4040404, v23
	v_perm_b32 v15, s6, v42, v14
	v_perm_b32 v22, s7, v43, v14
	v_or_b32_e32 v23, 0x3020100, v23
	v_perm_b32 v22, v15, v22, v23
	v_perm_b32 v15, s8, v44, v14
	v_perm_b32 v14, s9, v45, v14
	v_perm_b32 v14, v15, v14, v23
	v_perm_b32 v15, v22, v14, s10
	v_perm_b32 v14, v22, v14, s11
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[14:17], v[14:15], v[16:17], v[18:21]
	s_nop 0
	v_lshrrev_b32_e32 v18, 4, v6
	v_lshrrev_b32_e32 v6, 5, v6
	v_and_b32_e32 v18, 0x7070707, v18
	v_and_b32_e32 v6, 0x4040404, v6
	v_perm_b32 v19, s6, v42, v18
	v_perm_b32 v20, s7, v43, v18
	v_or_b32_e32 v6, 0x3020100, v6
	v_perm_b32 v20, v19, v20, v6
	v_perm_b32 v19, s8, v44, v18
	v_perm_b32 v18, s9, v45, v18
	v_perm_b32 v6, v19, v18, v6
	v_perm_b32 v19, v20, v6, s10
	v_perm_b32 v18, v20, v6, s11
	v_lshrrev_b32_e32 v6, 4, v7
	v_lshrrev_b32_e32 v7, 5, v7
	v_and_b32_e32 v6, 0x7070707, v6
	v_and_b32_e32 v7, 0x4040404, v7
	v_mfma_f32_4x4x4bf16_1k v[14:17], v[18:19], v[10:11], v[14:17]
	v_perm_b32 v10, s6, v42, v6
	v_perm_b32 v11, s7, v43, v6
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v10, v10, v11, v7
	v_perm_b32 v11, s8, v44, v6
	v_perm_b32 v6, s9, v45, v6
	v_perm_b32 v6, v11, v6, v7
	v_perm_b32 v7, v10, v6, s10
	v_perm_b32 v6, v10, v6, s11
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[10:13], v[6:7], v[12:13], v[14:17]
	v_lshrrev_b32_e32 v6, 4, v8
	v_lshrrev_b32_e32 v8, 5, v8
	v_and_b32_e32 v6, 0x7070707, v6
	v_and_b32_e32 v8, 0x4040404, v8
	v_perm_b32 v7, s6, v42, v6
	v_perm_b32 v14, s7, v43, v6
	v_or_b32_e32 v8, 0x3020100, v8
	v_perm_b32 v14, v7, v14, v8
	v_perm_b32 v7, s8, v44, v6
	v_perm_b32 v6, s9, v45, v6
	v_perm_b32 v6, v7, v6, v8
	v_perm_b32 v7, v14, v6, s10
	v_perm_b32 v6, v14, v6, s11
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[10:13], v[6:7], v[2:3], v[10:13]
	v_lshrrev_b32_e32 v2, 4, v9
	v_lshrrev_b32_e32 v7, 5, v9
	v_and_b32_e32 v2, 0x7070707, v2
	v_and_b32_e32 v7, 0x4040404, v7
	v_perm_b32 v3, s6, v42, v2
	v_perm_b32 v6, s7, v43, v2
	v_or_b32_e32 v7, 0x3020100, v7
	v_perm_b32 v6, v3, v6, v7
	v_perm_b32 v3, s8, v44, v2
	v_perm_b32 v2, s9, v45, v2
	v_perm_b32 v2, v3, v2, v7
	v_perm_b32 v3, v6, v2, s10
	v_perm_b32 v2, v6, v2, s11
	s_nop 1
	v_mfma_f32_4x4x4bf16_1k v[2:5], v[2:3], v[4:5], v[10:13]
	s_nop 4
	v_cndmask_b32_e32 v2, v2, v3, vcc
	v_cmp_eq_u32_e32 vcc, 2, v51
	v_cndmask_b32_e32 v2, v2, v4, vcc
	v_cmp_eq_u32_e32 vcc, 3, v51
	v_cndmask_b32_e32 v2, v2, v5, vcc
	v_mul_f32_e32 v2, v70, v2
	v_add_f32_e32 v72, v72, v2
.LBB1_25:
	s_or_b64 exec, exec, s[2:3]
.LBB1_26:
	s_waitcnt vmcnt(3)
	v_xor_b32_e32 v2, 16, v1
	ds_bpermute_b32 v2, v2, v72
	v_xor_b32_e32 v3, 32, v1
	v_xor_b32_e32 v4, 64, v1
	v_xor_b32_e32 v1, 0x80, v1
	v_cmp_gt_u32_e32 vcc, 4, v0
	s_waitcnt lgkmcnt(0)
	v_add_f32_e32 v2, v72, v2
	ds_bpermute_b32 v3, v3, v2
	s_waitcnt lgkmcnt(0)
	v_add_f32_e32 v2, v2, v3
	ds_bpermute_b32 v3, v4, v2
	s_waitcnt lgkmcnt(0)
	v_add_f32_e32 v2, v2, v3
	ds_bpermute_b32 v1, v1, v2
	s_and_saveexec_b64 s[0:1], vcc
	s_cbranch_execz .LBB1_32
; %bb.27:
	s_load_dwordx2 s[0:1], s[4:5], 0x10
	s_waitcnt lgkmcnt(0)
	v_add_f32_e32 v1, v2, v1
	s_mov_b32 s2, 0x7f800000
	v_and_b32_e32 v0, 0x7f800000, v1
	v_ashrrev_i32_e32 v51, 31, v50
	v_cmp_ne_u32_e32 vcc, s2, v0
                                        ; implicit-def: $vgpr0
	s_and_saveexec_b64 s[2:3], vcc
	s_xor_b64 s[2:3], exec, s[2:3]
; %bb.28:
	v_bfe_u32 v0, v1, 16, 1
	s_movk_i32 s4, 0x7fff
	v_add3_u32 v0, v1, v0, s4
                                        ; implicit-def: $vgpr1
; %bb.29:
	s_andn2_saveexec_b64 s[2:3], s[2:3]
; %bb.30:
	v_mov_b32_e32 v0, 0
	v_or_b32_e32 v2, 0x10000, v1
	v_cmp_eq_u32_sdwa vcc, v1, v0 src0_sel:WORD_0 src1_sel:DWORD
	v_cndmask_b32_e32 v0, v2, v1, vcc
; %bb.31:
	s_or_b64 exec, exec, s[2:3]
	v_lshlrev_b64 v[2:3], 1, v[50:51]
	v_mov_b32_e32 v1, s1
	v_add_co_u32_e32 v2, vcc, s0, v2
	v_addc_co_u32_e32 v3, vcc, v1, v3, vcc
	global_store_short_d16_hi v[2:3], v0, off
.LBB1_32:
	s_endpgm
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel c252_iq4nl_dense_p027
		.amdhsa_group_segment_fixed_size 0
		.amdhsa_private_segment_fixed_size 0
		.amdhsa_kernarg_size 24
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
		.amdhsa_next_free_vgpr 83
		.amdhsa_next_free_sgpr 56
		.amdhsa_accum_offset 84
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
	.size	c252_iq4nl_dense_p027, .Lfunc_end1-c252_iq4nl_dense_p027
                                        ; -- End function
	.set c252_iq4nl_dense_p027.num_vgpr, 83
	.set c252_iq4nl_dense_p027.num_agpr, 0
	.set c252_iq4nl_dense_p027.numbered_sgpr, 56
	.set c252_iq4nl_dense_p027.num_named_barrier, 0
	.set c252_iq4nl_dense_p027.private_seg_size, 0
	.set c252_iq4nl_dense_p027.uses_vcc, 1
	.set c252_iq4nl_dense_p027.uses_flat_scratch, 0
	.set c252_iq4nl_dense_p027.has_dyn_sized_stack, 0
	.set c252_iq4nl_dense_p027.has_recursion, 0
	.set c252_iq4nl_dense_p027.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 15632
; TotalNumSgprs: 60
; NumVgprs: 83
; NumAgprs: 0
; TotalNumVgprs: 83
; ScratchSize: 0
; MemoryBound: 1
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 0 bytes/workgroup (compile time only)
; SGPRBlocks: 7
; VGPRBlocks: 10
; NumSGPRsForWavesPerEU: 60
; NumVGPRsForWavesPerEU: 83
; AccumOffset: 84
; Occupancy: 5
; WaveLimiterHint : 1
; COMPUTE_PGM_RSRC2:SCRATCH_EN: 0
; COMPUTE_PGM_RSRC2:USER_SGPR: 6
; COMPUTE_PGM_RSRC2:TRAP_HANDLER: 0
; COMPUTE_PGM_RSRC2:TGID_X_EN: 1
; COMPUTE_PGM_RSRC2:TGID_Y_EN: 0
; COMPUTE_PGM_RSRC2:TGID_Z_EN: 0
; COMPUTE_PGM_RSRC2:TIDIG_COMP_CNT: 0
; COMPUTE_PGM_RSRC3_GFX90A:ACCUM_OFFSET: 20
; COMPUTE_PGM_RSRC3_GFX90A:TG_SPLIT: 0
	.text
	.p2alignl 6, 3212836864
	.fill 256, 4, 3212836864
	.section	.AMDGPU.gpr_maximums,"",@progbits
	.set amdgpu.max_num_vgpr, 0
	.set amdgpu.max_num_agpr, 0
	.set amdgpu.max_num_sgpr, 0
	.text
	.type	__hip_cuid_b41dfde89d9db190,@object ; @__hip_cuid_b41dfde89d9db190
	.section	.bss,"aw",@nobits
	.globl	__hip_cuid_b41dfde89d9db190
__hip_cuid_b41dfde89d9db190:
	.byte	0                               ; 0x0
	.size	__hip_cuid_b41dfde89d9db190, 1

	.ident	"AMD clang version 22.0.0git (https://github.com/RadeonOpenCompute/llvm-project roc-7.2.1 26084 f58b06dce1f9c15707c5f808fd002e18c2accf7e)"
	.section	".note.GNU-stack","",@progbits
	.addrsig
	.addrsig_sym __hip_cuid_b41dfde89d9db190
	.amdgpu_metadata
---
amdhsa.kernels:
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
      - .actual_access:  write_only
        .address_space:  global
        .offset:         16
        .size:           8
        .value_kind:     global_buffer
    .group_segment_fixed_size: 0
    .kernarg_segment_align: 8
    .kernarg_segment_size: 24
    .language:       OpenCL C
    .language_version:
      - 2
      - 0
    .max_flat_workgroup_size: 64
    .name:           c252_iq4nl_dense_p011
    .private_segment_fixed_size: 0
    .sgpr_count:     60
    .sgpr_spill_count: 0
    .symbol:         c252_iq4nl_dense_p011.kd
    .uniform_work_group_size: 1
    .uses_dynamic_stack: false
    .vgpr_count:     111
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
      - .actual_access:  write_only
        .address_space:  global
        .offset:         16
        .size:           8
        .value_kind:     global_buffer
    .group_segment_fixed_size: 0
    .kernarg_segment_align: 8
    .kernarg_segment_size: 24
    .language:       OpenCL C
    .language_version:
      - 2
      - 0
    .max_flat_workgroup_size: 64
    .name:           c252_iq4nl_dense_p027
    .private_segment_fixed_size: 0
    .sgpr_count:     60
    .sgpr_spill_count: 0
    .symbol:         c252_iq4nl_dense_p027.kd
    .uniform_work_group_size: 1
    .uses_dynamic_stack: false
    .vgpr_count:     83
    .vgpr_spill_count: 0
    .wavefront_size: 64
amdhsa.target:   amdgcn-amd-amdhsa--gfx90a
amdhsa.version:
  - 1
  - 2
...

	.end_amdgpu_metadata
