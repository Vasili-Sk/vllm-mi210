// C252 P027: four output rows/wave, sixteen block owners/row, grid 640.
// Raises independent wave supply above P011 while preserving native blocks and fallback.
#include "iq4_nl_dense_pipe.cu"
extern "C" __global__ __launch_bounds__(64)
void c252_iq4nl_dense_p027(const uint8_t* __restrict__ W,const hip_bfloat16* __restrict__ X,hip_bfloat16* __restrict__ Y){
  using namespace c252p;const int L=threadIdx.x&63,e=L&3,h=L>>2,row=4*(int)blockIdx.x+e;const bool second=h<4,fast=globalnormal(X,L);const u8* rp=W+(size_t)row*360;Loaded a,b;load(a,rp+(size_t)h*18,X+(size_t)h*32);if(second)load(b,rp+(size_t)(h+16)*18,X+(size_t)(h+16)*32);float v;if(fast){v=dotnormal(a,e);if(second)v+=dotnormal(b,e);}else{v=dot(a,e);if(second)v+=dot(b,e);}v=red<4>(v,L);if(h==0)Y[row]=hip_bfloat16(v);
}
