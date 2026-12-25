from ovr import *
R=lambda n:'0x%x-0x8000(%%a5)'%n
def wd(ad,d):  # little endian word from RAM -> d
    return '	move.b %s,1(%%a6)\n	move.b %s,(%%a6)\n	move.w (%%a6),%s'%(R(ad),R(ad+1),d)
# ---------------------------------------------------------------- road scanlines
MAR='''
.ifdef NAT
.ifndef NATS
	tst.b NDRV
	bne.s 1f
	NCALL NBEGIN
1:
.endif
.endif
	movem.l %a2-%a3,28(%a6)
.ifdef NAT
.ifndef NATS
	jbra NSEG		| ordinary segments: all lines in one go; goes on at L4b68, or at MARST
.endif
.endif
MARST:	clr.b 26(%a6)
	move.b 8(%a6),%d0
	cmp.b #0x55,%d0
	beq.s 1f
	cmp.b #0xaa,%d0
	beq.s 1f
	subq.b #1,%d1		| unusual pattern byte: one line at a time
	move.b %d1,26(%a6)
	move.w #1,%d1
1:
	| colours for the two alternating phases
	moveq #0,%d0
	tst.b '''+R(0x4a51)+'''
	bne.s 2f
	move.b '''+R(0x4a5b)+''',(%a6)
	move.b (%a6),1(%a6)
	move.w (%a6),%d6
	move.b '''+R(0x4a5d)+''',(%a6)
	move.b (%a6),1(%a6)
	move.w (%a6),%d7
	move.w %d6,%d4
	move.b '''+R(0x4a62)+''',(%a6)
	move.b (%a6),1(%a6)
	move.w (%a6),%d5
	bra.s 1f
2:	move.b '''+R(0x4a67)+''',(%a6)
	move.b (%a6),1(%a6)
	move.w (%a6),%d7
	move.w %d7,%d5
	move.b '''+R(0x4a69)+''',(%a6)
	move.b (%a6),1(%a6)
	move.w (%a6),%d6
	move.b '''+R(0x4a6e)+''',(%a6)
	move.b (%a6),1(%a6)
	move.w (%a6),%d4
	move.b '''+R(0x49ff+1)+''',%d0
	not.b %d0
1:	move.w %d0,24(%a6)
	tst.b '''+R(0x4a73)+'''
	beq.s 1f
	move.w #0xc0c0,%d6
	move.w %d6,%d4
1:	| d6/d7 = carry phase, d4/d5 = no-carry phase
	tst.b 8(%a6)
	bpl.s 1f
	exg %d4,%d6
	exg %d5,%d7
1:	swap %d6
	move.w %d4,%d6
	swap %d7
	move.w %d5,%d7		| low word = phase for first line
	swap %d6
	swap %d7		| (swapped again at line start)
	| pointers
	lea -0x8000(%a5),%a0
	moveq #0,%d0
	move.b '''+R(0x4af8)+''',%d0
	lea 0xd700-0x8000(%a5),%a1
	lea (%a1,%d0.w),%a4
	move.l %a4,16(%a6)
	move.b '''+R(0x4b43)+''',%d0
	lea (%a1,%d0.w),%a4
	move.l %a4,12(%a6)
	moveq #0,%d4
	move.b %d3,%d4
	subq.w #1,%d4
	move.b '''+R(0x4a07)+''',(%a6)
	clr.b 1(%a6)
	move.w (%a6),%d0
	add.w %d4,%d0
	lea (%a0,%d0.w),%a2
	move.b '''+R(0x4a26)+''',(%a6)
	move.w (%a6),%d0
	add.w %d4,%d0
	movea.l %a0,%a3
	adda.w %d0,%a3		| pages < 0x80
.ifdef NAT
.ifndef NATS
	sf RLSTD		| road of the full width on a stretch without a fork: lanes are where the ready-made lines have them
	tst.b LAZY
	beq.s 1f
	cmp.b #0x7a,'''+R(0x4a07)+'''
	bne.s 1f
	cmp.b #0x7e,'''+R(0x4a26)+'''
	bne.s 1f
	st RLSTD
1:
.endif
.endif
	movea.l %d2,%a1
	move.b '''+R(0x49f6)+''',(%a6)
	move.w (%a6),%d0
	move.l %a0,%d4
	move.w %d0,%d4
	move.l %d4,20(%a6)
	cmp.w %d0,%d2
	bcc.s 1f
	adda.l #0x10000,%a1	| wraps to the top of memory on the first step
1:
.ifdef WIDE
	move.l %d5,-(%sp)
	move.w %d2,%d0
	jbsr WSTEP
	jbsr WSOF
.ifdef NAT
.ifndef NATS
	move.l %a4,%d0
	sub.l #WS,%d0
	lsr.w #4,%d0
	move.w %d0,NY
	jbsr NLADR
	move.l %a4,NLAD
.endif
.endif
	lea 16(%a4),%a4
	move.l %a4,WSP
	st WDRAW
	move.l (%sp)+,%d5
.endif
	subq.b #1,%d1
	and.w #255,%d1
	move.w %d1,-(%sp)
	jbra RLINE
	.balign 2
RLNEG:	moveq #0,%d4
	bra.s RL2
RLPOS:	bmi.s RLNEG
	moveq #32,%d4
	bra.s RL2
RRNEG:	moveq #0,%d5
	bra.s RR2
RRPOS:	bmi.s RRNEG
	moveq #32,%d5
	bra.s RR2
RLINE:	swap %d6
	swap %d7
	lea -0x800(%a1),%a1
	cmpa.l 20(%a6),%a1
	bcc.s 1f
	lea 0x3fc0(%a1),%a1
1:
.ifdef NAT
.ifndef NATS
	movea.l NLAD,%a4
	jbsr NLINE
	move.l %a4,NLAD
	subq.w #1,NY
.endif
	jbra RNEXT
.endif
	tst.b 1(%a2)
	bne.s RLPOS
	moveq #0,%d4
	move.b (%a2),%d4
	lsr.w #3,%d4
	addq.w #1,%d4
RL2:	tst.b 1(%a3)
	bne.s RRPOS
	moveq #0,%d5
	move.b (%a3),%d5
	lsr.w #3,%d5
RR2:	lea 64(%a1),%a4
	move.w %d5,%d0
	add.w %d0,%d0
	jmp RF1(%pc,%d0.w)
RF1:	.rept 32
	move.w %d6,-(%a4)
	.endr
	sub.w %d4,%d5		| road words
	bmi.w RGLIT
	moveq #32,%d0
	sub.w %d5,%d0
	add.w %d0,%d0
	jmp RF2(%pc,%d0.w)
RF2:	.rept 32
	move.w %d7,-(%a4)
	.endr
RFL:	moveq #32,%d0
	sub.w %d4,%d0
	add.w %d0,%d0
	jmp RF3(%pc,%d0.w)
RF3:	.rept 32
	move.w %d6,-(%a4)
	.endr
RFE:	| left edge
	tst.b 1(%a2)
	bne.s 3f
	moveq #0,%d0
	move.b (%a2),%d0
	cmp.b #0xf8,%d0
	bcc.s 3f
	movea.l 16(%a6),%a0
	lsr.w #2,%d0
	bcc.s 1f
	addq.l #8,%a0
1:	lea (%a1,%d0.w),%a4
	move.b (%a4),%d0
	and.b (%a0)+,%d0
	or.b (%a0)+,%d0
	move.b %d0,(%a4)+
	move.b (%a0)+,(%a4)+
	move.b (%a4),%d0
	and.b (%a0)+,%d0
	or.b (%a0)+,%d0
	move.b %d0,(%a4)
3:	| lane markings
	move.w 24(%a6),%d5
	beq.s 4f
	subq.w #1,%d5
	movea.l %a2,%a0
1:	lea 256(%a0),%a0
	tst.b 1(%a0)
	bne.s 2f
	moveq #0,%d0
	move.b (%a0),%d0
	lsr.w #2,%d0
	lea (%a1,%d0.w),%a4
	bcs.s 5f
	moveq #0x55,%d0
	and.b (%a4),%d0
	or.b #8,%d0
	move.b %d0,(%a4)
	dbra %d5,1b
	bra.s 4f
5:	moveq #-86,%d0
	and.b (%a4),%d0
	or.b #4,%d0
	move.b %d0,(%a4)
2:	dbra %d5,1b
4:	| right edge
	tst.b 1(%a3)
	bne.s 3f
	moveq #0,%d0
	move.b (%a3),%d0
	movea.l 12(%a6),%a0
	lsr.w #2,%d0
	bcc.s 1f
	addq.l #8,%a0
1:	subq.w #2,%d0
	cmp.w #0x3e,%d0
	bcc.s 3f
	lea (%a1,%d0.w),%a4
	move.b (%a4),%d0
	and.b (%a0)+,%d0
	or.b (%a0)+,%d0
	move.b %d0,(%a4)+
	move.b (%a0)+,(%a4)+
	move.b (%a4),%d0
	and.b (%a0)+,%d0
	or.b (%a0)+,%d0
	move.b %d0,(%a4)
3:
.ifdef WIDE
	jbsr WROAD
.endif
RNEXT:	subq.l #2,%a2
	subq.l #2,%a3
	subq.w #1,%d1
	jbpl RLINE
	jbra RDONE
RGLIT:	| right edge left of left edge
.ifdef CHECK
	cmp.w #-1,%d5
	bne.s 1f
	cmp.w #8,%d4
	bne.s 2f
	moveq #23,%d0		| the original falls into the middle of an instruction here
3:	move.w %d7,-(%a4)
	dbra %d0,3b
	jbra RFL
2:	move.w #0x4abf,TRAPINF
	move.w %d4,TRAPINF+2
	jmp TRAP
1:	moveq #33,%d0
	add.w %d5,%d0
	bmi.s 5f
4:	move.w %d6,-(%a4)
	dbra %d0,4b
5:	jbra RFE
.else
1:	cmpa.l %a1,%a4
	jbls RFE
	move.w %d6,-(%a4)
	bra.s 1b
.endif
RDONE:	move.w (%sp)+,%d1
	addq.w #1,%d1
	move.w %a1,%d2
	btst #0,%d1
	beq.s 1f
	move.b 8(%a6),%d0
	rol.b #1,%d0
	move.b %d0,8(%a6)
1:	and.w #0xfffe,6(%a6)	| F' carry = last bit rotated out
	moveq #1,%d0
	and.b 8(%a6),%d0
	or.w %d0,6(%a6)
	add.w %d1,%d1
	sub.b %d1,%d3
	move.b %d3,(%a6)
	move.b '''+R(0x4b35)+''',%d3
	lsl.w #8,%d3
	move.b (%a6),%d3
	move.b 26(%a6),%d1
	jbne MARST
	clr.w %d1
	move.l %a5,%d5
	move.l %a5,%d6
	move.l %a5,%d7
	movem.l 28(%a6),%a2-%a3'''
