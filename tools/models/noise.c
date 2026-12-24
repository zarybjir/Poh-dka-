/* value noise fbm over a point list; compiled on demand by paint.py */
#include <math.h>
static inline float s(float f){return f*f*(3-2*f);}
void fbm(const float*p,long n,const float*fr,int oct,float gain,const float*vol,int stride,float*out){
  float tot=0,a=1; for(int o=0;o<oct;o++){tot+=a;a*=gain;}
  #pragma omp parallel for schedule(static) num_threads(2)
  for(long i=0;i<n;i++){ float r=0,amp=1,k=1; for(int o=0;o<oct;o++){ const float*v=vol+(long)o*stride; float x=p[3*i]*fr[0]*k,y=p[3*i+1]*fr[1]*k,z=p[3*i+2]*fr[2]*k;
    float fx=floorf(x),fy=floorf(y),fz=floorf(z); int a0=((int)fx)&63,b0=((int)fy)&63,c0=((int)fz)&63,a1=(a0+1)&63,b1=(b0+1)&63,c1=(c0+1)&63; float u=s(x-fx),w=s(y-fy),t=s(z-fz);
    #define V(A,B,C) v[((A)<<12)|((B)<<6)|(C)]
    float q0=V(a0,b0,c0)*(1-u)+V(a1,b0,c0)*u,q1=V(a0,b1,c0)*(1-u)+V(a1,b1,c0)*u,q2=V(a0,b0,c1)*(1-u)+V(a1,b0,c1)*u,q3=V(a0,b1,c1)*(1-u)+V(a1,b1,c1)*u;
    float e=q0*(1-w)+q1*w,h=q2*(1-w)+q3*w; r+=amp*(e*(1-t)+h*t); amp*=gain; k*=2; } out[i]=r/tot; } }
