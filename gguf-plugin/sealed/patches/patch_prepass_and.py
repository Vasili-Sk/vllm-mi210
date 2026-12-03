#!/usr/bin/env python3
"""Aggregate five packed ordinary/tiny predicates in VGPR before one compare."""
import argparse
from pathlib import Path
ap=argparse.ArgumentParser();ap.add_argument('input');ap.add_argument('output');a=ap.parse_args()
s=Path(a.input).read_text()
old='''\ts_mov_b32 s20, 0x04000400
\ts_waitcnt vmcnt(10)
\tv_and_b32_e32 v4, 0x7c007c00, v4
\tv_pk_min_u16 v4, v4, s20
\tv_cmp_eq_u32_e64 s[2:3], s20, v4
\ts_waitcnt vmcnt(9)
\tv_and_b32_e32 v8, 0x7c007c00, v8
\tv_pk_min_u16 v8, v8, s20
\tv_cmp_eq_u32_e64 s[6:7], s20, v8
\ts_waitcnt vmcnt(8)
\tv_and_b32_e32 v9, 0x7c007c00, v9
\tv_pk_min_u16 v9, v9, s20
\tv_cmp_eq_u32_e64 s[8:9], s20, v9
\ts_waitcnt vmcnt(7)
\tv_and_b32_e32 v10, 0x7c007c00, v10
\tv_pk_min_u16 v10, v10, s20
\tv_cmp_eq_u32_e64 s[10:11], s20, v10
\ts_waitcnt vmcnt(6)
\tv_and_b32_e32 v11, 0x7c007c00, v11
\tv_pk_min_u16 v11, v11, s20
\tv_cmp_eq_u32_e64 s[12:13], s20, v11
\ts_and_b64 s[2:3], s[2:3], s[6:7]
\ts_and_b64 s[2:3], s[2:3], s[8:9]
\ts_and_b64 s[2:3], s[2:3], s[10:11]
\ts_and_b64 s[2:3], s[2:3], s[12:13]
'''
new='''\ts_mov_b32 s20, 0x04000400
\ts_waitcnt vmcnt(10)
\tv_and_b32_e32 v4, 0x7c007c00, v4
\tv_pk_min_u16 v4, v4, s20
\ts_waitcnt vmcnt(9)
\tv_and_b32_e32 v8, 0x7c007c00, v8
\tv_pk_min_u16 v8, v8, s20
\tv_and_b32_e32 v4, v4, v8
\ts_waitcnt vmcnt(8)
\tv_and_b32_e32 v9, 0x7c007c00, v9
\tv_pk_min_u16 v9, v9, s20
\tv_and_b32_e32 v4, v4, v9
\ts_waitcnt vmcnt(7)
\tv_and_b32_e32 v10, 0x7c007c00, v10
\tv_pk_min_u16 v10, v10, s20
\tv_and_b32_e32 v4, v4, v10
\ts_waitcnt vmcnt(6)
\tv_and_b32_e32 v11, 0x7c007c00, v11
\tv_pk_min_u16 v11, v11, s20
\tv_and_b32_e32 v4, v4, v11
\tv_cmp_eq_u32_e64 s[2:3], s20, v4
'''
if s.count(old)!=1: raise SystemExit(f'expected one packed prepass, got {s.count(old)}')
Path(a.output).write_text(s.replace(old,new))