# variables of the road's stretches (NSEG in nat.s), behind the state block so that they can be reached from a6
ROADV=[l for l in """	.balign 4
NKP:	.space 4
NLAD:	.space 4
RLC:	.space 48
RLCE = 24
NYMIN:	.space 2
NCLRY:	.space 2
LAZY:	.space 2
RLSTD:	.space 2
RLNEXT:	.space 2
NY:	.space 2
RLCV:	.space 2
RLTOP:	.space 2
RLCOL:	.space 2
RLBAS:	.space 2
RLLIM:	.space 2
RLPG:	.space 2""".split('\n')]
# the game's own writes to the bytes RLC is made from; sf leaves the flags alone. (4a51 and 4af8 also change in 4b68 below: the
# first chooses the record, the second goes with it, and its steps of 32 make no difference to the colour)
RLSRC=(0x4a5b,0x4a5d,0x4a62,0x4a67,0x4a69,0x4a6e,0x4a73,0x4a00,0x4a07,0x4a26,0x4b35,0x4a51,0x4af8)
def road_writes(out):
    import re
    o=[];n=set()
    for l in out:
        o.append(l);m=re.match(r'\tmove\.b [^,]+,(-?\d+)\(%a5\)$',l)
        if m and int(m[1])+0x8000 in RLSRC:o.append('\tsf RLCV-ST(%a6)');n.add(int(m[1])+0x8000)
    assert n==set(RLSRC),[hex(x) for x in set(RLSRC)-n]
    return o
