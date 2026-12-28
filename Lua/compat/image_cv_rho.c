/*
  IMPORTANT: READ BEFORE DOWNLOADING, COPYING, INSTALLING OR USING.

  By downloading, copying, installing or using the software you agree to this license.
  If you do not agree to this license, do not download, install,
  copy or use the software.


                          BSD 3-Clause License

 Copyright (C) 2014, Olexa Bilaniuk, Hamid Bazargani & Robert Laganiere, all rights reserved.

 Redistribution and use in source and binary forms, with or without modification,
 are permitted provided that the following conditions are met:

   * Redistribution's of source code must retain the above copyright notice,
     this list of conditions and the following disclaimer.

   * Redistribution's in binary form must reproduce the above copyright notice,
     this list of conditions and the following disclaimer in the documentation
     and/or other materials provided with the distribution.

   * The name of the copyright holders may not be used to endorse or promote products
     derived from this software without specific prior written permission.

 This software is provided by the copyright holders and contributors "as is" and
 any express or implied warranties, including, but not limited to, the implied
 warranties of merchantability and fitness for a particular purpose are disclaimed.
 In no event shall the Intel Corporation or contributors be liable for any direct,
 indirect, incidental, special, exemplary, or consequential damages
 (including, but not limited to, procurement of substitute goods or services;
 loss of use, data, or profits; or business interruption) however caused
 and on any theory of liability, whether in contract, strict liability,
 or tort (including negligence or otherwise) arising in any way out of
 the use of this software, even if advised of the possibility of such damage.
*/
/* find_homography{ method = "rho" } of image.cv.calib3d: modules/calib3d/src/rho.cpp of OpenCV 3.4.20, turned into C. The order of all operations is kept: the numbers depend on it. Added: the memory comes
   from the caller, conversions of numbers out of range are the ones of arm64, and a script that is stopped ends the search. */
