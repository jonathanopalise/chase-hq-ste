// headless CPC harness. usage: cpc <dir> <out> <mode 64|128> frames script
#include "z80.h"
#include <stdlib.h>
#include <string.h>
uint8_t ram[8][16384]; int bankcfg=0; z80 c;
static const int cfgs[8][4]={{0,1,2,3},{0,1,2,7},{4,5,6,7},{0,3,2,7},{0,4,2,3},{0,5,2,3},{0,6,2,3},{0,7,2,3}};
#define P(a) ram[cfgs[bankcfg][(a)>>14]][(a)&0x3fff]
uint8_t rb(void*u,uint16_t a){return P(a);}
static uint32_t wrpc[65536]; uint32_t execnt[65536]; uint64_t cyccnt[65536];
int gamemode=0; uint16_t curpc;
void wb(void*u,uint16_t a,uint8_t v){P(a)=v; if(gamemode){wrpc[a]=curpc; if(execnt[a]) wrpc[a]|=0x10000;}}
uint8_t pal[17],pen,mode; uint8_t crtc[18],crs; uint8_t ay[16],aysel,portA,portC,ctl; uint8_t keys[10];
uint64_t T; int ints; FILE*log_; int frame;
static uint8_t seenout[65536/8];
void out(z80*z,uint8_t lo,uint8_t v){
  uint8_t hi=z->b; if(0){} 
  uint16_t pt=hi<<8|lo;
  if((hi&0xc0)==0x40){ switch(v>>6){case 0:pen=v&0x10?16:v&15;break;case 1:pal[pen]=v&31;break;case 2:mode=v&3; if(v&16)ints=0;break;case 3:{int n=v&7;if(n!=bankcfg)fprintf(log_,"f%d bank %d pc %04x\n",frame,n,curpc);bankcfg=n;}}}
  if(!(hi&0x40)){ if((hi&3)==0)crs=v&31; else if((hi&3)==1&&crs<18){ if(crtc[crs]!=v)fprintf(log_,"f%d crtc%d=%02x pc %04x\n",frame,crs,v,curpc); crtc[crs]=v;} }
  if(!(hi&8)){ int p=hi&3; if(p==0)portA=v; else if(p==2){portC=v; if((v>>6)==3)aysel=portA&15; else if((v>>6)==2){ay[aysel]=portA;}} else if(p==3)ctl=v; }
}
int vsync;
uint8_t in(z80*z,uint8_t lo){ uint8_t hi=z->b; if(!(hi&8)){int p=hi&3; if(p==0){ if(aysel==14){int r=portC&15; return r<10?~keys[r]:0xff;} return ay[aysel];} if(p==1) return 0x7e|vsync; } return 0xff;}
static const uint8_t hw[32][3]={{1,1,1},{1,1,1},{0,2,1},{2,2,1},{0,0,1},{2,0,1},{0,1,1},{2,1,1},{2,0,1},{2,2,1},{2,2,0},{2,2,2},{2,0,0},{2,0,2},{2,1,0},{2,1,2},{0,0,1},{0,2,1},{0,2,0},{0,2,2},{0,0,0},{0,0,2},{0,1,0},{0,1,2},{1,0,1},{1,2,1},{1,2,0},{1,2,2},{1,0,0},{1,0,2},{1,1,0},{1,1,2}};
static uint8_t linepal[312][17],linemode[312];
void shot(const char*fn){ FILE*f=fopen(fn,"wb"); int W=crtc[1]*8,H=crtc[6]*(crtc[9]+1); if(W<8||H<8){W=640;H=200;} fprintf(f,"P6\n%d %d\n255\n",W,H);
 int ma=(crtc[12]<<8|crtc[13]); for(int y=0;y<H;y++){int row=y/(crtc[9]+1),ra=y%(crtc[9]+1); int m=ma+row*crtc[1]; int L=(y)%312;
  for(int x=0;x<W/8;x++){ int a=((m+x)&0x3000)<<2|ra<<11|((m+x)&0x3ff)<<1; for(int k=0;k<2;k++){uint8_t v=ram[(a>>14)&3][(a&0x3fff)|k];
   for(int p=0;p<4;p++){int col; uint8_t s; if(linemode[L]==1){s=v<<p; col=((s>>7)&1)|((s>>3)&1)<<1;} else if(linemode[L]==0){s=v<<(p/2); col=((s>>7)&1)|((s>>3)&1)<<1|((s>>5)&1)<<2|((s>>1)&1)<<3;} else {col=(v>>(7-2*p))&1;}
    const uint8_t*r=hw[linepal[L][col]]; for(int q=0;q<3;q++)fputc(r[q]*127+(r[q]==2),f);} }}}
 fclose(f);}