# hills in a bend: the original moves them a byte (4 pixels) or two every 1 to 4 pictures. B = pictures, C = bytes. The STE's backdrop
# goes the same way at the same speed, but some of it in every picture: 12*C/B thirds of a pixel
ov(0x3e46,"""	move.w %d1,(%a6)
	moveq #0,%d4
	move.b (%a6),%d4
	lea 9f(%pc),%a0
	move.b (%a0,%d4.w),%d4
	cmp.b #2,%d1
	bne.s 1f
	add.w %d4,%d4
1:	tst.b """+R(0x1790)+"""
	bpl.s 2f
	neg.w %d4
2:	add.w NBX,%d4
	bpl.s 3f
	add.w #768*3,%d4
3:	cmp.w #768*3,%d4
	bcs.s 4f
	sub.w #768*3,%d4
4:	move.w %d4,NBX
	move.w #0x1792,%d3
	bra.s 8f
9:	.byte 0,12,6,4,3,0
8:""",next=(0x3e49,),use={'B','C'},de={'H','L'})
# from the end of one stretch to the next (the original instructions, without the detours)
ov(0x4b68,"""	eor.b #1,"""+R(0x4b69)+"""
	bne.s 1f
	eor.b #0x55,"""+R(0x4a51)+"""		| stripes change
	move.b """+R(0x4af8)+""",%d0
	eor.b #16,%d0
	move.b %d0,"""+R(0x4af8)+"""
	move.b %d0,"""+R(0x4b43)+"""
1:	subq.b #1,"""+R(0x4b86)+"""
	bne.s 3f
	move.b """+R(0x4af8)+""",%d0
	cmp.b #224,%d0
	bcc.s 2f
	add.b #32,%d0
	move.b %d0,"""+R(0x4af8)+"""
2:	move.b #5,"""+R(0x4b86)+"""
3:	move.b (%a3)+,%d0
	move.l %a2,%d4			| inc ixl
	addq.b #1,%d4
	movea.l %d4,%a2
	sub.b (%a3),%d0
	jbeq L4bb1
	jbpl L4c6a""",next=(0x4bff,0x4bb1,0x4c6a),use={'IX','IY'},de={'A','Z','S','P','C'})
ov(0x4bff,"""	move.b (%a2),%d4
	btst #6,%d4
	beq.s 1f
	tst.b %d4
	bmi.s 1f
	move.b %d4,%d1
	jbra L4c0c
1:	move.b %d0,%d1
	move.b (%a3)+,%d0
	move.l %a2,%d4			| inc ixl
	addq.b #1,%d4
	movea.l %d4,%a2
	sub.b (%a3),%d0
	cmp.b #224,%d0
	bcc.s 2f
	cmp.b #80,%d0
	jbcc L4c70
2:	subq.b #2,%d3
	add.b %d1,%d0
	jbeq L4bff
	jbmi L4bff
	move.b %d0,%d1
	add.b %d0,"""+R(0x4c7f)+"""		| 490b
	moveq #3,%d0
	and.b (%a2),%d0
	jbne L491a
	cmp.w #0xf249,"""+R(0x4918)+"""
	jbeq L49f2
	jbra L4912""",next=(0x4c0c,0x4c70,0x4bff,0x491a,0x49f2,0x4912),use={'A','L','IX','IY'},de={'Z','S','P','C'},nofall=1)
ov(0x49f2,MAR,next=(0x4b68,),use={"A'",'B','D','E','L'}|{'C'},de={'A','B','D','E','H','L','Z','S','P'})
# ---------------------------------------------------------------- sprites
def spr(entry,exit_,base,step,limit,odd,mirror):
    n='%04x'%entry
    scr="{DE'}" if mirror else "{HL'}"
    a='''
.ifdef WIDE
	tst.b SMODE
	beq.s 8f
	moveq #'''+str(odd+2*mirror)+''',%d4
	jbsr SPLOT
	jbra SE'''+n+'''
8:	st DRAWN
.endif
	movem.l %a2-%a3,28(%a6)
	move.w %a2,%d4
	sub.w #'''+str(base)+''',%d4
	add.w %d4,%d4
	move.w ST'''+n+'''(%pc,%d4.w),%d4
	lea ST'''+n+'''(%pc,%d4.w),%a2
	lea 0x8700-0x8000(%a5),%a4
	lea 0x8600-0x8000(%a5),%a3
	move.w {BC},(%a6)
	moveq #0,%d0
	move.b (%a6),%d0
	subq.b #1,%d0
	move.w %d0,24(%a6)
	move.b '''+R(limit)+''',(%a6)
	clr.b 1(%a6)
	move.w (%a6),%d4
	moveq #0,%d0
	jbra SL'''+n+'''
ST'''+n+''':
'''
    for k in range(8):
        a+='	.dc.w SB%s_%d-ST%s\n'%(n,k,n)
        if k<7:a+='	.dcb.w %d,0\n'%(step-1)
    a+='SL'+n+''':	movea.l {HL},%a0
	movea.l '''+scr+(',%a1\n	addq.l #1,%a1\n' if mirror else ',%a1\n')+'''	jmp (%a2)
'''
    for k in range(8):
        a+='SB%s_%d:\n'%(n,k)
        last=odd and k==7
        for q in range(1 if last else 2):
            if mirror:a+='	move.b (%a0)+,%d0\n	move.b (%a3,%d0.w),%d0\n	move.b (%a4,%d0.w),{BC\'}\n	and.b -(%a1),{BC\'}\n	or.b %d0,{BC\'}\n	move.b {BC\'},(%a1)\n'
            else:a+='	move.b (%a0)+,%d0\n	move.b (%a4,%d0.w),{BC\'}\n	and.b (%a1),{BC\'}\n	or.b %d0,{BC\'}\n	move.b {BC\'},(%a1)+\n'
    a+='''	sub.w #0x800,'''+scr+'''
	cmp.w %d4,'''+scr+'''
	bcc.s 1f
	add.w #0x3fc0,'''+scr+'''
1:	subq.w #1,24(%a6)
	bmi.s 2f
	add.w {DE},{HL}
	jbra SL'''+n+'''
2:	and.w #255,{BC}
	and.w #0xfffe,6(%a6)
	movem.l 28(%a6),%a2-%a3
SE'''+n+''':'''
    ov(entry,a,next=(exit_,),use={'IX','B','C','D','E','H','L',"D'","E'","H'","L'"},de={'A',"B'",'Z','S','P'})
