#include "z80.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
uint8_t M[65536],sp[16384];int bank;uint8_t pa,sel;int vol[3];double T;
static double lv[16];
#define N 400000
static float buf[N];double RATE=12517.0;double lastT;
void acc(){ // integrate current level from lastT to T
 double L=0;for(int i=0;i<3;i++)L+=lv[vol[i]&15]; double a=lastT/4e6*RATE,b=T/4e6*RATE; while(a<b&&(int)a<N){int k=(int)a;double e=k+1<b?k+1:b;buf[k]+=L*(e-a);a=e;} lastT=T;}
uint8_t rb(void*u,uint16_t a){return bank&&a>=0x4000&&a<0x8000?sp[a-0x4000]:M[a];}
void wb(void*u,uint16_t a,uint8_t v){M[a]=v;}
void out(z80*z,uint8_t lo,uint8_t v){uint8_t h=z->b;if((h&0xc0)==0x40&&(v>>6)==3)bank=(v&7)==4;if(!(h&8)){if((h&3)==0)pa=v;else if((h&3)==2){if((v>>6)==3)sel=pa&15;else if((v>>6)==2&&sel>=8&&sel<=10){acc();vol[sel-8]=pa;}}}}
uint8_t in(z80*z,uint8_t lo){return 0xff;}
int main(int ac,char**av){ // out entry a' d e
 FILE*f=fopen("snap.bin","rb");fread(M,1,65536,f);fclose(f);f=fopen("speech.bin","rb");fread(sp,1,16384,f);fclose(f);
 static const double L[16]={0,.0137,.0205,.0291,.0423,.0618,.0847,.1369,.1691,.2647,.3527,.4499,.5704,.6873,.8482,1};memcpy(lv,L,sizeof L);
 z80 c;z80_init(&c);c.read_byte=rb;c.write_byte=wb;c.port_in=in;c.port_out=out;c.sp=0x2f0;M[0x2f0]=0x34;M[0x2f1]=0x12;c.pc=strtol(av[2],0,16);c.a_=atoi(av[3]);c.d=strtol(av[4],0,16);c.e=strtol(av[5],0,16);
 long n=0;while(c.pc!=0x1234&&n++<30000000){unsigned long c0=c.cyc;z80_step(&c);int d=(c.cyc-c0+3)&~3;T+=d;} acc();
 int len=(int)(T/4e6*RATE);if(len>N)len=N;double mean=0,mx=0;for(int i=0;i<len;i++)mean+=buf[i];mean/=len;for(int i=0;i<len;i++){buf[i]-=mean;if(fabs(buf[i])>mx)mx=fabs(buf[i]);}
 f=fopen(av[1],"wb");for(int i=0;i<len;i++){int v=lrint(buf[i]/mx*(ac>6?atof(av[6]):100));fputc(v&255,f);}fclose(f);
 printf("%s len %d (%.2fs) mean %.3f max %.3f\n",av[1],len,T/4e6,mean,mx);}
