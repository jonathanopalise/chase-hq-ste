// tracing + reference harness. Starts from snapshot-able state; input is a function of FLIP count.
#include "z80.h"
#include <stdlib.h>
#include <string.h>
extern uint16_t cur; uint8_t M[65536]; static uint8_t blk[7][8192]; z80 c; 
typedef struct{uint32_t n; uint8_t op[4][4]; uint8_t nop; uint8_t par,afpar,spdata; uint16_t tg[256]; int ntg; uint8_t popret,oddret; uint8_t le; uint8_t spodd; uint32_t cyc;} I; static I in_[65536];
static uint8_t opw[65536]; // operand/opcode byte written by smc
static uint8_t isop[65536]; // byte belongs to executed instr
static uint8_t smc[65536]; 
uint16_t cur0;static uint8_t wr_after[65536];
static uint8_t rm[65536]; static uint16_t psite[65536]; // 1=ret mark 2=pushed
static int uf[65536]; int fnd(int x){while(uf[x]!=x)x=uf[x]=uf[uf[x]];return x;} static uint8_t uld[65536];
uint8_t keys[10]; uint8_t crtc[18],crs,aysel,ay[16],portA,portC,pal[17],pen; int flips; uint16_t cur; int go=0;
static int inpush=0,inpop=0;
void markle(int s){uld[fnd(s)]=1;}
uint8_t rb(void*u,uint16_t a){ return M[a];}
static uint16_t lastw[65536];
void wb(void*u,uint16_t a,uint8_t v){ lastw[a]=cur; if(go){ if(isop[a]&&M[a]!=v)smc[a]=1; wr_after[a]=1; if(!inpush){rm[a]=0;} } M[a]=v; }
FILE*aylog,*hashf;
void out(z80*z,uint8_t lo,uint8_t v){uint8_t hi=z->b;
 if((hi&0xc0)==0x40){ if((v>>6)==0)pen=v&16?16:v&15; else if((v>>6)==1)pal[pen]=v&31; else if((v>>6)==3&&(v&7))printf("BANK %02x at %04x flip %d\n",v,cur,flips);}
 if(!(hi&0x40)){if((hi&3)==0)crs=v&31;else if((hi&3)==1&&crs<18)crtc[crs]=v;}
 if(!(hi&8)){int p=hi&3; if(p==0)portA=v;else if(p==2){portC=v;if((v>>6)==3)aysel=portA&15;else if((v>>6)==2){ay[aysel]=portA;if(aylog)fprintf(aylog,"%d %04x r%d=%02x\n",flips,cur,aysel,portA);}}}
}
int vs; uint8_t in(z80*z,uint8_t lo){uint8_t hi=z->b;if(!(hi&8)){int p=hi&3;if(p==0){if(aysel==14){int r=portC&15;return r<10?~keys[r]:0xff;}return ay[aysel];}if(p==1){vs^=1;return 0x7e|vs;}}return 0xff;}
uint16_t w(uint16_t a){return M[a]|M[(uint16_t)(a+1)]<<8;}