spr(0x28b6,0x28b1,0x28bc,13,0x2929,0,0)
spr(0x2962,0x295d,0x2968,13,0x29cf,1,0)
spr(0x2a13,0x2a0e,0x2a19,19,0x2ab6,0,1)
spr(0x2af1,0x2aec,0x2af7,19,0x2b8b,1,1)
# ---------------------------------------------------------------- curve tables 3ffb
ov(0x3ffb,'''	scs %d4
.ifndef LFULL
	cmp.b #0x30,%d0
	bne.s 9f		| the part behind a fork: all of it
	jbsr LANES
	jbra 8f
9:
.endif
	move.w %d0,%d1
	and.w #255,%d1
	lea 0x7a00-0x8000(%a5),%a0
	adda.w %d1,%a0
	lea 0x300(%a0),%a1	| 7d00
	neg.w %d1
	add.w #256,%d1
	lsr.w #1,%d1
	subq.w #1,%d1
	add.b %d4,%d4		| X = incoming carry
1:	move.w (%a4)+,%d3
	rol.w #8,%d3
	move.w (%a0),%d2
	rol.w #8,%d2
	subx.w %d2,%d3
	asr.w #1,%d3
	move.w %d3,%d0
	add.w %d2,%d3
	move.w %d3,%d2
	rol.w #8,%d2
	move.w %d2,0x200(%a0)
	move.w %d0,%d2
	asr.w #1,%d0
	add.w %d0,%d3
	move.w %d3,%d0
	rol.w #8,%d0
	move.w %d0,(%a1)+
	subx.w %d2,%d3
	rol.w #8,%d3
	move.w %d3,0x100(%a0)
	addq.l #2,%a0
	dbra %d1,1b
8:	moveq #0,%d0''',next=(0x4028,),use={'A','C'},de={'A','B','D','E','H','L','Z','S','P',"B'","C'","D'","E'","H'","L'"})
# ---------------------------------------------------------------- hill backdrop 4d11
ov(0x4d11,'''	movem.l %a2-%a3,28(%a6)
'''+wd(0x4d1e,'%d4')+'''
	sub.w #0x4d93,%d4
	move.w %d4,12(%a6)
'''+wd(0x4d2d,'%d4')+'''
	sub.w #0x4d93,%d4
	move.w %d4,14(%a6)
'''+wd(0x4d31,'%d4')+'''
	sub.w #0x4d93,%d4
	move.w %d4,16(%a6)
	move.l %a5,%d4
'''+wd(0x4d21,'%d0')+'''
	move.w %d0,%d4
	movea.l %d4,%a3		| second source
.ifdef NAT
.ifndef NATS
	movem.l %d0-%d7/%a4,-(%sp)
	move.w {BC},(%a6)
	moveq #0,%d4
	move.b (%a6),%d4
	move.w %d4,NCNT
	move.w {DE'},%d0
	moveq #0,%d5
	move.w %a3,%d5
	jbsr WSTEP
	jbsr WSOF
	move.l %a4,%d0
	sub.l #WS,%d0
	asr.l #4,%d0
	sub.w #0x59ab,%d5
	divu #22,%d5
	move.w %d5,%d1
	move.w NCNT,%d2
	move.w 12(%a6),%d3
	lsr.w #1,%d3
	NCALL NHILL
	movem.l (%sp)+,%d0-%d7/%a4
.endif
.endif
	move.b '''+R(0x4d17)+''',(%a6)
	clr.b 1(%a6)
	move.w (%a6),%d4
	move.w {BC},(%a6)
	moveq #0,%d0
	move.b (%a6),%d0
	subq.b #1,%d0
	move.w %d0,24(%a6)
1:	sub.w #0x800,{DE'}
	cmp.w %d4,{DE'}
	bcc.s 2f
	add.w #0x3fc0,{DE'}
2:
.ifdef NAT
	jbra 9f
.endif
.ifdef WIDE
	move.l %d4,-(%sp)
	move.w {DE'},%d0
	jbsr WHILL
	move.l (%sp)+,%d4
.endif
	movea.l {HL},%a0
	movea.l {DE'},%a1
	move.w 12(%a6),%d0
	jmp 2(%pc,%d0.w)
	.rept 22
	move.b (%a0)+,(%a1)+
	.endr
	movea.l %a3,%a0
	.rept 22
	move.b (%a0)+,(%a1)+
	.endr
	movea.l %a0,%a2
	movea.l %a3,%a0
	move.w 14(%a6),%d0
	jmp 2(%pc,%d0.w)
	.rept 22
	move.b (%a0)+,(%a1)+
	.endr
	movea.l %a3,%a0
	move.w 16(%a6),%d0
	jmp 2(%pc,%d0.w)
	.rept 22
	move.b (%a0)+,(%a1)+
	.endr
	movea.l %a2,%a3
9:	add.w {DE},{HL}
	subq.w #1,24(%a6)
	bpl.w 1b
	and.w #255,{BC}
	move.w %a3,(%a6)
	move.b 1(%a6),'''+R(0x4d21)+'''
	move.b (%a6),'''+R(0x4d22)+'''
	movem.l 28(%a6),%a2-%a3''',next=(0x4d38,),use={'B','C','D','E','H','L',"D'","E'","A'"},de={'A','Z','S','P',"B'","C'","H'","L'"})