char*dir,*outp; uint8_t fbuf[65536];int flen,fload; 
int loadf(const char*n){char p[512];snprintf(p,512,"%s/%s",dir,n);FILE*f=fopen(p,"rb");if(!f)return 0;uint8_t h[128];fread(h,1,128,f);fload=h[21]|h[22]<<8;int l=h[24]|h[25]<<8;flen=fread(fbuf,1,l,f);fclose(f);return 1;}
static void ret(){c.pc=P(c.sp)|P((uint16_t)(c.sp+1))<<8;c.sp+=2;}
char kq[64];int kqi; int m128;
void fw(uint16_t a){ // firmware HLE before game takes over
 switch(a){
  case 0xbcce: break;
  case 0xbb18: {static const char q64[]="NNN11",q128[]="NNN12"; c.a=getenv("KQ")?getenv("KQ")[kqi++]:(m128?q128:q64)[kqi++]; c.cf=1; fprintf(log_,"key %c\n",c.a);} break;
  case 0xbb09: c.cf=1; break;
  case 0xbc77: {char n[20]={0};for(int i=0;i<c.b;i++)n[i]=P((uint16_t)((c.h<<8|c.l)+i))&127;for(int i=0;n[i];i++)if(n[i]==' '){n[i]=0;break;} int ok=loadf(n);fprintf(log_,"open '%s' %d load %04x len %04x\n",n,ok,fload,flen);c.cf=ok;c.zf=0;c.d=fload>>8;c.e=fload;c.b=flen>>8;c.c=flen;c.h=0xa0;c.l=0;}break;
  case 0xbc83: {uint16_t p=c.h<<8|c.l;for(int i=0;i<flen;i++)P((uint16_t)(p+i))=fbuf[i];c.cf=1;}break;
  case 0xbc7a: c.cf=1;break;
  case 0xbd19: break; case 0xbc0e: case 0xbc38: case 0xbc32: case 0xbb5a: break;
  default: fprintf(log_,"unhandled fw %04x ret %04x frame %d\n",a,P(c.sp)|P(c.sp+1)<<8,frame);}
 ret(); }