#include <float.h>
#include <limits.h>
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "image_cv_rho.h"
#define SMPL_SIZE 4
#define MAXLEVMARQITERS 100
static const double MIN_DELTA_CHNG = 0.1, CHI_SQ = 1.645, SPRT_T_M = 25, SPRT_M_S = 1, SPRT_EPSILON = 0.1, SPRT_DELTA = 0.01, LM_GAIN_LO = 0.25, LM_GAIN_HI = 0.75;
typedef struct {
    struct { const float *src, *dst; char *inl; unsigned N; float maxD; unsigned maxI, rConvg; double cfd; unsigned minInl; double beta; float *finalH; } arg;
    struct { unsigned i, phNum, phEndI; double phEndFpI; unsigned phMax, phNumInl, numModels; unsigned smpl[SMPL_SIZE]; } ctrl;                /* PROSAC */
    struct { float pkdPts[SMPL_SIZE*2*2]; float *H; char *inl; unsigned numInl; } curr;                                                        /* the model under test */
    struct { float *H; char *inl; unsigned numInl; } best;
    struct { unsigned *tbl; } nr;                                                                                                              /* fewest inliers that are no accident */
    struct { double t_M, m_S, epsilon, delta, A; unsigned Ntested, Ntestedtotal; int good; double lambdaAccept, lambdaReject; } eval;         /* sequential probability ratio test */
    struct { float JtJ[8*8], tmp1[8*8], Jte[8]; } lm;                                                                                          /* Levenberg-Marquardt */
    uint64_t s[2]; float H[2][9];
} R;
static int whole(float v){ return v!=v?0:v>=2147483648.f?INT_MAX:v<=-2147483648.f?INT_MIN:(int)v; }
static unsigned up(double v){ v=ceil(v); return v>=4294967295.?UINT_MAX:v>0?(unsigned)v:0; }
static double fastRandom(R *r){                                            /* xorshift128+ */
    uint64_t x = r->s[0], y = r->s[1]; x ^= x << 23; x ^= x >> 17; x ^= y ^ (y >> 26); r->s[0] = y; r->s[1] = x; return (double)(x + y) * 5.421010862427522e-20;
}
static double sacDesignSPRTTest(double delta, double epsilon, double t_M, double m_S){
    double An, C, K, prevAn;
    unsigned i;
    C = (1-delta)  *  log((1-delta)/(1-epsilon)) +
        delta      *  log(  delta  /  epsilon  );
    K = t_M*C/m_S + 1;
    An = K;
    i  = 0;
    do{
        prevAn = An;
        An = K + log(An);
    }while((An-prevAn > 1.5e-8)  &&  (++i < 10));
    return An;
}
static void   sacInitNonRand(double    beta,
                                    unsigned  start,
                                    unsigned  N,
                                    unsigned* nonRandMinInl){
    unsigned n = SMPL_SIZE+1 > start ? SMPL_SIZE+1 : start;
    double   beta_beta1_sq_chi = sqrt(beta*(1.0-beta)) * CHI_SQ;
    for(; n < N; n++){
        double   mu      = n * beta;
        double   sigma   = sqrt((double)n)* beta_beta1_sq_chi;
        unsigned i_min   = up(SMPL_SIZE + mu + sigma);
        nonRandMinInl[n] = i_min;
    }
}
static double sacInitPEndFpI(const unsigned ransacConvg,
                                    const unsigned n,
                                    const unsigned s){
    double numer=1, denom=1;
    unsigned i;
    for(i=0;i<s;i++){
        numer *= s-i;
        denom *= n-i;
    }
    return ransacConvg*numer/denom;
}
static unsigned sacCalcIterBound(double   confidence,
                                        double   inlierRate,
                                        unsigned sampleSize,
                                        unsigned maxIterBound){
    unsigned retVal;
    double atLeastOneOutlierProbability = 1.-pow(inlierRate, (double)sampleSize);
    if(atLeastOneOutlierProbability>=1.){
        retVal = maxIterBound;
    }else if(atLeastOneOutlierProbability<=0.){
        retVal = 1;
    }else{
        retVal = up(log(1.-confidence)/log(atLeastOneOutlierProbability));
    }
    return retVal <= maxIterBound ? retVal : maxIterBound;
}
static void hFuncRefC(float* packedPoints,
                      float* H){
    float x0=*packedPoints++;
    float y0=*packedPoints++;
    float x1=*packedPoints++;
    float y1=*packedPoints++;
    float x2=*packedPoints++;
    float y2=*packedPoints++;
    float x3=*packedPoints++;
    float y3=*packedPoints++;
    float X0=*packedPoints++;
    float Y0=*packedPoints++;
    float X1=*packedPoints++;
    float Y1=*packedPoints++;
    float X2=*packedPoints++;
    float Y2=*packedPoints++;
    float X3=*packedPoints++;
    float Y3=*packedPoints++;
    float x0X0=x0*X0, x1X1=x1*X1, x2X2=x2*X2, x3X3=x3*X3;
    float x0Y0=x0*Y0, x1Y1=x1*Y1, x2Y2=x2*Y2, x3Y3=x3*Y3;
    float y0X0=y0*X0, y1X1=y1*X1, y2X2=y2*X2, y3X3=y3*X3;
    float y0Y0=y0*Y0, y1Y1=y1*Y1, y2Y2=y2*Y2, y3Y3=y3*Y3;
    float minor[2][4] = {{x0-x2,x1-x2,x2   ,x3-x2},
                         {y0-y2,y1-y2,y2   ,y3-y2}};
    float major[3][8] = {{x2X2-x0X0,x2X2-x1X1,-x2X2    ,x2X2-x3X3,x2Y2-x0Y0,x2Y2-x1Y1,-x2Y2    ,x2Y2-x3Y3},
                         {y2X2-y0X0,y2X2-y1X1,-y2X2    ,y2X2-y3X3,y2Y2-y0Y0,y2Y2-y1Y1,-y2Y2    ,y2Y2-y3Y3},
                         { (X0-X2) , (X1-X2) , (X2   ) , (X3-X2) , (Y0-Y2) , (Y1-Y2) , (Y2   ) , (Y3-Y2) }};
    float scalar1=minor[0][0], scalar2=minor[0][1];
    minor[1][1]=minor[1][1]*scalar1-minor[1][0]*scalar2;
    major[0][1]=major[0][1]*scalar1-major[0][0]*scalar2;
    major[1][1]=major[1][1]*scalar1-major[1][0]*scalar2;
    major[2][1]=major[2][1]*scalar1-major[2][0]*scalar2;
    major[0][5]=major[0][5]*scalar1-major[0][4]*scalar2;
    major[1][5]=major[1][5]*scalar1-major[1][4]*scalar2;
    major[2][5]=major[2][5]*scalar1-major[2][4]*scalar2;
    scalar2=minor[0][3];
    minor[1][3]=minor[1][3]*scalar1-minor[1][0]*scalar2;
    major[0][3]=major[0][3]*scalar1-major[0][0]*scalar2;
    major[1][3]=major[1][3]*scalar1-major[1][0]*scalar2;
    major[2][3]=major[2][3]*scalar1-major[2][0]*scalar2;
    major[0][7]=major[0][7]*scalar1-major[0][4]*scalar2;
    major[1][7]=major[1][7]*scalar1-major[1][4]*scalar2;
    major[2][7]=major[2][7]*scalar1-major[2][4]*scalar2;
    scalar1=minor[1][1];scalar2=minor[1][3];
    major[0][3]=major[0][3]*scalar1-major[0][1]*scalar2;
    major[1][3]=major[1][3]*scalar1-major[1][1]*scalar2;
    major[2][3]=major[2][3]*scalar1-major[2][1]*scalar2;
    major[0][7]=major[0][7]*scalar1-major[0][5]*scalar2;
    major[1][7]=major[1][7]*scalar1-major[1][5]*scalar2;
    major[2][7]=major[2][7]*scalar1-major[2][5]*scalar2;
    scalar2=minor[1][0];
    minor[0][0]=minor[0][0]*scalar1-minor[0][1]*scalar2;
    major[0][0]=major[0][0]*scalar1-major[0][1]*scalar2;
    major[1][0]=major[1][0]*scalar1-major[1][1]*scalar2;
    major[2][0]=major[2][0]*scalar1-major[2][1]*scalar2;
    major[0][4]=major[0][4]*scalar1-major[0][5]*scalar2;
    major[1][4]=major[1][4]*scalar1-major[1][5]*scalar2;
    major[2][4]=major[2][4]*scalar1-major[2][5]*scalar2;
    scalar1=1.0f/minor[0][0];
    major[0][0]*=scalar1;
    major[1][0]*=scalar1;
    major[2][0]*=scalar1;
    major[0][4]*=scalar1;
    major[1][4]*=scalar1;
    major[2][4]*=scalar1;
    scalar1=1.0f/minor[1][1];
    major[0][1]*=scalar1;
    major[1][1]*=scalar1;
    major[2][1]*=scalar1;
    major[0][5]*=scalar1;
    major[1][5]*=scalar1;
    major[2][5]*=scalar1;
    scalar1=minor[0][2];scalar2=minor[1][2];
    major[0][2]-=major[0][0]*scalar1+major[0][1]*scalar2;
    major[1][2]-=major[1][0]*scalar1+major[1][1]*scalar2;
    major[2][2]-=major[2][0]*scalar1+major[2][1]*scalar2;
    major[0][6]-=major[0][4]*scalar1+major[0][5]*scalar2;
    major[1][6]-=major[1][4]*scalar1+major[1][5]*scalar2;
    major[2][6]-=major[2][4]*scalar1+major[2][5]*scalar2;
    scalar1=major[0][7];
    major[1][7]/=scalar1;
    major[2][7]/=scalar1;
    scalar1=major[0][0];major[1][0]-=scalar1*major[1][7];major[2][0]-=scalar1*major[2][7];
    scalar1=major[0][1];major[1][1]-=scalar1*major[1][7];major[2][1]-=scalar1*major[2][7];
    scalar1=major[0][2];major[1][2]-=scalar1*major[1][7];major[2][2]-=scalar1*major[2][7];
    scalar1=major[0][3];major[1][3]-=scalar1*major[1][7];major[2][3]-=scalar1*major[2][7];
    scalar1=major[0][4];major[1][4]-=scalar1*major[1][7];major[2][4]-=scalar1*major[2][7];
    scalar1=major[0][5];major[1][5]-=scalar1*major[1][7];major[2][5]-=scalar1*major[2][7];
    scalar1=major[0][6];major[1][6]-=scalar1*major[1][7];major[2][6]-=scalar1*major[2][7];
    scalar1=major[1][3];
    major[2][3]/=scalar1;
    scalar1=major[1][0];major[2][0]-=scalar1*major[2][3];
    scalar1=major[1][1];major[2][1]-=scalar1*major[2][3];
    scalar1=major[1][2];major[2][2]-=scalar1*major[2][3];
    scalar1=major[1][4];major[2][4]-=scalar1*major[2][3];
    scalar1=major[1][5];major[2][5]-=scalar1*major[2][3];
    scalar1=major[1][6];major[2][6]-=scalar1*major[2][3];
    scalar1=major[1][7];major[2][7]-=scalar1*major[2][3];
    H[0]=major[2][0];
    H[1]=major[2][1];
    H[2]=major[2][2];
    H[3]=major[2][4];
    H[4]=major[2][5];
    H[5]=major[2][6];
    H[6]=major[2][7];
    H[7]=major[2][3];
    H[8]=1.0;
}
static void   sacCalcJacobianErrors(const float* H,
                                           const float* src,
                                           const float* dst,
                                           const char*  inl,
                                           unsigned     N,
                                           float     (* JtJ)[8],
                                           float*       Jte,
                                           float*       Sp){
    unsigned i;
    float    S;
    if(JtJ){memset(JtJ, 0, 8*8*sizeof(float));}
    if(Jte){memset(Jte, 0, 8*1*sizeof(float));}
    S = 0.0f;
    for(i=0;i<N;i++){
        if(!inl[i]){
            continue;
        }
        float x       = src[2*i+0];
        float y       = src[2*i+1];
        float X       = dst[2*i+0];
        float Y       = dst[2*i+1];
        float W       = (H[6]*x + H[7]*y + 1.0f);
        float iW      = fabs(W) > FLT_EPSILON ? 1.0f/W : 0;
        float reprojX = (H[0]*x + H[1]*y + H[2]) * iW;
        float reprojY = (H[3]*x + H[4]*y + H[5]) * iW;
        float eX      = reprojX - X;
        float eY      = reprojY - Y;
        float e       = eX*eX + eY*eY;
        S            += e;
        if(JtJ || Jte){
            float dxh11 = x          * iW;
            float dxh12 = y          * iW;
            float dxh13 =              iW;
            float dxh31 = -reprojX*x * iW;
            float dxh32 = -reprojX*y * iW;
            float dyh21 = x          * iW;
            float dyh22 = y          * iW;
            float dyh23 =              iW;
            float dyh31 = -reprojY*x * iW;
            float dyh32 = -reprojY*y * iW;
            if(Jte){
                Jte[0]    += eX   *dxh11              ;
                Jte[1]    += eX   *dxh12              ;
                Jte[2]    += eX   *dxh13              ;
                Jte[3]    +=               eY   *dyh21;
                Jte[4]    +=               eY   *dyh22;
                Jte[5]    +=               eY   *dyh23;
                Jte[6]    += eX   *dxh31 + eY   *dyh31;
                Jte[7]    += eX   *dxh32 + eY   *dyh32;
            }
            if(JtJ){
                JtJ[0][0] += dxh11*dxh11              ;
                JtJ[1][0] += dxh11*dxh12              ;
                JtJ[1][1] += dxh12*dxh12              ;
                JtJ[2][0] += dxh11*dxh13              ;
                JtJ[2][1] += dxh12*dxh13              ;
                JtJ[2][2] += dxh13*dxh13              ;
                JtJ[3][3] +=               dyh21*dyh21;
                JtJ[4][3] +=               dyh21*dyh22;
                JtJ[4][4] +=               dyh22*dyh22;
                JtJ[5][3] +=               dyh21*dyh23;
                JtJ[5][4] +=               dyh22*dyh23;
                JtJ[5][5] +=               dyh23*dyh23;
                JtJ[6][0] += dxh11*dxh31              ;
                JtJ[6][1] += dxh12*dxh31              ;
                JtJ[6][2] += dxh13*dxh31              ;
                JtJ[6][3] +=               dyh21*dyh31;
                JtJ[6][4] +=               dyh22*dyh31;
                JtJ[6][5] +=               dyh23*dyh31;
                JtJ[6][6] += dxh31*dxh31 + dyh31*dyh31;
                JtJ[7][0] += dxh11*dxh32              ;
                JtJ[7][1] += dxh12*dxh32              ;
                JtJ[7][2] += dxh13*dxh32              ;
                JtJ[7][3] +=               dyh21*dyh32;
                JtJ[7][4] +=               dyh22*dyh32;
                JtJ[7][5] +=               dyh23*dyh32;
                JtJ[7][6] += dxh31*dxh32 + dyh31*dyh32;
                JtJ[7][7] += dxh32*dxh32 + dyh32*dyh32;
            }
        }
    }
    if(Sp){*Sp = S;}
}
static float  sacLMGain(const float*  dH,
                               const float*  Jte,
                               const float   S,
                               const float   newS,
                               const float   lambda){
    float dS = S-newS;
    float dL = 0;
    int i;
    for(i=0;i<8;i++){
        dL += dH[i]*dH[i];
    }
    dL *= lambda;
    for(i=0;i<8;i++){
        dL += dH[i]*Jte[i];
    }
    dL *= 0.5;
    return fabs(dL) < FLT_EPSILON ? dS : dS / dL;
}
static int    sacChol8x8Damped(float (*A)[8],
                                      float         lambda,
                                      float       (*L)[8]){
    const int N = 8;
    int i, j, k;
    float  lambdap1 = lambda + 1.0f;
    float  x;
    for(i=0;i<N;i++){
        for(j=0;j<i;j++){
            x = A[i][j];
            for(k=0;k<j;k++){
                x -= L[i][k] * L[j][k];
            }
            L[i][j] = x / L[j][j];
        }
        {j = i;
            x = A[j][j] * lambdap1;
            for(k=0;k<j;k++){
                x -= L[j][k] * L[j][k];
            }
            if(x<0){
                return 0;
            }
            L[j][j] = sqrtf(x);
        }
    }
    return 1;
}
static void   sacTRInv8x8(float (*L)[8],
                                 float       (*M)[8]){
    float s[2][2], t[2][2];
    float u[4][4], v[4][4];
    M[0][0] = 1.0f/L[0][0];
    M[1][1] = 1.0f/L[1][1];
    M[2][2] = 1.0f/L[2][2];
    M[3][3] = 1.0f/L[3][3];
    M[4][4] = 1.0f/L[4][4];
    M[5][5] = 1.0f/L[5][5];
    M[6][6] = 1.0f/L[6][6];
    M[7][7] = 1.0f/L[7][7];
    M[1][0] = -M[1][1]*L[1][0]*M[0][0];
    M[3][2] = -M[3][3]*L[3][2]*M[2][2];
    M[5][4] = -M[5][5]*L[5][4]*M[4][4];
    M[7][6] = -M[7][7]*L[7][6]*M[6][6];
    s[0][0] = M[2][2]*L[2][0];
    s[0][1] = M[2][2]*L[2][1];
    s[1][0] = M[3][2]*L[2][0]+M[3][3]*L[3][0];
    s[1][1] = M[3][2]*L[2][1]+M[3][3]*L[3][1];
    t[0][0] = s[0][0]*M[0][0]+s[0][1]*M[1][0];
    t[0][1] =                 s[0][1]*M[1][1];
    t[1][0] = s[1][0]*M[0][0]+s[1][1]*M[1][0];
    t[1][1] =                 s[1][1]*M[1][1];
    M[2][0] = -t[0][0];
    M[2][1] = -t[0][1];
    M[3][0] = -t[1][0];
    M[3][1] = -t[1][1];
    s[0][0] = M[6][6]*L[6][4];
    s[0][1] = M[6][6]*L[6][5];
    s[1][0] = M[7][6]*L[6][4]+M[7][7]*L[7][4];
    s[1][1] = M[7][6]*L[6][5]+M[7][7]*L[7][5];
    t[0][0] = s[0][0]*M[4][4]+s[0][1]*M[5][4];
    t[0][1] =                 s[0][1]*M[5][5];
    t[1][0] = s[1][0]*M[4][4]+s[1][1]*M[5][4];
    t[1][1] =                 s[1][1]*M[5][5];
    M[6][4] = -t[0][0];
    M[6][5] = -t[0][1];
    M[7][4] = -t[1][0];
    M[7][5] = -t[1][1];
    u[0][0] = M[4][4]*L[4][0];
    u[0][1] = M[4][4]*L[4][1];
    u[0][2] = M[4][4]*L[4][2];
    u[0][3] = M[4][4]*L[4][3];
    u[1][0] = M[5][4]*L[4][0]+M[5][5]*L[5][0];
    u[1][1] = M[5][4]*L[4][1]+M[5][5]*L[5][1];
    u[1][2] = M[5][4]*L[4][2]+M[5][5]*L[5][2];
    u[1][3] = M[5][4]*L[4][3]+M[5][5]*L[5][3];
    u[2][0] = M[6][4]*L[4][0]+M[6][5]*L[5][0]+M[6][6]*L[6][0];
    u[2][1] = M[6][4]*L[4][1]+M[6][5]*L[5][1]+M[6][6]*L[6][1];
    u[2][2] = M[6][4]*L[4][2]+M[6][5]*L[5][2]+M[6][6]*L[6][2];
    u[2][3] = M[6][4]*L[4][3]+M[6][5]*L[5][3]+M[6][6]*L[6][3];
    u[3][0] = M[7][4]*L[4][0]+M[7][5]*L[5][0]+M[7][6]*L[6][0]+M[7][7]*L[7][0];
    u[3][1] = M[7][4]*L[4][1]+M[7][5]*L[5][1]+M[7][6]*L[6][1]+M[7][7]*L[7][1];
    u[3][2] = M[7][4]*L[4][2]+M[7][5]*L[5][2]+M[7][6]*L[6][2]+M[7][7]*L[7][2];
    u[3][3] = M[7][4]*L[4][3]+M[7][5]*L[5][3]+M[7][6]*L[6][3]+M[7][7]*L[7][3];
    v[0][0] = u[0][0]*M[0][0]+u[0][1]*M[1][0]+u[0][2]*M[2][0]+u[0][3]*M[3][0];
    v[0][1] =                 u[0][1]*M[1][1]+u[0][2]*M[2][1]+u[0][3]*M[3][1];
    v[0][2] =                                 u[0][2]*M[2][2]+u[0][3]*M[3][2];
    v[0][3] =                                                 u[0][3]*M[3][3];
    v[1][0] = u[1][0]*M[0][0]+u[1][1]*M[1][0]+u[1][2]*M[2][0]+u[1][3]*M[3][0];
    v[1][1] =                 u[1][1]*M[1][1]+u[1][2]*M[2][1]+u[1][3]*M[3][1];
    v[1][2] =                                 u[1][2]*M[2][2]+u[1][3]*M[3][2];
    v[1][3] =                                                 u[1][3]*M[3][3];
    v[2][0] = u[2][0]*M[0][0]+u[2][1]*M[1][0]+u[2][2]*M[2][0]+u[2][3]*M[3][0];
    v[2][1] =                 u[2][1]*M[1][1]+u[2][2]*M[2][1]+u[2][3]*M[3][1];
    v[2][2] =                                 u[2][2]*M[2][2]+u[2][3]*M[3][2];
    v[2][3] =                                                 u[2][3]*M[3][3];
    v[3][0] = u[3][0]*M[0][0]+u[3][1]*M[1][0]+u[3][2]*M[2][0]+u[3][3]*M[3][0];
    v[3][1] =                 u[3][1]*M[1][1]+u[3][2]*M[2][1]+u[3][3]*M[3][1];
    v[3][2] =                                 u[3][2]*M[2][2]+u[3][3]*M[3][2];
    v[3][3] =                                                 u[3][3]*M[3][3];
    M[4][0] = -v[0][0];
    M[4][1] = -v[0][1];
    M[4][2] = -v[0][2];
    M[4][3] = -v[0][3];
    M[5][0] = -v[1][0];
    M[5][1] = -v[1][1];
    M[5][2] = -v[1][2];
    M[5][3] = -v[1][3];
    M[6][0] = -v[2][0];
    M[6][1] = -v[2][1];
    M[6][2] = -v[2][2];
    M[6][3] = -v[2][3];
    M[7][0] = -v[3][0];
    M[7][1] = -v[3][1];
    M[7][2] = -v[3][2];
    M[7][3] = -v[3][3];
}
static void   sacTRISolve8x8(float (*L)[8],
                                    const float*  Jte,
                                    float*        dH){
    float t[8];
    t[0]  = L[0][0]*Jte[0];
    t[1]  = L[1][0]*Jte[0]+L[1][1]*Jte[1];
    t[2]  = L[2][0]*Jte[0]+L[2][1]*Jte[1]+L[2][2]*Jte[2];
    t[3]  = L[3][0]*Jte[0]+L[3][1]*Jte[1]+L[3][2]*Jte[2]+L[3][3]*Jte[3];
    t[4]  = L[4][0]*Jte[0]+L[4][1]*Jte[1]+L[4][2]*Jte[2]+L[4][3]*Jte[3]+L[4][4]*Jte[4];
    t[5]  = L[5][0]*Jte[0]+L[5][1]*Jte[1]+L[5][2]*Jte[2]+L[5][3]*Jte[3]+L[5][4]*Jte[4]+L[5][5]*Jte[5];
    t[6]  = L[6][0]*Jte[0]+L[6][1]*Jte[1]+L[6][2]*Jte[2]+L[6][3]*Jte[3]+L[6][4]*Jte[4]+L[6][5]*Jte[5]+L[6][6]*Jte[6];
    t[7]  = L[7][0]*Jte[0]+L[7][1]*Jte[1]+L[7][2]*Jte[2]+L[7][3]*Jte[3]+L[7][4]*Jte[4]+L[7][5]*Jte[5]+L[7][6]*Jte[6]+L[7][7]*Jte[7];
    dH[0] = L[0][0]*t[0]+L[1][0]*t[1]+L[2][0]*t[2]+L[3][0]*t[3]+L[4][0]*t[4]+L[5][0]*t[5]+L[6][0]*t[6]+L[7][0]*t[7];
    dH[1] =              L[1][1]*t[1]+L[2][1]*t[2]+L[3][1]*t[3]+L[4][1]*t[4]+L[5][1]*t[5]+L[6][1]*t[6]+L[7][1]*t[7];
    dH[2] =                           L[2][2]*t[2]+L[3][2]*t[3]+L[4][2]*t[4]+L[5][2]*t[5]+L[6][2]*t[6]+L[7][2]*t[7];
    dH[3] =                                        L[3][3]*t[3]+L[4][3]*t[4]+L[5][3]*t[5]+L[6][3]*t[6]+L[7][3]*t[7];
    dH[4] =                                                     L[4][4]*t[4]+L[5][4]*t[5]+L[6][4]*t[6]+L[7][4]*t[7];
    dH[5] =                                                                  L[5][5]*t[5]+L[6][5]*t[6]+L[7][5]*t[7];
    dH[6] =                                                                               L[6][6]*t[6]+L[7][6]*t[7];
    dH[7] =                                                                                            L[7][7]*t[7];
}
static void   sacSub8x1(float* Hout, const float* H, const float* dH){
    Hout[0] = H[0] - dH[0];
    Hout[1] = H[1] - dH[1];
    Hout[2] = H[2] - dH[2];
    Hout[3] = H[3] - dH[3];
    Hout[4] = H[4] - dH[4];
    Hout[5] = H[5] - dH[5];
    Hout[6] = H[6] - dH[6];
    Hout[7] = H[7] - dH[7];
}
static int    PROSACPhaseEndReached(R *r){
    return r->ctrl.i >= r->ctrl.phEndI && r->ctrl.phNum < r->ctrl.phMax;
}
static void   PROSACGoToNextPhase(R *r){
    double next;
    r->ctrl.phNum++;
    next = (r->ctrl.phEndFpI * r->ctrl.phNum)/(r->ctrl.phNum - SMPL_SIZE);
    r->ctrl.phEndI  += up(next - r->ctrl.phEndFpI);
    r->ctrl.phEndFpI = next;
}
static void   rndSmpl(R *r, unsigned  sampleSize,
                                     unsigned* currentSample,
                                     unsigned  dataSetSize){
    if(sampleSize*2>dataSetSize){
        unsigned i=0,j=0;
        for(i=0;i<sampleSize;j++){
            double U=fastRandom(r);
            if((dataSetSize-j)*U < (sampleSize-i)){
                currentSample[i++]=j;
            }
        }
    }else{
        unsigned i, j;
        for(i=0;i<sampleSize;i++){
            int inList;
            do{
                currentSample[i] = (unsigned)(dataSetSize*fastRandom(r));
                inList=0;
                for(j=0;j<i;j++){
                    if(currentSample[i] == currentSample[j]){
                        inList=1;
                        break;
                    }
                }
            }while(inList);
        }
    }
}
static void   getPROSACSample(R *r){
    if(r->ctrl.i > r->ctrl.phEndI){
        rndSmpl(r, 4, r->ctrl.smpl, r->ctrl.phNum);
    }else{
        rndSmpl(r, 3, r->ctrl.smpl, r->ctrl.phNum-1);
        r->ctrl.smpl[3] = r->ctrl.phNum-1;
    }
}
static int    isSampleDegenerate(R *r){
    unsigned i0 = r->ctrl.smpl[0], i1 = r->ctrl.smpl[1], i2 = r->ctrl.smpl[2], i3 = r->ctrl.smpl[3];
    typedef struct{float x,y;} MyPt2f;
    MyPt2f* pkdPts = (MyPt2f*)r->curr.pkdPts, *src = (MyPt2f*)r->arg.src, *dst = (MyPt2f*)r->arg.dst;
    pkdPts[0] = src[i0];
    pkdPts[1] = src[i1];
    pkdPts[2] = src[i2];
    pkdPts[3] = src[i3];
    pkdPts[4] = dst[i0];
    pkdPts[5] = dst[i1];
    pkdPts[6] = dst[i2];
    pkdPts[7] = dst[i3];
    if(pkdPts[0].x == pkdPts[1].x || pkdPts[1].x == pkdPts[2].x ||
       pkdPts[2].x == pkdPts[3].x || pkdPts[0].x == pkdPts[2].x ||
       pkdPts[1].x == pkdPts[3].x || pkdPts[0].x == pkdPts[3].x ||
       pkdPts[0].y == pkdPts[1].y || pkdPts[1].y == pkdPts[2].y ||
       pkdPts[2].y == pkdPts[3].y || pkdPts[0].y == pkdPts[2].y ||
       pkdPts[1].y == pkdPts[3].y || pkdPts[0].y == pkdPts[3].y){
        return 1;
    }
    float cross0s0 = pkdPts[0].y-pkdPts[1].y;
    float cross0s1 = pkdPts[1].x-pkdPts[0].x;
    float cross0s2 = pkdPts[0].x*pkdPts[1].y-pkdPts[0].y*pkdPts[1].x;
    float dots0    = cross0s0*pkdPts[2].x + cross0s1*pkdPts[2].y + cross0s2;
    float cross0d0 = pkdPts[4].y-pkdPts[5].y;
    float cross0d1 = pkdPts[5].x-pkdPts[4].x;
    float cross0d2 = pkdPts[4].x*pkdPts[5].y-pkdPts[4].y*pkdPts[5].x;
    float dotd0    = cross0d0*pkdPts[6].x + cross0d1*pkdPts[6].y + cross0d2;
    if((whole(dots0)^whole(dotd0)) < 0){
        return 1;
    }
    float cross1s0 = cross0s0;
    float cross1s1 = cross0s1;
    float cross1s2 = cross0s2;
    float dots1    = cross1s0*pkdPts[3].x + cross1s1*pkdPts[3].y + cross1s2;
    float cross1d0 = cross0d0;
    float cross1d1 = cross0d1;
    float cross1d2 = cross0d2;
    float dotd1    = cross1d0*pkdPts[7].x + cross1d1*pkdPts[7].y + cross1d2;
    if((whole(dots1)^whole(dotd1)) < 0){
        return 1;
    }
    float cross2s0 = pkdPts[2].y-pkdPts[3].y;
    float cross2s1 = pkdPts[3].x-pkdPts[2].x;
    float cross2s2 = pkdPts[2].x*pkdPts[3].y-pkdPts[2].y*pkdPts[3].x;
    float dots2    = cross2s0*pkdPts[0].x + cross2s1*pkdPts[0].y + cross2s2;
    float cross2d0 = pkdPts[6].y-pkdPts[7].y;
    float cross2d1 = pkdPts[7].x-pkdPts[6].x;
    float cross2d2 = pkdPts[6].x*pkdPts[7].y-pkdPts[6].y*pkdPts[7].x;
    float dotd2    = cross2d0*pkdPts[4].x + cross2d1*pkdPts[4].y + cross2d2;
    if((whole(dots2)^whole(dotd2)) < 0){
        return 1;
    }
    float cross3s0 = cross2s0;
    float cross3s1 = cross2s1;
    float cross3s2 = cross2s2;
    float dots3    = cross3s0*pkdPts[1].x + cross3s1*pkdPts[1].y + cross3s2;
    float cross3d0 = cross2d0;
    float cross3d1 = cross2d1;
    float cross3d2 = cross2d2;
    float dotd3    = cross3d0*pkdPts[5].x + cross3d1*pkdPts[5].y + cross3d2;
    if((whole(dots3)^whole(dotd3)) < 0){
        return 1;
    }
    return 0;
}
static void   generateModel(R *r){
    hFuncRefC(r->curr.pkdPts, r->curr.H);
}
static int    isModelDegenerate(R *r){
    int degenerate;
    float* H = r->curr.H;
    float f=H[0]+H[1]+H[2]+H[3]+H[4]+H[5]+H[6]+H[7];
    degenerate = f!=f;
    return degenerate;
}
static int    hypothesize(R *r){
    if(PROSACPhaseEndReached(r)){
        PROSACGoToNextPhase(r);
    }
    getPROSACSample(r);
    if(isSampleDegenerate(r)){
        return 0;
    }
    generateModel(r);
    if(isModelDegenerate(r)){
        return 0;
    }
    return 1;
}
static int    isBestModel(R *r){
    return r->curr.numInl > r->best.numInl;
}
static void   designSPRTTest(R *r){
    r->eval.A = sacDesignSPRTTest(r->eval.delta, r->eval.epsilon, r->eval.t_M, r->eval.m_S);
    r->eval.lambdaReject = ((1.0 - r->eval.delta) / (1.0 - r->eval.epsilon));
    r->eval.lambdaAccept = ((   r->eval.delta   ) / (    r->eval.epsilon  ));
}
static void   evaluateModelSPRT(R *r){
    unsigned i;
    unsigned isInlier;
    double   lambda  = 1.0;
    float    distSq  = r->arg.maxD*r->arg.maxD;
    const float* src = r->arg.src;
    const float* dst = r->arg.dst;
    char*    inl     = r->curr.inl;
    const float*   H = r->curr.H;
    r->ctrl.numModels++;
    r->curr.numInl   = 0;
    r->eval.Ntested  = 0;
    r->eval.good     = 1;
    for(i=0;i<r->arg.N && r->eval.good;i++){
        float x=src[i*2],y=src[i*2+1];
        float X=dst[i*2],Y=dst[i*2+1];
        float reprojX=H[0]*x+H[1]*y+H[2];
        float reprojY=H[3]*x+H[4]*y+H[5];
        float reprojZ=H[6]*x+H[7]*y+1.0f;
        reprojX/=reprojZ;
        reprojY/=reprojZ;
        reprojX-=X;
        reprojY-=Y;
        reprojX*=reprojX;
        reprojY*=reprojY;
        float reprojDist = reprojX+reprojY;
        isInlier   = reprojDist <= distSq;
        r->curr.numInl += isInlier;
        *inl++     = (char)isInlier;
        lambda *= isInlier ? r->eval.lambdaAccept : r->eval.lambdaReject;
        r->eval.good = lambda <= r->eval.A;
    }
    r->eval.Ntested       = i;
    r->eval.Ntestedtotal += i;
}
static void   updateSPRT(R *r){
    if(r->eval.good){
        if(isBestModel(r)){
            r->eval.epsilon = (double)r->curr.numInl/r->arg.N;
            designSPRTTest(r);
        }
    }else{
        double newDelta = (double)r->curr.numInl/r->eval.Ntested;
        if(newDelta > 0){
            double relChange = fabs(r->eval.delta - newDelta)/ r->eval.delta;
            if(relChange > MIN_DELTA_CHNG){
                r->eval.delta = newDelta;
                designSPRTTest(r);
            }
        }
    }
}
static int    isBestModelGoodEnough(R *r){
    return r->best.numInl >= r->arg.minInl;
}
static void   saveBestModel(R *r){
    float*   H      = r->curr.H;
    char*    inl    = r->curr.inl;
    unsigned numInl = r->curr.numInl;
    r->curr.H       = r->best.H;
    r->curr.inl     = r->best.inl;
    r->curr.numInl  = r->best.numInl;
    r->best.H       = H;
    r->best.inl     = inl;
    r->best.numInl  = numInl;
}
static void   nStarOptimize(R *r){
    unsigned min_sample_length = 10*2;
    unsigned best_n       = r->arg.N;
    unsigned test_n       = best_n;
    unsigned bestNumInl   = r->best.numInl;
    unsigned testNumInl   = bestNumInl;
    for(;test_n > min_sample_length && testNumInl;test_n--){
        if(testNumInl*best_n > bestNumInl*test_n){
            if(testNumInl < r->nr.tbl[test_n]){
                break;
            }
            best_n      = test_n;
            bestNumInl  = testNumInl;
        }
        testNumInl -= !!r->best.inl[test_n-1];
    }
    if(bestNumInl*r->ctrl.phMax > r->ctrl.phNumInl*best_n){
        r->ctrl.phMax    = best_n;
        r->ctrl.phNumInl = bestNumInl;
        r->arg.maxI      = sacCalcIterBound(r->arg.cfd,
                                         (double)r->ctrl.phNumInl/r->ctrl.phMax,
                                         SMPL_SIZE,
                                         r->arg.maxI);
    }
}
static void   updateBounds(R *r){
    r->arg.maxI = sacCalcIterBound(r->arg.cfd,
                                (double)r->best.numInl/r->arg.N,
                                SMPL_SIZE,
                                r->arg.maxI);
}
static void   outputZeroH(R *r){
    if(r->arg.finalH){
        memset(r->arg.finalH, 0, (9*sizeof(float)));
    }
    if(r->arg.inl){
        memset(r->arg.inl,    0, r->arg.N);
    }
}
static void   outputModel(R *r){
    if(isBestModelGoodEnough(r)){
        memcpy(r->arg.finalH, r->best.H, (9*sizeof(float)));
        if(r->arg.inl){
            memcpy(r->arg.inl, r->best.inl, r->arg.N);
        }
    }else{
        outputZeroH(r);
    }
}
static int    canRefine(R *r){
    return r->best.numInl > (unsigned)SMPL_SIZE;
}
static void   refine(R *r){
    int         i;
    float       S, newS;
    float       gain;
    float       L  = 100.0f;
    float dH[8], newH[8];
    sacCalcJacobianErrors(r->best.H, r->arg.src, r->arg.dst, r->best.inl, r->arg.N,
                          (float(*)[8])r->lm.JtJ, r->lm.Jte,  &S);
    for(i=0;i<MAXLEVMARQITERS;i++){
        while(!sacChol8x8Damped((float(*)[8])r->lm.JtJ, L, (float(*)[8])r->lm.tmp1)){
            L *= 2.0f;
        }
        sacTRInv8x8   ((float(*)[8])r->lm.tmp1, (float(*)[8])r->lm.tmp1);
        sacTRISolve8x8((float(*)[8])r->lm.tmp1, r->lm.Jte,  dH);
        sacSub8x1     (newH,       r->best.H,  dH);
        sacCalcJacobianErrors(newH, r->arg.src, r->arg.dst, r->best.inl, r->arg.N,
                              NULL, NULL, &newS);
        gain = sacLMGain(dH, r->lm.Jte, S, newS, L);
        if(gain < LM_GAIN_LO){
            L *= 8;
            if(L>1000.0f/FLT_EPSILON){
                break;
            }
        }else if(gain > LM_GAIN_HI){
            L *= 0.5;
        }
        if(gain > 0){
            S = newS;
            memcpy(r->best.H, newH, sizeof(newH));
            sacCalcJacobianErrors(r->best.H, r->arg.src, r->arg.dst, r->best.inl, r->arg.N,
                                  (float(*)[8])r->lm.JtJ, r->lm.Jte,  &S);
        }
    }
}
/* `room` holds MOC_CV_RHO_ROOM(n) bytes. The number of pairs that fit (H and mask filled), 0: no model, -1: `stop` said so */
int moc_cv_rho(const float *src, const float *dst, int n, double threshold, int max_iters, double confidence, void *room, double H[9], unsigned char *mask, int (*stop)(void)){
    float out[9]; R *r = calloc(1, sizeof *r); int found; if(!r) return 0;
    r->arg.src = src; r->arg.dst = dst; r->arg.inl = (char*)mask; r->arg.N = (unsigned)n; r->arg.maxD = (float)threshold; r->arg.maxI = r->arg.rConvg = (unsigned)max_iters; r->arg.cfd = confidence; r->arg.minInl = SMPL_SIZE; r->arg.beta = 0.35; r->arg.finalH = out;
    if(n < SMPL_SIZE || !(r->arg.maxD >= 0)){ free(r); return 0; }
    memset(room, 0, MOC_CV_RHO_ROOM(n)); r->nr.tbl = room; r->best.inl = (char*)(r->nr.tbl + n); r->curr.inl = r->best.inl + n; r->best.H = r->H[0]; r->curr.H = r->H[1]; sacInitNonRand(r->arg.beta, 0, (unsigned)n, r->nr.tbl);
    r->s[0] = ~(uint64_t)0; r->s[1] = 0; for(int i = 0; i < 20; i++) fastRandom(r);
    r->ctrl.phNum = SMPL_SIZE; r->ctrl.phEndI = 1; r->ctrl.phEndFpI = sacInitPEndFpI(r->arg.rConvg, r->arg.N, SMPL_SIZE); r->ctrl.phMax = r->arg.N;
    r->eval.good = 1; r->eval.t_M = SPRT_T_M; r->eval.m_S = SPRT_M_S; r->eval.epsilon = SPRT_EPSILON; r->eval.delta = SPRT_DELTA; designSPRTTest(r);
    for(r->ctrl.i = 0; r->ctrl.i < r->arg.maxI || r->ctrl.i < 100; r->ctrl.i++){
        if(!(r->ctrl.i & 1023) && stop()){ free(r); return -1; }
        if(!hypothesize(r)) continue;
        evaluateModelSPRT(r); updateSPRT(r);
        if(isBestModel(r)){ saveBestModel(r); updateBounds(r); nStarOptimize(r); }
    }
    if(canRefine(r)) refine(r);
    outputModel(r); found = isBestModelGoodEnough(r) ? (int)r->best.numInl : 0; for(int i = 0; i < 9; i++) H[i] = out[i]; for(int i = 0; i < n; i++) mask[i] = !!mask[i];
    free(r); return found;
}