# ---------------------------------------------------------------- sky fill 4d4f
ov(0x4d4f,'''	move.b {BC},(%a6)
	clr.b 1(%a6)
	move.w (%a6),%d4
	movem.l %d1-%d3/%d5-%d7/%a2-%a3,28(%a6)
	move.l {HL},24(%a6)
	move.w %d4,22(%a6)
.ifdef WIDE
	move.w 26(%a6),%d0
	jbsr WSTEP
	sub.w #64,%d0
	jbsr WSOF
	lea 16(%a4),%a3
.endif
.ifdef NAT
.ifndef NATS
	move.l %a3,%d1
	sub.l #WS+16,%d1
	asr.l #4,%d1
	move.w {DE},%d0
	NCALL NSKY
.endif
	jbra 4f
.endif
	move.w {DE},%d0
	swap %d0
	move.w {DE},%d0
	movea.l 24(%a6),%a4
	move.l %d0,%d1
	move.l %d0,%d2
	move.l %d0,%d3
	move.l %d0,%d4
	move.l %d0,%d5
	move.l %d0,%d6
	move.l %d0,%d7
	move.w %a4,%d0
	cmp.w 22(%a6),%d0
	bcc.s 5f
	adda.l #0x10000,%a4
5:	move.l %d1,%d0
	bra.s 2f
1:	movea.l %a4,%a0
	movem.l %d0-%d7,-(%a0)
	movem.l %d0-%d7,-(%a0)
.ifdef WIDE
	move.l %d1,-(%a3)
	move.l %d1,-(%a3)
	move.l %d1,-(%a3)
	move.l %d1,-(%a3)
.endif
2:	lea -0x800(%a4),%a4
	move.w %a4,%d0
	cmp.w 22(%a6),%d0
	bcc.s 3f
	lea 0x3fc0(%a4),%a4	| next character row
	move.w %a4,%d0
	tst.b %d0
	bne.s 3f
	and.w #0x3f00,%d0
	cmp.w #0x3a00,%d0
	beq.s 4f
3:	move.l %d1,%d0
	bra.s 1b
4:	movem.l 28(%a6),%d1-%d3/%d5-%d7/%a2-%a3
.ifndef NAT
	move.w %a4,{HL}
.endif''',next=(0x4d6a,),use={'C','B','D','E','H','L'},de={'A','Z','S','P'})
# ---------------------------------------------------------------- edge interpolation 51d9
ov(0x51d9,'''	| points of one road edge, a line at a time: like the original's, but x is kept with its bytes the way round they are stored
	move.w {BC},(%a6)
	moveq #0,%d0
	move.b (%a6),%d0
	subq.b #1,%d0
	move.w %d0,24(%a6)
	move.w {BC'},(%a6)
	move.b (%a6),{BC}	| running remainder (was B')
	clr.b 1(%a6)
	rol.w #8,{DE'}
1:	move.b {BC},%d0
	subq.b #2,%d0
	add.b (%a3)+,%d0
	sub.b (%a3),%d0
	bmi.w 7f
	addq.b #2,%d0
	move.b %d0,0x4b(%a3)
	sub.b {BC},%d0
	and.w #255,%d0
	move.w %d0,{BC}		| n
	move.w %d0,{BC'}
	subq.b #1,{BC'}
	move.b 0x1f(%a3),%d4	| dx
	beq.w 20f
	bmi.w 30f
	ext.w %d4
	move.w %d4,{HL}
	cmp.w %d4,{BC}
	bcs.w 5f
	lsr.w #1,%d0
	sub.w {BC},%d0
2:	add.w %d4,%d0		| to the right, at most one a line
	bmi.s 3f
	sub.w {BC},%d0
	add.w #256,{DE'}
	bcc.s 3f
	addq.b #1,{DE'}
3:	move.w {DE'},-(%a4)
	dbra {BC'},2b
	bra.s 4f
30:	neg.b %d4
	ext.w %d4		| (-128 stays negative: as the original, taken as 128)
	and.w #255,%d4
	move.w %d4,{HL}
	cmp.w %d4,{BC}
	bcs.w 50f
	lsr.w #1,%d0
	sub.w {BC},%d0
2:	add.w %d4,%d0		| to the left
	bmi.s 3f
	sub.w {BC},%d0
	sub.w #256,{DE'}
	bcc.s 3f
	subq.b #1,{DE'}
3:	move.w {DE'},-(%a4)
	dbra {BC'},2b
4:	add.w {BC},%d0
	cmp.b {HL},%d0
	scc 22(%a6)
	bra.w 8f
20:	clr.w {HL}
	lsr.w #1,%d0
	btst #0,{BC'}		| straight: two lines at a time
	bne.s 21f
	move.w {DE'},-(%a4)
	subq.w #1,{BC'}
	bmi.s 22f
21:	lsr.w #1,{BC'}
	move.w {DE'},%d4
	swap %d4
	move.w {DE'},%d4
2:	move.l %d4,-(%a4)
	dbra {BC'},2b
22:	st 22(%a6)
	bra.w 8f
50:	bsr.s 60f		| steep, to the left: q or q+1 a line
9:	sub.w %a0,%d0
	bcc.s 91f
	add.w {BC},%d0
	sub.w {HL'},{DE'}
	bcs.s 92f
	move.w {DE'},-(%a4)
	dbra {BC'},9b
	bra.s 93f
91:	sub.w {DE},{DE'}
	bcs.s 92f
	move.w {DE'},-(%a4)
	dbra {BC'},9b
	bra.s 93f
92:	subq.b #1,{DE'}
	move.w {DE'},-(%a4)
	dbra {BC'},9b
93:	add.b {HL},%d0
	scs 22(%a6)
	bra.w 8f
5:	bsr.s 60f		| to the right
9:	sub.w %a0,%d0
	bcc.s 91f
	add.w {BC},%d0
	add.w {HL'},{DE'}
	bcs.s 92f
	move.w {DE'},-(%a4)
	dbra {BC'},9b
	bra.s 93b
91:	add.w {DE},{DE'}
	bcs.s 92f
	move.w {DE'},-(%a4)
	dbra {BC'},9b
	bra.s 93b
92:	addq.b #1,{DE'}
	move.w {DE'},-(%a4)
	dbra {BC'},9b
	bra.s 93b
60:	tst.w {BC}
	beq.s 11f
	moveq #0,%d4
	move.w {HL},%d4
	divu {BC},%d4		| q, r
	move.w %d4,{DE}
	lsl.w #8,{DE}		| steps for x with its bytes swapped: they only touch its low byte, and carry
	move.w {DE},{HL'}
	add.w #256,{HL'}
	swap %d4
	movea.w %d4,%a0
	moveq #0,%d0
	rts
11:	move.w #0x521e,TRAPINF
	jmp TRAP
7:	move.b #1,0x4b(%a3)
	addq.b #1,%d0
	beq.s 12f
	addq.b #1,%d0
12:	move.b %d0,{BC}
	move.b 0x1f(%a3),%d0
	bmi.s 14f
	move.b %d0,(%a6)
	add.w (%a6),{DE'}
	bcc.s 15f
	addq.b #1,{DE'}
	bra.s 15f
14:	neg.b %d0
	move.b %d0,(%a6)
	sub.w (%a6),{DE'}
	bcc.s 16f
	subq.b #1,{DE'}
16:	eor.b #1,%ccr
15:	scs 22(%a6)
	move.w {DE'},-(%a4)
	bra.s 13f
8:	clr.b {BC}
13:	subq.w #1,24(%a6)
	bpl.w 1b
	rol.w #8,{DE'}
	move.b 22(%a6),%d4
	add.b %d4,%d4''',next=(0x521a,),flags=1,use={'B',"B'","D'","E'",'IY'},de={'A','D','E','H','L','C','Z','S','P',"C'","H'","L'"})
