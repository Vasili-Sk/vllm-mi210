#!/usr/bin/env python3
"""Replace P027's ten scalar half checks with five packed-u16 checks."""
import argparse
from pathlib import Path
ap=argparse.ArgumentParser(); ap.add_argument('input'); ap.add_argument('output'); a=ap.parse_args()
s=Path(a.input).read_text()
old='''\ts_waitcnt vmcnt(10)
\tv_and_b32_e32 v6, 0x7c00, v4
\tv_and_b32_e32 v4, 0x7c000000, v4
\ts_waitcnt vmcnt(9)
\tv_and_b32_e32 v7, 0x7c00, v8
\tv_and_b32_e32 v8, 0x7c000000, v8
\ts_waitcnt vmcnt(8)
\tv_and_b32_e32 v12, 0x7c00, v9
\tv_and_b32_e32 v9, 0x7c000000, v9
\tv_cmp_ne_u32_e32 vcc, 0, v6
\tv_cmp_ne_u32_e64 s[2:3], 0, v4
\tv_cmp_ne_u32_e64 s[6:7], 0, v7
\tv_cmp_ne_u32_e64 s[8:9], 0, v8
\ts_waitcnt vmcnt(7)
\tv_and_b32_e32 v13, 0x7c00, v10
\tv_and_b32_e32 v10, 0x7c000000, v10
\tv_cmp_ne_u32_e64 s[10:11], 0, v12
\tv_cmp_ne_u32_e64 s[12:13], 0, v9
\ts_and_b64 s[2:3], vcc, s[2:3]
\ts_and_b64 s[6:7], s[6:7], s[8:9]
\ts_waitcnt vmcnt(6)
\tv_and_b32_e32 v14, 0x7c00, v11
\tv_and_b32_e32 v11, 0x7c000000, v11
\tv_cmp_ne_u32_e64 s[14:15], 0, v13
\tv_cmp_ne_u32_e64 s[16:17], 0, v10
\ts_and_b64 s[8:9], s[10:11], s[12:13]
\ts_and_b64 s[2:3], s[2:3], s[6:7]
\tv_cmp_ne_u32_e64 s[18:19], 0, v14
\tv_cmp_ne_u32_e64 s[20:21], 0, v11
\ts_and_b64 s[10:11], s[14:15], s[16:17]
\ts_and_b64 s[2:3], s[2:3], s[8:9]
\ts_and_b64 s[12:13], s[18:19], s[20:21]
\ts_and_b64 s[2:3], s[2:3], s[10:11]
\ts_and_b64 s[2:3], s[2:3], s[12:13]
'''
new='''\ts_mov_b32 s20, 0x04000400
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
if s.count(old)!=1: raise SystemExit(f'expected one P027 prepass, got {s.count(old)}')
s=s.replace(old,new)
Path(a.output).write_text(s)
