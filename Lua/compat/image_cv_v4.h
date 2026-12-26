/* Four numbers at a time for the ports of OpenCV's loops (image_cv_feat.c, image_cv_feat2.c). Every operation gives in each lane exactly what the scalar one gives, so a loop may take either.
   v4_fma(a, b, c) = fmaf(a, b, c) in each lane: one instruction on arm64; without such an instruction (the test programs on the PC) four calls. */
#ifndef MOC_IMAGE_CV_V4_H
#define MOC_IMAGE_CV_V4_H
#include <math.h>
#include <stdint.h>
#include <string.h>
#if defined(__ARM_NEON)
#include <arm_neon.h>
#elif defined(__FMA__)
#include <immintrin.h>
#endif
typedef float V4 __attribute__((vector_size(16)));
typedef double D2 __attribute__((vector_size(16)));
typedef int32_t I4 __attribute__((vector_size(16)));
typedef uint32_t U4 __attribute__((vector_size(16)));
typedef long long L2V __attribute__((vector_size(16)));
typedef float V2 __attribute__((vector_size(8)));
#define V4_INLINE static inline __attribute__((always_inline, unused))
V4_INLINE V4 v4_load(const float *p){ V4 v; memcpy(&v,p,16); return v; }
V4_INLINE void v4_store(float *p, V4 v){ memcpy(p,&v,16); }
V4_INLINE V4 v4_all(float f){ V4 v={f,f,f,f}; return v; }
V4_INLINE V4 v4_fma(V4 a, V4 b, V4 c){
#if defined(__ARM_NEON) && defined(__aarch64__)
    return (V4)vfmaq_f32((float32x4_t)c,(float32x4_t)a,(float32x4_t)b);
#elif defined(__FMA__)
    return (V4)_mm_fmadd_ps((__m128)a,(__m128)b,(__m128)c);
#else
    V4 r={fmaf(a[0],b[0],c[0]),fmaf(a[1],b[1],c[1]),fmaf(a[2],b[2],c[2]),fmaf(a[3],b[3],c[3])}; return r;
#endif
}
V4_INLINE int v4_any(I4 m){ L2V v; memcpy(&v,&m,16); return (v[0]|v[1])!=0; }
/* four doubles in two halves */
V4_INLINE void v4_widen(V4 v, D2 *lo, D2 *hi){ V2 h[2]; memcpy(h,&v,16); *lo=__builtin_convertvector(h[0],D2); *hi=__builtin_convertvector(h[1],D2); }
V4_INLINE V4 v4_narrow(D2 lo, D2 hi){ V2 h[2]={__builtin_convertvector(lo,V2),__builtin_convertvector(hi,V2)}; V4 v; memcpy(&v,h,16); return v; }
/* lrintf of numbers from 0 to 2^22 (halves to the even neighbour) */
V4_INLINE I4 v4_round(V4 v){ V4 z=v+12582912.f; I4 r; memcpy(&r,&z,16); return r-0x4b400000; }
#endif