# ---------------------------------------------------------------- 8x8 double-height character 2344
ov(0x2344,'''	movea.l {HL},%a0
	movea.l {DE},%a1
	lea 0x800(%a1),%a4
	.rept 4
	move.b (%a0)+,%d0
	move.b (%a0)+,%d4
	move.b %d0,(%a1)
	move.b %d4,1(%a1)
	move.b %d0,(%a4)
	move.b %d4,1(%a4)
	lea 0x1000(%a1),%a1
	lea 0x1000(%a4),%a4
	.endr
	addq.w #8,{HL}
	add.w #0x4000,{DE}
	move.w #0x00f7,{BC}
	move.w {DE},(%a6)
	move.b (%a6),%d0''',use={'H','L','D','E'},de={'A','B','Z','S','P'})
# ---------------------------------------------------------------- hooks for the wide playfield (plain equivalents otherwise)
ALLU={'A','B','C','D','E','H','L','IX','IY',"B'","C'","D'","E'","H'","L'","A'"}
W=lambda s:'\n.ifdef WIDE\n'+s+'\n.endif\n'
BANK0=[0x4bff,0x1f23,0x2860,0x276c,0x268e,0x2508,0x4608,0x13b2,0x28b6,0x2962,0x2a13,0x2af1,0x23d6,0x23e1,0x23c1,0x2533,0x4617,0x469f,0x46eb]
ov(0x2533,W('''	tst.b SMODE
	beq.s 8f
	jbsr WPOST
	jbra 9f
8:	st DRAWN''')+'''	move.b '''+R(0x1645)+''',(%a6)
	clr.b 1(%a6)
	move.w (%a6),20(%a6)
	moveq #0,%d4
	move.b '''+R(0x253c)+''',%d4
	lea 7f(%pc,%d4.w),%a4
	movea.l {DE},%a0
1:	move.b (%a0)+,%d0
	move.b {HL},{BC}
	movea.l {HL},%a1
	jmp (%a4)
7:	.rept 64
	move.b %d0,(%a1)+
	.endr
	sub.w #0x800,{HL}
	move.w 20(%a6),%d4
	cmp.w %d4,{HL}
	bcc.s 2f
	add.w #0x3fc0,{HL}
2:	sub.w #256,{BC}
	cmp.w #256,{BC}
	bcc.w 1b
	move.w %a0,{DE}
9:''',use={'B','C','D','E','H','L','IY'},de={'A','Z','S','P'})
ov(0x23d2,W('	clr.b DRAWN')+'	movea.l {HL},%a0\n	move.b (%a0),%d0',next=(0x23d3,),use={'H','L'},de={'A'})
ov(0x23d6,W('	moveq #1,%d0\n	jbsr WOBJ')+'	addq.w #1,%a2',next=(0x23d8,),use=ALLU)
ov(0x23e1,W('	moveq #2,%d0\n	jbsr WOBJ')+'	addq.w #1,%a2',next=(0x23e3,),use=ALLU)
ov(0x23c1,W('	jbsr WCAR')+'	move.b '+R(0x1757)+',%d0',next=(0x23c4,),use=ALLU,de={'A'})
ov(0x12ef,W('	jbsr WFADE')+'	move.b '+R(0x1645)+',%d0',next=(0x12f2,),de={'A'})
ov(0x5074,W('	move.w {HL},%d0\n.ifdef NAT\n.ifndef NATS\n	jbsr NFORK\n.endif\n.else\n	jbsr WFORK\n.endif')+'	subq.b #1,{HL}',next=(0x5075,),use={'H','L',"A'"},de={'Z','S','P','A'})
# split road: from here to 5073 the original works out the pushes and masks for the CPC picture and draws the line there.
# Nobody sees that: NFORK (at 5074) draws the real one. Only what later lines need is kept: L one lower, A' turned one bit
ov(0x4e1c,'''	move.w {HL},%d4
	subq.b #1,%d4
	and.w #255,%d4
	or.w #0x7f00,%d4
	move.w %d4,{HL}
	move.b 8(%a6),%d0
	rol.b #1,%d0
	move.b %d0,8(%a6)''',next=(0x5074,),use={'H','L',"A'"},de={'A','H','L',"A'",'Z','S','P','C_'})
ov(0x4617,'	move.w {DE},(%a6)'+W('	moveq #0,%d0\n	move.b (%a6),%d0\n	jbsr WWALL\n	move.w {DE},(%a6)')+'	move.b {BC},1(%a6)\n	move.w (%a6),{BC}',next=(0x4618,),use={'B','C','D','E','H','L','IY'},de={'A'})
ov(0x469f,'	jbsr WFILLR',next=(0x46d4,),use={'B','C','D','E','H','L'},de={'A','Z','S','P'})
ov(0x46eb,'	jbsr WFILLR',next=(0x4720,),use={'B','C','D','E','H','L'},de={'A','Z','S','P'})
ov(0x276c,'\n.ifdef NAT\n	NCALL NOBJ\n	jbra L28b4\n.endif\n	move.b {DE},1(%a6)\n	move.b '+R(0x276d)+',(%a6)\n	move.w (%a6),{DE}',next=(0x276e,0x28b4),use=ALLU,de=set())
ov(0x268e,'	jbsr TTILE\n	move.b %d0,(%a6)\n	move.b {BC},1(%a6)\n	move.w (%a6),{BC}',next=(0x268f,),use={'A','B','C'},de={'B'})
ov(0x2508,'\n.ifdef NAT\n	NCALL NBAR\n.endif\n'+'	move.b 0x35(%a3),%d0',next=(0x250b,),use=ALLU,de={'A'})
# the rest of 455b only fills the CPC's own screen, which nobody sees
ov(0x4608,'\n.ifdef NAT\n	NCALL NTUN\n.ifndef NATS\n	jbra L4720\n.endif\n.endif\n'+'	move.b %d0,(%a6)\n	move.b {DE},1(%a6)\n	move.w (%a6),{DE}',next=(0x4609,0x4720),use=ALLU,de={'D'})
ov(0x13b2,'''
.ifdef HUD
.ifndef WNOC
	jbsr CAPT
	jbra L1404
.endif
.endif
	move.b '''+R(0x1645)+''',%d0''',next=(0x13b5,0x1404),use=ALLU,de={'A'})
