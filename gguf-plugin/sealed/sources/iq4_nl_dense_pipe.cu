// C252 continuation P011: exact ordinary-input fast path with full tiny/mixed fallback.
// P018 is an INVALID fast-only structural probe preserved only as artifacts/p018.{s,hsaco,dis}.
#include <cstdint>
#include <hip/hip_runtime.h>
#include <hip/hip_bfloat16.h>
#include <hip/hip_fp16.h>
namespace c252p {
using u8=uint8_t; using u16=uint16_t; using u32=uint32_t;
using f32x4=float __attribute__((ext_vector_type(4)));
using i16x4=int16_t __attribute__((ext_vector_type(4)));
using u32x2=u32 __attribute__((ext_vector_type(2)));
using u32x4=u32 __attribute__((ext_vector_type(4)));
template<class D,class S> __device__ __forceinline__ D bc(S x){static_assert(sizeof(D)==sizeof(S));D y;__builtin_memcpy(&y,&x,sizeof(y));return y;}
__device__ __forceinline__ i16x4 op4(u16 a,u16 b,u16 c,u16 d){u32x2 x={u32(a)|(u32(b)<<16),u32(c)|(u32(d)<<16)};return bc<i16x4>(x);}
struct bf4{u32 a,b;};
template<int HIGH> __device__ __forceinline__ bf4 decode4(u32 c){
  u32 idx;if constexpr(HIGH)idx=(c>>4)&0x0f0f0f0fu;else idx=c&0x0f0f0f0fu;
  const u32 sel7=idx&0x07070707u,pick=0x03020100u|((idx&0x08080808u)>>1);
  const u32 nlo=__builtin_amdgcn_perm(0x20b00c44u,0x82a6d0feu,sel7);
  const u32 plo=__builtin_amdgcn_perm(0xe2b28a54u,0x18c85080u,sel7);
  const u32 lo=__builtin_amdgcn_perm(plo,nlo,pick);
  const u32 nhi=__builtin_amdgcn_perm(0xc1c1c2c2u,0xc2c2c2c2u,sel7);
  const u32 phi=__builtin_amdgcn_perm(0x42424242u,0x4241413fu,sel7);
  const u32 hi=__builtin_amdgcn_perm(phi,nhi,pick);
  return {__builtin_amdgcn_perm(hi,lo,0x05010400u),__builtin_amdgcn_perm(hi,lo,0x07030602u)};
}
__device__ __forceinline__ u16 tiny(u16 a){if((a&0x7f80u)>=0x0400u)return 0;const float raised=bc<float>(u32(a)<<16)*0x1p16f;return u16(bc<u32>(raised)>>16);}
__device__ __forceinline__ u16 ordinary(u16 a){return (a&0x7f80u)>=0x0400u?a:0;}
struct Loaded{u16 dbits;u32x4 packed;u32 xb[16];};
__device__ __forceinline__ void load(Loaded& z,const u8* __restrict__ b,const hip_bfloat16* __restrict__ x){
  __builtin_memcpy(&z.dbits,b,2);__builtin_memcpy(&z.packed,b+2,16);__builtin_memcpy(&z.xb,x,64);
}
__device__ __forceinline__ u16 ax(const Loaded& z,int k){const u32 a=z.xb[k>>1];return k&1?u16(a>>16):u16(a);}
__device__ __forceinline__ float dot(const Loaded& z,int e){
  bool hasSmall=false,hasNormal=false;
#pragma unroll
  for(int k=0;k<32;++k){const u16 a=ax(z,k);hasSmall|=(a&0x7f80u)<0x0400u;hasNormal|=(a&0x7f80u)>=0x0400u;}
  f32x4 normal={0,0,0,0},small={0,0,0,0};
  if(!hasSmall){
#pragma unroll
    for(int part=0;part<2;++part){
#pragma unroll
      for(int j=0;j<4;++j){bf4 q;if(part==0)q=decode4<0>(z.packed[j]);else q=decode4<1>(z.packed[j]);u32x2 wv={q.a,q.b};const int k0=part*16+4*j;
        normal=__builtin_amdgcn_mfma_f32_4x4x4bf16_1k(bc<i16x4>(wv),op4(ax(z,k0),ax(z,k0+1),ax(z,k0+2),ax(z,k0+3)),normal,0,0,0);}
    }
  }else if(!hasNormal){
#pragma unroll
    for(int part=0;part<2;++part){
#pragma unroll
      for(int j=0;j<4;++j){bf4 q;if(part==0)q=decode4<0>(z.packed[j]);else q=decode4<1>(z.packed[j]);u32x2 wv={q.a,q.b};const int k0=part*16+4*j;
        small=__builtin_amdgcn_mfma_f32_4x4x4bf16_1k(bc<i16x4>(wv),op4(tiny(ax(z,k0)),tiny(ax(z,k0+1)),tiny(ax(z,k0+2)),tiny(ax(z,k0+3))),small,0,0,0);}
    }
  }else{
#pragma unroll
    for(int part=0;part<2;++part){
#pragma unroll
      for(int j=0;j<4;++j){bf4 q;if(part==0)q=decode4<0>(z.packed[j]);else q=decode4<1>(z.packed[j]);u32x2 wv={q.a,q.b};const int k0=part*16+4*j;const u16 a=ax(z,k0),b=ax(z,k0+1),c=ax(z,k0+2),d=ax(z,k0+3);
        normal=__builtin_amdgcn_mfma_f32_4x4x4bf16_1k(bc<i16x4>(wv),op4(ordinary(a),ordinary(b),ordinary(c),ordinary(d)),normal,0,0,0);
        small=__builtin_amdgcn_mfma_f32_4x4x4bf16_1k(bc<i16x4>(wv),op4(tiny(a),tiny(b),tiny(c),tiny(d)),small,0,0,0);}
    }
  }
  return __half2float(__ushort_as_half(z.dbits))*(normal[e]+small[e]*0x1p-16f);
}
__device__ __forceinline__ bool globalnormal(const hip_bfloat16* X,int L){u32 a[5];bool r=true;
#pragma unroll
  for(int k=0;k<5;++k)__builtin_memcpy(&a[k],X+2*(L+64*k),4);
#pragma unroll
  for(int k=0;k<5;++k){r&=(u16(a[k])&0x7f80u)>=0x0400u;r&=(u16(a[k]>>16)&0x7f80u)>=0x0400u;}
  return __ballot(r)==~0ull;
}
__device__ __forceinline__ float dotnormal(const Loaded& z,int e){f32x4 v={0,0,0,0};
#pragma unroll
  for(int part=0;part<2;++part){
#pragma unroll
    for(int j=0;j<4;++j){bf4 q;if(part==0)q=decode4<0>(z.packed[j]);else q=decode4<1>(z.packed[j]);u32x2 w={q.a,q.b};const int k=part*16+4*j;
      v=__builtin_amdgcn_mfma_f32_4x4x4bf16_1k(bc<i16x4>(w),op4(ax(z,k),ax(z,k+1),ax(z,k+2),ax(z,k+3)),v,0,0,0);}}
  return __half2float(__ushort_as_half(z.dbits))*v[e];
}
__device__ __forceinline__ float dot2normal(const Loaded& a,const Loaded& b,int e){f32x4 va={0,0,0,0},vb={0,0,0,0};
#pragma unroll
  for(int part=0;part<2;++part){
#pragma unroll
    for(int j=0;j<4;++j){bf4 qa,qb;if(part==0){qa=decode4<0>(a.packed[j]);qb=decode4<0>(b.packed[j]);}else{qa=decode4<1>(a.packed[j]);qb=decode4<1>(b.packed[j]);}u32x2 wa={qa.a,qa.b},wb={qb.a,qb.b};const int k=part*16+4*j;
      va=__builtin_amdgcn_mfma_f32_4x4x4bf16_1k(bc<i16x4>(wa),op4(ax(a,k),ax(a,k+1),ax(a,k+2),ax(a,k+3)),va,0,0,0);
      vb=__builtin_amdgcn_mfma_f32_4x4x4bf16_1k(bc<i16x4>(wb),op4(ax(b,k),ax(b,k+1),ax(b,k+2),ax(b,k+3)),vb,0,0,0);}}
  return __half2float(__ushort_as_half(a.dbits))*va[e]+__half2float(__ushort_as_half(b.dbits))*vb[e];
}
__device__ __forceinline__ float dot3normal(const Loaded& a,const Loaded& b,const Loaded& c,bool vc,int e){f32x4 va={0,0,0,0},vb={0,0,0,0},vx={0,0,0,0};
#pragma unroll
  for(int part=0;part<2;++part){
#pragma unroll
    for(int j=0;j<4;++j){bf4 qa,qb,qc;if(part==0){qa=decode4<0>(a.packed[j]);qb=decode4<0>(b.packed[j]);if(vc)qc=decode4<0>(c.packed[j]);}else{qa=decode4<1>(a.packed[j]);qb=decode4<1>(b.packed[j]);if(vc)qc=decode4<1>(c.packed[j]);}u32x2 wa={qa.a,qa.b},wb={qb.a,qb.b};const int k=part*16+4*j;
      va=__builtin_amdgcn_mfma_f32_4x4x4bf16_1k(bc<i16x4>(wa),op4(ax(a,k),ax(a,k+1),ax(a,k+2),ax(a,k+3)),va,0,0,0);
      vb=__builtin_amdgcn_mfma_f32_4x4x4bf16_1k(bc<i16x4>(wb),op4(ax(b,k),ax(b,k+1),ax(b,k+2),ax(b,k+3)),vb,0,0,0);
      if(vc){u32x2 wc={qc.a,qc.b};vx=__builtin_amdgcn_mfma_f32_4x4x4bf16_1k(bc<i16x4>(wc),op4(ax(c,k),ax(c,k+1),ax(c,k+2),ax(c,k+3)),vx,0,0,0);}}}
  float v=__half2float(__ushort_as_half(a.dbits))*va[e]+__half2float(__ushort_as_half(b.dbits))*vb[e];if(vc)v+=__half2float(__ushort_as_half(c.dbits))*vx[e];return v;
}
template<int STRIDE> __device__ __forceinline__ float red(float v,int L){u32 s=bc<u32>(v);
#pragma unroll
  for(int m=STRIDE;m<=32;m<<=1)s=bc<u32>(bc<float>(s)+bc<float>((u32)__builtin_amdgcn_ds_bpermute((L^m)<<2,(int)s)));
  return bc<float>(s);
}
}
extern "C" __global__ __launch_bounds__(64)
void c252_iq4nl_dense_p011(const uint8_t* __restrict__ W,const hip_bfloat16* __restrict__ X,hip_bfloat16* __restrict__ Y){
  using namespace c252p;const int L=threadIdx.x&63,e=L&3,q=(L>>2)&1,g=L>>3;const int row=8*(int)blockIdx.x+4*q+e;
  const u8* rp=W+(size_t)row*360;const bool vc=g<4,fast=globalnormal(X,L);Loaded a,b,c;
  load(a,rp+(size_t)g*18,X+(size_t)g*32);
  load(b,rp+(size_t)(g+8)*18,X+(size_t)(g+8)*32);
  if(vc)load(c,rp+(size_t)(g+16)*18,X+(size_t)(g+16)*32);
  float v;
  if(fast){v=dot2normal(a,b,e);if(vc)v+=dotnormal(c,e);}else{v=dot(a,e)+dot(b,e);if(vc)v+=dot(c,e);}
  v=red<8>(v,L);if(g==0)Y[row]=hip_bfloat16(v);
}