int traceon;
int main(int ac,char**av){ dir=av[1];outp=av[2];m128=atoi(av[3])==128;int nf=atoi(av[4]);char pth[600];
 snprintf(pth,600,"%s/log.txt",outp);log_=fopen(pth,"w");
 FILE*sc=ac>5?fopen(av[5],"r"):0; int sf=-1;char sop[16],sarg[64];
 #define NXT if(sc&&fscanf(sc,"%d %15s %63s",&sf,sop,sarg)!=3)sf=-1
 NXT;
 z80_init(&c);c.read_byte=rb;c.write_byte=wb;c.port_in=in;c.port_out=out;
 crtc[1]=40;crtc[6]=25;crtc[9]=7;crtc[12]=0x30;
 loadf("CHASEHQ");memcpy(&ram[0][0],"",0);for(int i=0;i<flen;i++)P(fload+i)=fbuf[i]; P(0xbe7d)=0;P(0xbe7e)=0xb0; P(0xbd37)=0xcf;P(0xbd38)=0xbd;P(0xbd39)=0x88; P(0x38)=0xfb;P(0x39)=0xc9;
 c.sp=0xbff8;c.pc=0x807d; int line=0; 
 while(frame<nf){
  uint64_t end=T+256; // one scanline 64us=256T
  if(line==0||1){} 
  while(T<end){ curpc=c.pc; if(!gamemode&&c.pc>=0xbb00&&c.pc<0xbe00&&!(c.pc==0xba79)){fw(c.pc);continue;} if(gamemode&&c.pc==0x0300&&getenv("SNAP")){fprintf(stderr,"snap sp %04x af%02x im%d crtc12 %02x\n",c.sp,c.a,c.interrupt_mode,crtc[12]);FILE*f=fopen(getenv("SNAP"),"wb");for(int i=0;i<65536;i++)fputc(P(i),f);fwrite(ram[4],1,65536,f);fwrite(pal,1,17,f);fclose(f);exit(0);} if(gamemode&&c.pc==0x0ca1){c.pc=0x0ca4;continue;} if(gamemode&&(c.pc==0xbc77||c.pc==0xbc83||c.pc==0xbc7a)&&(P(c.sp+1)>>1)==6){fw(c.pc);continue;} if(!gamemode&&c.pc==0x100){gamemode=1;fprintf(log_,"game start frame %d\n",frame);}
   uint32_t c0=c.cyc; int h0=c.halted; z80_step(&c); int d=(c.cyc-c0+3)&~3; if(!d)d=4; T+=d; if(getenv("TR")&&(gamemode||getenv("TA")))fprintf(stderr,"%04x sp%04x af%02x bc%02x%02x de%02x%02x hl%02x%02x\n",curpc,c.sp,c.a,c.b,c.c,c.d,c.e,c.h,c.l); if(gamemode){execnt[curpc]++;cyccnt[curpc]+=d;} }
  memcpy(linepal[line],pal,17);linemode[line]=mode;
  line++; if(line==312)line=0;
  // vsync at line 240-ish; interrupts each 52 lines
  vsync=(line>=246&&line<254);
  ints++; if(line==248){ints=0; z80_gen_int(&c,0xff);} else if(ints==52){ints=0;z80_gen_int(&c,0xff);}
  if(!c.iff1)c.int_pending=c.int_pending; 
  if(line==246){ frame++; if(getenv("WATCH")&&frame%atoi(getenv("WATCH"))==0){fprintf(log_,"w f%d x%02x%02x spd%02x%02x gear%02x stage%02x t%02x d%02x%02x st%02x fl%02x dead%02x 82:%02x 7f:%02x%02x 1e:%02x%02x\n",frame,ram[0][0x17a1],ram[0][0x17a0],ram[0][0x177f],ram[0][0x177e],ram[0][0x179f],ram[0][0x164d],ram[0][0x16a8],ram[0][0x16a7],ram[0][0x16a6],ram[0][0x1765],ram[0][0x1766],ram[0][0x179e],ram[0][0x0e89],ram[0][0x1781],ram[0][0x1780],ram[0][0x1787],ram[0][0x1786]);}
  if(getenv("AUTO")&&frame>1200){ int x=ram[0][0x17a0]|ram[0][0x17a1]<<8; int tgt=atoi(getenv("AUTO")); if(tgt>1000){static unsigned rs=1; if(frame%150==0){rs=rs*1103515245+12345;} tgt=100+((rs>>16)%300);} 
    int d=x-tgt; keys[4]&=~0x30; if(d>24)keys[4]|=0x10<<(getenv("INV")?1:0); else if(d<-24)keys[4]|=0x10<<(getenv("INV")?0:1); if(!getenv("NOACC"))keys[8]|=0x20; if(frame%1200<6)keys[5]|=0x80;else keys[5]&=~0x80; if(frame%400>=20&&frame%400<26)keys[5]|=0x40;else keys[5]&=~0x40; } while(sf>=0&&frame>=sf){ if(!strcmp(sop,"shot")){snprintf(pth,600,"%s/%s.ppm",outp,sarg);shot(pth);}
     else if(!strcmp(sop,"down")||!strcmp(sop,"up")){int k=atoi(sarg);if(sop[0]=='d')keys[k/8]|=1<<(k%8);else keys[k/8]&=~(1<<(k%8));}
     else if(!strcmp(sop,"dump")){snprintf(pth,600,"%s/%s.bin",outp,sarg);FILE*f=fopen(pth,"wb");fwrite(ram,1,131072,f);fclose(f);}
     else if(!strcmp(sop,"clr")){memset(execnt,0,sizeof execnt);memset(cyccnt,0,sizeof cyccnt);}
     else if(!strcmp(sop,"prof")){snprintf(pth,600,"%s/%s.prof",outp,sarg);FILE*f=fopen(pth,"w");for(int i=0;i<65536;i++)if(execnt[i]||wrpc[i]>>16)fprintf(f,"%04x %u %llu %x\n",i,execnt[i],(unsigned long long)cyccnt[i],wrpc[i]);fclose(f);}
     NXT; } }
 }
 fprintf(log_,"end pc %04x sp %04x im%d iff%d bank%d mode%d crtc",c.pc,c.sp,c.interrupt_mode,c.iff1,bankcfg,mode);for(int i=0;i<18;i++)fprintf(log_," %02x",crtc[i]);fprintf(log_,"\n");
}