# ---------------------------------------------------------------- the dashboard: hud.s draws the read-outs from the game's own numbers
# faces on the radio: gone. The static called for 640 random numbers, whose sequence has to stay the CPC's
ov(0x1f00,'	| face',de=ALLDEF)
ov(0x1ee2,'	| face wiped',de=ALLDEF)
ov(0x1eb9,'''	lea 0x37aa-0x8000(%a5),%a0
	move.b (%a0),%d0
	move.b 1(%a0),%d1
	move.b 2(%a0),%d2
	move.w #639,%d4
1:	sub.b #0x8d,%d0
	addq.b #3,%d1
	move.b %d0,%d3
	add.b %d1,%d3
	ror.b #1,%d3
	ror.b #1,%d2
	add.b %d3,%d2
	dbra %d4,1b
	move.b %d0,(%a0)
	move.b %d1,1(%a0)
	move.b %d2,2(%a0)
	move.l %a5,%d2
	move.l %a5,%d3''',de=ALLDEF)
ov(0x1fa6,'	clr.b '+R(0x17b6)+'\n	clr.w HMSGL\n	st HMSGD',de=ALLDEF)
ov(0x1f23,'	jbsr HRAD',use={'A','D','E','H','L'},de=ALLDEF)
# turbos left: the last one blinks while it is being used up
ov(0x216b,'''	move.b '''+R(0x1692)+''',%d0
	cmp.b #1,%d0
	bne.s 1f
	tst.b '''+R(0x1782)+'''
	beq.s 1f
	btst #0,'''+R(0x1769)+'''
	bne.s 1f
	moveq #0,%d0
1:	move.b %d0,HTURB
.ifndef NATS
	NCALL NBOT
.endif''',next=(0x21a1,),de=ALLDEF)
# digits, gear and points: only the timer of the points is still needed
ov(0x21a1,'''	move.b '''+R(0x164d)+''','''+R(0x1758)+'''
	tst.b '''+R(0x1761)+'''
	beq.s 1f
	clr.b '''+R(0x1761)+'''
	move.b #0x0c,'''+R(0x1762)+'''
1:	tst.b '''+R(0x1762)+'''
	beq.s 2f
	subq.b #1,'''+R(0x1762)+'''
2:	and.w #0xfffe,6(%a6)		| F' carry: clear after the CPC had drawn its digits, and 3862 uses it''',de=ALLDEF)
NATW=lambda s:'\n.ifdef NAT\n.ifndef NATS\n'+s+'\n.endif\n.endif\n'
ov(0x2860,NATW('''	movem.l %d0-%d1,-(%sp)
	move.w {HL},NS_SRC
	moveq #0,%d0
	move.b {DE'},%d0
	move.w %d0,NS_W
	move.w {BC},(%a6)
	move.b (%a6),%d0
	move.w %d0,NS_H
	move.w {BC'},(%a6)
	move.b (%a6),%d0
	and.w #1,%d0
	move.b %d0,NS_M
	move.w {DE},(%a6)
	moveq #0,%d1
	move.b (%a6),%d1
	move.b 1(%a6),%d0
	NCALL NFIX
	movem.l (%sp)+,%d0-%d1''')+'\n.ifdef NAT\n	jbra L28b4\n.endif\n	move.b {DE},%d0',next=(0x2861,0x28b4),use=ALLU,de={'A'})
for a in(0x270e,0x274d):ov(a,NATW('	move.b %d0,NFRAC')+'	and.b #0xfc,%d0',next=(a+2,),use={'A'},de={'A'})
ov(0x14f9,'\n.ifdef NAT\n	NCALL NDMG\n.endif\n	move.w #0x84c2,{HL}',next=(0x14fc,),use=ALLU,de={'H','L'})
def item(a,left,orig,n,ret):
    ov(a,'\n.ifdef NAT\n.ifdef NATS\n	jbra L%04x\n.else\n	move.l %%d0,-(%%sp)\n	moveq #%d,%%d0\n	NCALL NITEM\n	move.l (%%sp)+,%%d0\n	tst.b NFND\n	jbne L%04x\n.endif\n.endif\n'%(ret,left,ret)+orig,next=(a+n,ret),use=ALLU,de={'H','L'} if n==3 else {'A','C','fZ','fS','fP','fH','fN'} if 0 else ({'H','L'} if n==3 else {'A'}))
item(0x25d4,0,'	move.w #0x26fb,{HL}',3,0x1404)
item(0x25d9,1,'	move.w #0x273e,{HL}',3,0x1404)
item(0x26e0,0,'	moveq #0,%d0',1,0x28b4)
item(0x2723,1,'	moveq #0,%d0',1,0x28b4)
ov(0x3660,NATW('	NCALL NROAD\n	tst.b NFND\n	jbne L36a3')+'	move.b 10(%a2),(%a6)\n	move.b {HL},1(%a6)\n	move.w (%a6),{HL}',next=(0x3663,0x36a3),use=ALLU,de={'H'})
# the car being chased: 36b8 to 36df draw it, unless it is off the CPC's screen (36a3). NROAD has drawn ours; the rest goes on top
ov(0x36b8,'''
.ifdef NAT
.ifndef NATS
	tst.b NFTG
	jbeq 1f
	move.b 3(%a2),%d0
	move.b %d0,'''+R(0x378f)+'''
	move.b 2(%a2),'''+R(0x3792)+'''
	tst.b %d0
	jbeq L36e0
	jbpl L36a3
	move.b 2(%a2),%d0
	add.b {DE},%d0
	jbcs L36e0
	jbra L36a3
1:
.endif
.endif
	move.b 3(%a2),%d0''',next=(0x36bb,0x36a3,0x36e0),use=ALLU,de={'A'})
ov(0x0723,'\n	st LTTL			| the title screen: the light stands still\n	move.b '+R(0x1647)+',%d0',next=(0x0726,),use=ALLU,de={'A'})
SKIP=[*range(0x1696,0x16a7),*range(0x16a9,0x16b5),0x1789,0x178a]+[0x4a45,0x4a46,0x4a7b,0x4a9d,0x4abf,0x4004,0x4011,0x401b,0x4020,0x5213,0x5222,0x4d21,0x4d22]+[9782, 9783, 9900, 9901, 9796, 9763, 9764, 10093, 10285, 10299, 10300, 10302, 10229, 10296, 10297, 10310, 10311, 10418, 10419, 10590, 10591, 10767, 10768, 10989, 10990, 9484, 9532, 12778, 12794, 14180, 14217, 14223, 14226]

