WSP:	.long 0
OIX:	.long 0
WW:	.space 2
WDUM:	.space 2
WCEN:	.space 2
SMODE:	.space 2
PLOTC:	.space 2
DRAWN:	.space 2
WDRAW:	.space 2
OPOST:	.space 2
OSIDE:	.space 2
ODATA:	.space 2
OHAND:	.space 2
OX:	.space 2
OCARS:	.space 2
CSAVE:	.space 6
SKIND:	.space 2
SLINE:	.space 2
SIS:	.space 2
SNS:	.space 2
SPS:	.space 2
SIC:	.space 2
SNC:	.space 2
SPC:	.space 2
SCNT:	.space 2
	.balign 4
WS:	.space 2048
	.balign 4
HVARS:
CROWP:	.space 4
SKYF:	.space 2
TEXTN:	.space 2
TDONE:	.space 2
CKIND:	.space 2
CCOL:	.space 2
CLINE:	.space 2
CSTKN:	.space 2
CNEXT:	.space 2
CSTK:	.space 72
CPREV:	.space 72
CCUR:	.space 72
CCLR:	.space 72
	.balign 4
HSCO:	.space 4
HHIGH:	.space 4
HSTR:	.space 36
HSHN:	.space 36
HMSG:	.space 40
HLINE:	.space 40
HLSHN:	.space 40
HMSGL:	.space 2
HMSGT:	.space 2
HMSGD:	.space 2
HTURB:	.space 2
HDST:	.space 2
HTME:	.space 2
HSPE:	.space 2
HPTS:	.space 2
HQN0:	.space 6
HALL0:	.space 6
HQ0:	.space 160
HQ1:	.space 160
HQ2:	.space 160
HVEND:
TSD:	.space 288
.ifdef NAT
	.balign 4
NVARS:
NVEC:	.space 4
NSKYM:	.space 4
NPALC:	.space 4
NLSTC:	.space 4
NS_PW:	.space 2
NS_STR:	.space 2
NS_PL:	.space 2
NFND:	.space 2
NFTG:	.space 2
PTRY:	.space 2
NS_MA:	.space 4
NS_OR:	.space 4
NSCR:	.space 4
NBUF:	.space 4
NRL:	.space 4
NHP:	.space 4
NS_P:	.space 4
NS_BL:	.space 4
NFMEM:	.space 16
NS_TS:	.space 4
NS_TC:	.space 2
NS_T:	.space 2
NS_R:	.space 2
NS_PAD:	.space 2
NBNEW:	.space 4
NBPEND:	.space 4
NBCUR:	.space 4
NLEND:	.space 4
NLTOP:	.space 8
NLBLU:	.space 2
NLMET:	.space 2
NLMT0:	.space 2
NPAT:	.space 8
NDRV:	.space 2
NCLR:	.space 2
NCNT:	.space 2
NBGOK:	.space 2
NBGH:	.space 2
NBGS:	.space 2
NBGA:	.space 4
NBGX:	.space 8
NBX:	.space 2
NS_X:	.space 2
NS_B:	.space 2
NS_SRC:	.space 2
NS_W:	.space 2
NS_H:	.space 2
NS_C:	.space 2
NS_M:	.space 2
NCRB:	.space 2
NEM1:	.space 2
NEM3:	.space 2
NSKW:	.space 2
NFRAC:	.space 2
NDIM:	.space 2
NKW:	.space 2
a_L:	.space 2
a_R:	.space 2
a_S:	.space 2
NPALP:	.space 26
NHPAL:	.space 8
NRED:	.space 2
NTPM:	.space 2
NTPH:	.space 8
NTOP:	.space 2
NSKV:	.space 2
NFDUP:	.space 2
NCMH:	.space 2
NCMM:	.space 2
NCMO:	.space 8
NCMR:	.space 130
.ifndef CARN				| (test build without the drawing code)
CARN = 1
CARBYTES = 2
.endif
CARP:	.space 4*CARN
CARBUF:	.space CARBYTES
NHZN:	.space 2
LTTL:	.space 2
LCLK:	.space 2
LSTP:	.space 2
LVBL:	.space 2
LGTC:	.space 4
LGGC:	.space 4
LGRC:	.space 4
LCUR:	.space 70
LSTE:	.space 70
	.balign 4
NRMAX = 250
| buffer record: valid, sky colour, sky lines.w, first ground line.w, -, rectangles: count.w, then column, words, line, lines
NBUF0:	.space 8+2+NRMAX*4+2
NBUF1:	.space 8+2+NRMAX*4+2
NBUF2:	.space 8+2+NRMAX*4+2
	.balign 4
NVEND:
NKEY:	.space 512
NBND0:	.space 2100
NBND1:	.space 2100
NBND2:	.space 2100
NTB:	.space 1024
NTM:	.space 256
NHM:	.space 2880
NHC:	.space 11520
NHG:	.space 288
SBT:	.space 2048
| ---- from here to RLEND: borrowed by the radio at the start of a stage (radio.s)
NBG:	.space 48*552+16
NHASH:	.space 12288
RLT:	.space 280*32
RLB:	.space 31524
RLEND:
RADB = NBG				| its screen
RADX = RLEND-4096			| end of the file in memory; behind it the stack for TOS
NHEAP:	.space 12000
NHEND:
.endif
