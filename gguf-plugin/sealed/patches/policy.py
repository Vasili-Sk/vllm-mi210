#!/usr/bin/env python3
"""Q504 — build the cache-policy arms by editing the emitted gfx90a assembly.

clang/LLVM 22 exposes no cache-policy builtin for a plain global load or store: the probe
src/policy_probe.cu fails with "use of undeclared identifier" for
__builtin_amdgcn_global_load_dwordx4_p0v4u32 and for __builtin_amdgcn_global_store_dwordx4_p0v4u32.
So the policy field is applied the way the lane applied it before (kernels/iq3_s-bf16x4-c128.s,
VQ039-verified): append the assembler modifier to the instruction text and reassemble.

llvm-mc on gfx90a ACCEPTS, on global_load_dwordx4 and on global_store_short:
    glc       bit 16 of word 0    (load: L1 hit_lru -> miss_evict;  store: write-through)
    slc       bit 17 of word 0    (L2 "streaming" for non-temporal accesses)
    glc slc   both
and REJECTS sc0, sc1, swpy, ca, co, wto, cc, dlc on gfx90a.

The patch is applied in place to one kernel body of a copy of the emitted assembly, and the kernel is
renamed, so the policy arm is a separate code object whose only difference from the parent is the
policy bit on the selected instructions.  A copy appended to the same file does not work: the
assembler does not emit the .amdhsa_kernel metadata for the appended body, and hipModuleGetFunction
then cannot find the symbol.

usage: make_policy.py <in.s> <out.s> <parent-symbol> <new-symbol> <modifier> <select>
  <select> = codes_loads   the global_load_dwordx4 after the first s_barrier (the code-plane stream;
                            the activation staging load and the scale staging loads sit before the
                            first barrier and are left alone)
  <select> = store         the global_store* only
"""
import re, sys

def main():
    src, dst, parent, new, mod, where = sys.argv[1:7]
    lines = open(src).read().split('\n')
    pat = re.compile(r'(?<![\w])' + re.escape(parent) + r'(?![\w])')
    start = end = None
    for i, ln in enumerate(lines):
        if start is None and ln.startswith(f'{parent}:'):
            j = i
            while j > 0 and lines[j - 1].strip().startswith(
                    ('.protected', '.globl', '.weak', '.type', '.visible', '; -- Begin')):
                j -= 1
            start = j
        if start is not None and re.search(r'\.set\s+' + re.escape(parent) + r'\.has_indirect_call', ln):
            end = i + 1
            break
    if start is None or end is None:
        sys.exit(f'{parent}: region not found')
    n, seen_barrier = 0, False
    for i in range(start, end):
        st = lines[i].strip()
        if st == 's_barrier':
            seen_barrier = True
        if where == 'codes_loads':
            if not seen_barrier or not st.startswith('global_load_dwordx4'):
                continue
        elif where == 'store':
            if not st.startswith('global_store'):
                continue
        else:
            sys.exit('unknown select ' + where)
        lines[i] = lines[i].rstrip() + ' ' + mod
        n += 1
    if n == 0:
        sys.exit('no instruction matched; refusing to emit a null policy arm')
    txt = pat.sub(new, '\n'.join(lines))
    open(dst, 'w').write(txt)
    print(f'{new}: {n} instruction(s) patched with "{mod}" (in place, symbol renamed)')

main()
