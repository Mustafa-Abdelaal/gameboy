#include <math.h>
#include <stdint.h>
/* z-buffered textured triangles. P: screen xy + depth (smaller = nearer) per vertex. id: per-pixel mesh id */
void draw(const float*P,const float*UV,const float*N,const int32_t*T,int nt,const uint8_t*tex,int tw,int th,int cut,float sl,float sr,int W,int H,float*Z,uint8_t*C,uint8_t*ID,int id){
 for(int k=0;k<nt;k++){int a=T[3*k],b=T[3*k+1],c=T[3*k+2];
  float x0=P[3*a],y0=P[3*a+1],x1=P[3*b],y1=P[3*b+1],x2=P[3*c],y2=P[3*c+1];
  float d=(x1-x0)*(y2-y0)-(x2-x0)*(y1-y0); if(fabsf(d)<1e-9f)continue;
  int xa=(int)floorf(fminf(x0,fminf(x1,x2))),xb=(int)ceilf(fmaxf(x0,fmaxf(x1,x2))),ya=(int)floorf(fminf(y0,fminf(y1,y2))),yb=(int)ceilf(fmaxf(y0,fmaxf(y1,y2)));
  if(xa<0)xa=0;if(ya<0)ya=0;if(xb>W-1)xb=W-1;if(yb>H-1)yb=H-1;
  for(int y=ya;y<=yb;y++)for(int x=xa;x<=xb;x++){float px=x+.5f,py=y+.5f;
   float w1=((px-x0)*(y2-y0)-(x2-x0)*(py-y0))/d,w2=((x1-x0)*(py-y0)-(px-x0)*(y1-y0))/d,w0=1-w1-w2;
   if(w0<0||w1<0||w2<0)continue; float z=w0*P[3*a+2]+w1*P[3*b+2]+w2*P[3*c+2]; int i=y*W+x; if(z>=Z[i])continue;
   float u=w0*UV[2*a]+w1*UV[2*b]+w2*UV[2*c],v=w0*UV[2*a+1]+w1*UV[2*b+1]+w2*UV[2*c+1];
   u-=floorf(u);v-=floorf(v);int tx=(int)(u*tw),ty=(int)(v*th);if(tx>=tw)tx=tw-1;if(ty>=th)ty=th-1;const uint8_t*q=tex+4*(ty*tw+tx);
   if(cut&&q[3]<128&&(u<.5f?sr:sl)<.95f)continue;
   float nz=w0*N[a]+w1*N[b]+w2*N[c]; float s=nz>.25f?1.f:.86f;
   Z[i]=z;C[3*i]=q[0]*s;C[3*i+1]=q[1]*s;C[3*i+2]=q[2]*s;ID[i]=id;}}}
