/* psgwav in.txt out.raw frames: registers per 1/50 s (16 numbers a line) -> 44.1 kHz mono s16. Plain YM2149 model, 8x oversampled steps */
#include <stdio.h>
#include <math.h>
#include <stdlib.h>
int main(int c,char**v){FILE*f=fopen(v[1],"r"),*o=fopen(v[2],"wb");int R[16];double t[3]={0},n=0;int s[3]={0},nb=1;unsigned lf=1;double lp=0,hp=0,px=0,vt[16];
for(int i=0;i<16;i++)vt[i]=i?pow(2,-(15-i)/2.0):0;double acc=0;
while(1){for(int i=0;i<16;i++)if(fscanf(f,"%d",R+i)!=1)goto e;
 for(int k=0;k<882;k++){double sum=0;for(int q=0;q<6;q++){double st=125000.0*2/(44100*6.0);
  n+=st/2;int np=R[6]&31;if(!np)np=1;while(n>=np){n-=np;lf=(lf>>1)|(((lf^(lf>>3))&1)<<16);nb=lf&1;}
  for(int a=0;a<3;a++){int p=R[2*a]+256*(R[2*a+1]&15);if(!p)p=1;t[a]+=st;while(t[a]>=p){t[a]-=p;s[a]^=1;}
   int on=(s[a]|(R[7]>>a&1))&(nb|(R[7]>>(3+a)&1));if(on)sum+=vt[R[8+a]&15];}}
  sum/=18;lp+=(sum-lp)*.75;double y=lp-px+.9985*hp;px=lp;hp=y;int z=y*42000;if(z>32767)z=32767;if(z<-32768)z=-32768;short w=z;fwrite(&w,2,1,o);}}
e:fclose(o);}