# ---------------------------------------------------------------- bends, 5146: 22 segments, multiplied instead of shifted and added
for neg in(0,):
    ov(0x5146,'''	move.w {BC},(%a6)
	moveq #0,%d0
	move.b (%a6),%d0
	subq.w #1,%d0
	move.w %d0,{HL'}
	movea.l {DE},%a1
	move.w %a2,{BC'}
	tst.b '''+R(0x5147)+'''	| the other way round? (neg)
	bne.s 2f
'''+''.join('''%d:	movea.l {HL},%%a0
	move.b (%%a0),%%d0
	addq.b #1,{HL}
%s	add.b %%d0,{BC'}
	movea.l {BC'},%%a2
	move.w (%%a2),%%d0
	rol.w #8,%%d0
	sub.w {DE'},%%d0
	move.b (%%a3)+,%%d4
	and.w #0xfc,%%d4
	lsr.w #2,%%d4
	mulu %%d4,%%d0
	add.w #0x80,%%d0
	lsr.w #8,%%d0
	move.b %%d0,(%%a1)+
	ext.w %%d0
	add.w %%d0,{DE'}
	dbra {HL'},%db
%s'''%(k,x,k,y) for k,x,y in((1,'','	bra.s 3f\n'),(2,'	neg.b %d0\n','')))+'''3:	add.b #22,{DE}
	and.w #255,{BC}''',next=(0x5192,),use={'B','C','D','E','H','L',"D'","E'",'IX','IY'},de={'A','B','E','L',"B'","C'","D'","E'","H'","L'",'Z','S','P','C_'})
# hills, 528f (before the registers are swapped): 21 segments
ov(0x528f,'''	move.w {BC},(%a6)
	moveq #0,%d0
	move.b (%a6),%d0
	subq.w #1,%d0
	move.w %d0,{HL}
	movea.l {DE},%a1
	move.w %a3,{DE'}
1:	movea.l {HL'},%a0
	moveq #0,%d4
	move.b (%a0),%d4
	add.b %d4,%d4
	add.b (%a3),{BC'}
	addq.b #1,{DE'}
	movea.l {DE'},%a3
	moveq #0,%d0
	move.b {BC'},%d0
	beq.s 3f
	bpl.s 2f
	neg.b %d4
	or.w #0xff00,%d4
	neg.b %d0
	and.b #0x7f,%d0
2:	add.w %d0,%d0
	mulu %d4,%d0
	lsr.w #8,%d0
3:	add.b (%a0),%d0
	move.b %d0,(%a1)+
	addq.b #1,{HL'}
	dbra {HL},1b
	add.b #21,{DE}
	and.w #255,{BC}''',next=(0x52da,),use={"C'","B'","D'","E'","H'","L'",'B','C','D','E','IY'},de={'A',"C'","D'","E'","L'",'B','E','H','L','Z','S','P','C_'})
# ---------------------------------------------------------------- objects by segment, 23bd: straight on to the next segment with anything in it
ov(0x23bd,'''	move.w {BC},(%a6)
	moveq #0,%d4
	move.b (%a6),%d4		| segments left; now how many before...
	tst.b '''+R(0x1757)+'''		| ... the next car,
	beq.s 1f
	move.l %a5,%d0
	move.b '''+R(0x363b)+''',1(%a6)
	move.b '''+R(0x363c)+''',(%a6)
	move.w (%a6),%d0
	movea.l %d0,%a0
	moveq #0,%d0
	move.b %d4,%d0
	sub.b (%a0),%d0
	bcs.s 1f
	cmp.w %d4,%d0
	bge.s 1f
	move.w %d0,%d4
1:	tst.b '''+R(0x23c8)+'''		| ... the helicopter,
	beq.s 2f
	move.w {BC},(%a6)
	moveq #0,%d0
	move.b (%a6),%d0
	subq.w #3,%d0
	bmi.s 2f
	cmp.w %d4,%d0
	bge.s 2f
	move.w %d0,%d4
2:	tst.b '''+R(0x23cb)+'''		| ... the tunnel
	beq.s 3f
	move.w %a3,%d0
	sub.b '''+R(0x455e)+''',%d0
	and.w #255,%d0
	cmp.w %d4,%d0
	bge.s 3f
	move.w %d0,%d4
3:	tst.w %d4
	beq.s 5f
4:	movea.l {HL},%a0		| something on the right or left?
	tst.b (%a0)
	bne.s 5f
	add.b {BC},{HL}
	movea.l {HL},%a0
	sub.b {BC},{HL}
	tst.b (%a0)
	bne.s 5f
	subq.b #1,{HL}
	addq.l #4,%a2
	subq.l #1,%a3
	sub.w #256,{BC}
	subq.w #1,%d4
	bne.s 4b
5:'''+W('	clr.b DRAWN')+'''
	cmp.w #256,{BC}
	jbcs L23ed
	move.w %a2,-(%sp)''',next=(0x23bf,0x23ed),use=ALLU,de={'B','H','L','IX','IY','A'})
# where the road's edges and lanes are at each segment, 2c18: 7a..7d for one side, up to 7e for the other
ov(0x2c18,'''	move.w {BC},(%a6)
	moveq #0,%d0
	move.b (%a6),%d0
	subq.w #1,%d0
	movea.l {DE},%a1
1:	moveq #0,%d4
	move.b (%a3)+,%d4
	add.b %d4,%d4
	not.b %d4
	subq.b #1,%d4
	lea 0x7a00-0x8000(%a5),%a0
	adda.w %d4,%a0
	moveq #3,%d4
	and.b (%a1),%d4
	bne.s 3f
	move.w (%a0),-(%a4)
	move.w 0x400(%a0),-(%a4)
2:	addq.b #1,{DE}
	movea.l {DE},%a1
	dbra %d0,1b
	and.w #255,{BC}
	bra.s 9f
3:	subq.w #1,%d4
	lsl.w #8,%d4
	move.w (%a0,%d4.w),-(%a4)
	tst.b (%a1)
	bmi.s 5f
	btst #6,(%a1)
	beq.s 4f
	add.w #0x100,%d4
4:	add.w #0x200,%d4
	move.w (%a0,%d4.w),-(%a4)
	bra.s 2b
5:	add.w #0x100,%d4
	btst #6,(%a1)
	beq.s 4b
	move.w 0x400(%a0),-(%a4)
	bra.s 2b
9:''',next=(0x2c55,),use={'B','C','D','E','IY'},de={'A','B','D','E','IY',"A'","B'","C'","D'","E'","H'","L'",'Z','S','P','C_'})
