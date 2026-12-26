from cfg0 import *
import copy
snap=bytearray(open('snap.bin','rb').read()[:65536])
A=lambda n:'%d(%%a5)'%(n-0x8000)
ALLG={'A','B','C_','D','E','H','L','C','Z','S','P'}
GP={'A','B','C','D','E','H','L','Z','S','P'}   # 'C' doubles as reg C / flag C (see _fix)
OV={}
def ov(a,asm,next=('ret',),use=(),de=(),**k):OV[a]=dict(asm=asm,next=list(next),use=set(use),**{'def':set(de)},**k)
ALLDEF=('A','B','D','E','H','L','C','Z','S','P')
ov(0x0bed,'''
.ifdef NAT
.ifndef NATS
	NCALL NSTAGE
.endif
.endif
	ext.w %d0
	subq.w #1,%d0
	lsl.w #8,%d0
	lsl.w #5,%d0
	move.l LEVPTR,%a0
	and.l #0xffff,%d0
	adda.l %d0,%a0
	lea 0x59ab-0x8000(%a5),%a1
	jbsr LEVCPY''',use={'A'},de=ALLDEF)
ov(0x0c52,'	jmp TRAP')
# English only: the language keys on the title screen and every choice between the two texts are gone
ov(0x06cd,'',next=(0x06e8,),de={'A','Z','S','P'})
for a,b in((0x0fff,0x139f),(0x117c,0x1185),(0x1e79,0x1e86),(0x3c5f,0x3c68)):ov(a,'',next=(b,),de={'A','Z','S','P'})
# setting off: always a caption, as on the 64K CPC, and none of the 128K one's speech (trace.c changes the original the same way)
# captions or samples: say.s
ov(0x035f,'	jbsr MUSST\n	move.w #L0362-ST,-(%sp)\n	jbra L1db4',next=(0x0362,0x1db4),use={'A','H','L'},nofall=1)
ov(0x0b79,'	jbsr SPTUP',use={"A'"},de=ALLDEF)
ov(0x1dd0,'	move.b %d0,0x17c1-0x8000(%a5)\n	jbsr SPMSG',use={'A','H','L'},de=ALLDEF)
ov(0x1dd4,'	jbsr SPTICK\n	jbeq L1dd3\n	move.b 0x17c1-0x8000(%a5),%d0',next=(0x1dd7,0x1dd3),de={'A'})
ov(0x3c5c,'	jbsr SPSEE\n	move.w #0x11de,{HL}',next=(0x3c5f,),de={'H','L'})
# the briefing: on the radio (radio.s)
ov(0x04f3,'	jbsr RADGO\n	moveq #0,%d0',next=(0x04f4,),de={'A'})
ov(0x033c,'	jbsr RADEND\n	move.w #23539,%d3',next=(0x033f,),de={'H','L'})
# both cars have stopped: the end of the pursuit's tune (mus.s)
ov(0x10f8,'	jbsr MUSOFF\n	moveq #0,%d0',next=(0x10f9,),de={'A','Z','S','P'})
ov(0x0f14,'	jbsr KEYSCAN',de=ALLDEF)
ov(0x0dcd,'	jbsr PRESENT',next=(0x0de2,),de={'A','B','Z','S','P'})
ov(0x0ef4,'''	moveq #7,%d4
	and.b %d0,%d4
	and.w #0xf8,%d0
	lsr.w #3,%d0
	lea 0x0f4b-0x8000(%a5),%a0
	btst %d4,(%a0,%d0.w)''',use={'A'},de={'A','Z','S','P'},flags=1)
for a,n in((0x09a3,1),(0x0a1a,2)):ov(a,'''	move.w {DE},(%%a6)
	moveq #%d,%%d0
	jbsr SFX'''%n,use={"D","E"},de=ALLDEF)
ov(0x0a9b,'''	move.w {DE},(%a6)
	moveq #3,%d0
	jbsr SFX''',use={'D','E'},de=ALLDEF)
ov(0x0a7a,'''	move.w {DE},(%a6)
	moveq #4,%d0
	jbsr SFX
	move.w {DE},(%a6)
	moveq #0,%d0
	move.b (%a6),%d0
	moveq #0,%d4
	move.b 1(%a6),%d4
	mulu %d0,%d4
	lea 0x37aa-0x8000(%a5),%a0
	jbra 2f
1:	move.b (%a0),%d0
	sub.b #0x8d,%d0
	move.b %d0,(%a0)
	addq.b #3,1(%a0)
	add.b 1(%a0),%d0
	ror.b #1,%d0
	move.b %d1,(%a6)
	move.b 2(%a0),%d1
	ror.b #1,%d1
	add.b %d1,%d0
	move.b (%a6),%d1
	move.b %d0,2(%a0)
2:	dbra %d4,1b''',use={'D','E'},de=ALLDEF)
# AY register dump 0ac3
ov(0x0ac3,'	jbsr AYDUMP',de=ALLDEF)
TOK={0x243e,0x246d,0x34b6,0x3c6e,0x26e1,0x2724}
ov(0x09a3,'''	move.w {DE},(%a6)
	move.b (%a6),%d4
	and.w #7,%d4
	lea 0x09bd-0x8000(%a5),%a0
	move.w #0x5c,%d0
1:	move.b (%a0),(%a6)
	move.w %d0,-(%sp)
	move.b (%a6),%d0
	rol.b %d4,%d0
	move.b %d0,(%a0)+
	move.w (%sp)+,%d0
	dbra %d0,1b
	move.w {DE},(%a6)
	moveq #1,%d0
	jbsr SFX''',use={'D','E'},de=ALLDEF)
ov(0x06b0,'	| ESC on the title screen no longer opens the key redefinition screen',next=(0x06c7,))