static uint32_t rs=1; int rnd(){rs=rs*1103515245+12345;return(rs>>16)&0x7fff;}
int script=0,polls=0; FILE*keyrec;
void setk(int k,int d){if(d)keys[k/8]|=1<<(k%8);else keys[k/8]&=~(1<<(k%8));}
void input(){ int f=polls++; memset(keys,0,10); static int tg=180,lt=-1,st=0;
 if(script==0) return;
 if(script==8){ if(f%300>=20&&f%300<24)setk((f/300)&1?14:13,1); if(f%900>600&&f%900<604)setk(66,1); return;}
 if(script==9&&f<400){ if(f>50&&f<54)setk(66,1); static int seq[]={27,34,69,71,46,47,59,58,57,50}; if(f>70&&(f/6)%2)setk(seq[(f/12)%10],1); return;}
 if(!M[0x1647]&&f%50<3)setk(46,1); // start / continue
 int joy=script==3; int kL=joy?74:37,kR=joy?75:36,kA=joy?72:69,kB=joy?73:71,kG=joy?76:46;
 int x=M[0x17a0]|M[0x17a1]<<8; int t=f/60; if(t!=lt){lt=t;tg=(rnd()%4)?180:80+rnd()%320; st=rnd()%40;}
 if(x-tg>24)setk(kR,1); else if(x-tg<-24)setk(kL,1);
 if(st==1)setk(kB,1); else setk(kA,1);
 if(f%80<3)setk(kG,1); if(f%200>195)setk(47,1);
 if(script==4&&f%3000==2000)setk(27,1); if(script==4&&f%3000>2030&&f%3000<2034)setk(27,1);
 if(script==5&&f>2000&&f%4000<4)setk((f/4000)&1?64:65,1);
}
uint32_t hash(){uint32_t h=2166136261u;for(int i=0x300;i<65536;i++)h=(h^M[i])*16777619u;return h;}
void trace(int lim,const char*pre){ // run lim polls
 char p[256]; static uint64_t T; int bp=0,ap=0; static int parv[65536];
 for(int i=0;i<65536;i++)uf[i]=i;
 go=1;
 static int lastp=-1; static uint64_t lt;while(polls<lim){ if(polls!=lastp){lastp=polls;lt=T;} else if(T-lt>400000000ull){printf("STUCK pc %04x sp %04x poll %d stage %d\n",c.pc,c.sp,polls,M[0x164d]);{FILE*f=fopen("stuck.bin","wb");fwrite(M,1,65536,f);fclose(f);}break;} uint16_t pc=c.pc; cur=pc; uint8_t*o=M+pc; I*q=&in_[pc];
  if(pc==0x0f14){input(); if(keyrec)fwrite(keys,1,10,keyrec);}
  if(pc==0x0de0)flips++;
  if(pc==0x0dcd&&getenv("CKS")){static FILE*cf;if(!cf)cf=fopen(getenv("CKS"),"wb");uint8_t sv=M[0xf11];M[0xf11]=0;static const uint16_t SKP[]={0x1696,0x1697,0x1698,0x1699,0x169a,0x169b,0x169c,0x169d,0x169e,0x169f,0x16a0,0x16a1,0x16a2,0x16a3,0x16a4,0x16a5,0x16a6,0x16a9,0x16aa,0x16ab,0x16ac,0x16ad,0x16ae,0x16af,0x16b0,0x16b1,0x16b2,0x16b3,0x16b4,0x1789,0x178a,0x4a45,0x4a46,0x4a7b,0x4a9d,0x4abf,0x4004,0x4011,0x401b,0x4020,0x5213,0x5222,0x4d21,0x4d22,0x2636,0x2637,0x26ac,0x26ad,0x2644,0x2623,0x2624,0x276d,0x282d,0x283b,0x283c,0x283e,0x27f5,0x2838,0x2839,0x2846,0x2847,0x28b2,0x28b3,0x295e,0x295f,0x2a0f,0x2a10,0x2aed,0x2aee,0x250c,0x253c,0x31ea,0x31fa,0x3764,0x3789,0x378f,0x3792,0x4ed2,0x4ef4,0x4f16,0x4f38,0x4f5a};uint8_t sk[128];for(int i=0;i<sizeof SKP/2;i++){sk[i]=M[SKP[i]];M[SKP[i]]=0;}uint32_t h=0;static int nopf=-1,nola=-1;if(nola<0)nola=getenv("NOLANE")!=0;if(nopf<0)nopf=getenv("NOPF")!=0;for(int i=0x300;i<65536;i+=4){if(nopf&&i>=0x8000&&(i&0x7ff)<0x600)continue;if(nola&&(i>=0x7b30&&i<0x7cb0||i>=0x7d00&&i<0x7e00))continue;h+=(uint32_t)M[i]<<24|M[i+1]<<16|M[i+2]<<8|M[i+3];h=h<<1|h>>31;}M[0xf11]=sv;for(int i=0;i<sizeof SKP/2;i++)M[SKP[i]]=sk[i];uint8_t b[4]={h>>24,h>>16,h>>8,h};fwrite(b,1,4,cf);fflush(cf); if(getenv("DUMPFLIP")&&flips==atoi(getenv("DUMPFLIP"))){FILE*f=fopen(getenv("REFN")?getenv("REFN"):"ref.bin","wb");fwrite(M,1,65536,f);fwrite(lastw,2,65536,f);fclose(f);}}
  if(pc==0x0dcd&&hashf){uint32_t h=hash();fprintf(hashf,"%d %08x\n",polls,h); if(getenv("DUMPAT")&&polls==atoi(getenv("DUMPAT"))){FILE*f=fopen(getenv("REFN")?getenv("REFN"):"ref.bin","wb");fwrite(M,1,65536,f);fwrite(lastw,2,65536,f);fclose(f);}}
  if(pc==0x0c40&&M[0x164d]!=M[0x164e]){ printf("level %d at poll %d\n",M[0x164d],polls); }
  if(pc==0x0bed){ // 128K-style level fetch, emulated as a direct copy + screen clear equivalent
    int l=c.a; memcpy(M+0x59ab,blk[l],8192); c.pc=w(c.sp);c.sp+=2; continue; }
  if(pc==0x0b7e){ if(aylog)fprintf(aylog,"%d speech %02x\n",flips,c.a_); printf("speech %d poll %d\n",c.a_,polls); c.pc=w(c.sp);c.sp+=2; continue; }
  // record
  int k; for(k=0;k<q->nop;k++)if(!memcmp(q->op[k],o,4))break; if(k==q->nop){ if(q->nop<4){memcpy(q->op[q->nop++],o,4);} }
  int L=(o[0]==0xed||o[0]==0xcb)?2:1; 
  for(int i=0;i<4;i++)if(i<1)isop[(uint16_t)(pc+i)]=1; 
  q->n++; q->par|=1<<bp; q->afpar|=1<<ap; int sd=(c.sp>=0x0300||c.sp<0x200); q->spdata|=1<<sd; if(c.sp&1)q->spodd=1;
  uint8_t b=o[0],b1=o[1]; int kind=0; uint16_t sp0=c.sp;
  if((b&0xcf)==0xc5||(b==0xdd||b==0xfd)&&b1==0xe5)kind=1; // push
  else if((b&0xcf)==0xc1||(b==0xdd||b==0xfd)&&b1==0xe1||b==0xe3)kind=2;
  else if(b==0xcd||(b&0xc7)==0xc4||(b&0xc7)==0xc7)kind=3; else if(b==0xc9||(b&0xc7)==0xc0)kind=4;
  else if(b==0xe9||(b==0xdd||b==0xfd)&&b1==0xe9)kind=5;
  if(b==0xd9)bp^=1; if(b==8)ap^=1;
  if(kind==2){ if(rm[sp0]==1)q->popret=1; else if(rm[sp0]==2){ if(!sd)uf[fnd(psite[sp0])]=fnd(pc); else markle(pc);} else markle(pc);}
  inpush=(kind==1||kind==3); 
  uint32_t c0=c.cyc; z80_step(&c); uint32_t d=(c.cyc-c0+3)&~3; q->cyc+=d; T+=d; inpush=0;
  if(kind==1){rm[c.sp]=2;psite[c.sp]=pc;rm[(uint16_t)(c.sp+1)]=0;if(sd)markle(pc);}
  if(kind==3&&c.sp==(uint16_t)(sp0-2)){rm[c.sp]=1;}
  int tgt=-1; if(kind==5)tgt=c.pc; if(kind==4&&c.sp==(uint16_t)(sp0+2)&&rm[sp0]!=1){tgt=c.pc;q->oddret=1;}
  if(tgt>=0){int i;for(i=0;i<q->ntg;i++)if(q->tg[i]==tgt)break;if(i==q->ntg&&q->ntg<256)q->tg[q->ntg++]=tgt;}
 }
 printf("T per flip %.0f NOPs, flips %d polls %d sp %04x\n",T/4.0/flips,flips,polls,c.sp);
}
int main(int ac,char**av){ // snap.bin outprefix script polls
 FILE*f=fopen(av[1],"rb");fread(M,1,65536,f);fclose(f); f=fopen("levels.bin","rb"); if(f){fread(blk[1],1,8192*6,f);fclose(f);} 
 z80_init(&c);c.read_byte=rb;c.write_byte=wb;c.port_in=in;c.port_out=out; c.pc=0x300;c.sp=0x300; script=atoi(av[3]); if(ac>5)rs=atoi(av[5]);
 if(getenv("CHEAT")){M[0x1077]=0;M[0x1078]=0;M[0x1079]=0;M[0x2022]=0;M[0x11b9]=0x36;M[0x11ba]=0x30;} if(getenv("TURBO"))M[0x3820]=0; if(getenv("ONEHIT")){static uint8_t z[]={0x3e,5,0x32,0x67,0x17,0xc3,0x66,0x11};memcpy(M+0x3c8c,z,8);} 
 M[0x35f]=0xcd;M[0xb7a]=0xc9; if(getenv("STAGE")){int s=atoi(getenv("STAGE"));M[0x335]=s;uint8_t z[]={0x3e,s,0x77,0x3e,2,0xc9};memcpy(M+0x40,z,6);M[0x313]=0xcd;M[0x314]=0x40;M[0x315]=0;}
 char p[300]; if(getenv("KEYS"))keyrec=fopen(getenv("KEYS"),"wb"); if(getenv("HASH"))hashf=fopen(getenv("HASH"),"w"); if(getenv("AYLOG"))aylog=fopen(getenv("AYLOG"),"w");
 if(getenv("INITRAM")){f=fopen(getenv("INITRAM"),"wb");fwrite(M,1,65536,f);fclose(f);}
 trace(atoi(av[4]),av[2]); if(keyrec)fclose(keyrec); if(hashf)fclose(hashf);
 snprintf(p,300,"%s.tr",av[2]);f=fopen(p,"w"); // text output
 for(int a=0;a<65536;a++){I*q=&in_[a]; if(!q->n)continue; fprintf(f,"%04x n%u c%u par%d af%d sd%d odd%d pr%d or%d le%d op",a,q->n,q->cyc,q->par,q->afpar,q->spdata,q->spodd,q->popret,q->oddret,uld[fnd(a)]); for(int k=0;k<q->nop;k++)fprintf(f,"%s%02x%02x%02x%02x",k?",":":",q->op[k][0],q->op[k][1],q->op[k][2],q->op[k][3]); fprintf(f," tg"); for(int k=0;k<q->ntg;k++)fprintf(f,"%s%04x",k?",":":",q->tg[k]); fprintf(f,"\n");}
 fclose(f); snprintf(p,300,"%s.wr",av[2]);f=fopen(p,"wb");fwrite(wr_after,1,65536,f);fclose(f); snprintf(p,300,"%s.ram",av[2]);f=fopen(p,"wb");fwrite(M,1,65536,f);fclose(f);
 return 0;}
