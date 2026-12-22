| ---------------------------------------------------------------------------
| wide playfield: 8 extra CPC bytes (32 STE pixels) each side of the original
| 64-byte window, kept in WS: 128 lines x 16 bytes (8 left, 8 right)
| translated code convention: bank 0 regs, a5 = RAM+$8000, a6 = ST
| ---------------------------------------------------------------------------
| d0.w = CPC address of a screen line -> a4 = its strip line. uses d0,d4
WSOF:	move.w %d0,%d4
	lsr.w #8,%d4
	lsr.w #3,%d4
	and.w #7,%d4
	and.w #0x7c0,%d0
	lsr.w #3,%d0
	add.w %d4,%d0
	sub.w #64,%d0
	lsl.w #4,%d0
	lea WS,%a4
	adda.w %d0,%a4
	rts
| d0.w = address one line below; steps up one line like the game does. d4 used
WSTEP:	move.b 0x1645-0x8000(%a5),(%a6)
	clr.b 1(%a6)
	sub.w #0x800,%d0
	cmp.w (%a6),%d0
	bcc.s 1f
	add.w #0x3fc0,%d0
1:	rts
| ---- one road scanline. a1 centre line, a2/a3 -> edge words, d6/d7.w colours
WROAD:	movea.l WSP,%a4
	lea -16(%a4),%a4
	move.l %a4,WSP
	move.b 1(%a2),%d0
	or.b 1(%a3),%d0
	bne.s 1f			| an edge is outside the centre
	move.b (%a2),%d0
	cmp.b #0xf8,%d0
	bcc.s 1f
	move.b (%a3),%d0
	subq.b #8,%d0
	cmp.b #0xf0,%d0
	bcc.s 1f
	move.w %d6,%d0			| whole road inside: grass on both sides
	swap %d0
	move.w %d6,%d0
	move.l %d0,(%a4)+
	move.l %d0,(%a4)+
	move.l %d0,(%a4)+
	move.l %d0,(%a4)
	rts
1:	move.w (%a2),%d4
	rol.w #8,%d4
	move.w (%a3),%d5
	rol.w #8,%d5
	cmp.w #-48,%d4
	bge.s 8f
	cmp.w #8,%d5
	blt.s 8f
	move.w %d7,%d0			| left strip is all road
	swap %d0
	move.w %d7,%d0
	move.l %d0,(%a4)+
	move.l %d0,(%a4)+
	cmp.w #304,%d5
	bge.s 1f
	cmp.w #240,%d5
	bge.s 7f
	move.w %d6,%d0
	swap %d0
	move.w %d6,%d0
1:	move.l %d0,(%a4)+
	move.l %d0,(%a4)
	subq.l #8,%a4
	subq.l #4,%a4
	jbra WLANES
7:	subq.l #8,%a4
8:	asr.w #3,%d4
	addq.w #1,%d4			| first road word
	asr.w #3,%d5			| first word right of the road
	move.w %d6,%d0
	swap %d0
	move.w %d6,%d0
	tst.w %d4
	bpl.s 2f
	cmp.w #-4,%d4
	bgt.s 3f
	tst.w %d5
	bmi.s 3f
	move.w %d7,%d0
	swap %d0
	move.w %d7,%d0
	move.l %d0,(%a4)+
	move.l %d0,(%a4)+
	move.w %d6,%d0
	swap %d0
	move.w %d6,%d0
	bra.s 4f
2:	move.l %d0,(%a4)+
	move.l %d0,(%a4)+
	bra.s 4f
3:	move.w #-4,WW
	jbsr WWORDS
4:	cmp.w #32,%d5
	ble.s 5f
	cmp.w #36,%d5
	blt.s 6f
	cmp.w #32,%d4
	bgt.s 6f
	move.w %d7,%d0
	swap %d0
	move.w %d7,%d0
5:	move.l %d0,(%a4)+
	move.l %d0,(%a4)
	bra.s 7f
6:	move.w #32,WW
	jbsr WWORDS
7:	movea.l WSP,%a4
	| edges that reach into a strip
	move.w %d4,%d0
	addq.w #4,%d0
	cmp.w #4,%d0
	bls.s 1f
	sub.w #36,%d0
	cmp.w #4,%d0
	bhi.s 2f
1:	move.w (%a2),%d0
	rol.w #8,%d0
	movea.l 16(%a6),%a0
	asr.w #2,%d0
	bcc.s 1f
	addq.l #8,%a0
1:	st WCEN
	jbsr WEDGE
2:	move.w %d5,%d0
	addq.w #4,%d0
	cmp.w #4,%d0
	bls.s 1f
	sub.w #36,%d0
	cmp.w #4,%d0
	bhi.s 2f
1:	move.w (%a3),%d0
	rol.w #8,%d0
	movea.l 12(%a6),%a0
	asr.w #2,%d0
	bcc.s 1f
	addq.l #8,%a0
1:	subq.w #2,%d0
	st WCEN
	jbsr WEDGE
2:	| lane markings
WLANES:	move.w 24(%a6),%d5
	beq.s 9f
	subq.w #1,%d5
	movea.l %a2,%a0
3:	lea 256(%a0),%a0
	move.w (%a0),%d0
	tst.b %d0
	beq.s 4f
	jbsr WLANE
4:	dbra %d5,3b
9:	rts
| d0 = byte-swapped x of a lane mark -> strip a4. uses d0,d4
WLANE:	rol.w #8,%d0
	cmp.w #-32,%d0
	blt.s 9f
	cmp.w #288,%d0
	bge.s 9f
	asr.w #2,%d0
	scs %d4				| odd pixel
	bpl.s 1f
	addq.w #8,%d0
	bra.s 2f
1:	sub.w #56,%d0
	cmp.w #8,%d0
	blt.s 9f
2:	tst.b %d4
	bne.s 3f
	and.b #0x55,(%a4,%d0.w)
	or.b #0x08,(%a4,%d0.w)
	rts
3:	and.b #0xaa,(%a4,%d0.w)
	or.b #0x04,(%a4,%d0.w)
9:	rts
| four words from WW: road if d4 <= w < d5. a4 advances. d0 kept
WWORDS:	move.l %d0,-(%sp)
	move.w WW,%d0
	swap %d0
	move.w #3,%d0
1:	swap %d0
	cmp.w %d4,%d0
	blt.s 2f
	cmp.w %d5,%d0
	bge.s 2f
	move.w %d7,(%a4)+
	bra.s 3f
2:	move.w %d6,(%a4)+
3:	addq.w #1,%d0
	swap %d0
	dbra %d0,1b
	move.l (%sp)+,%d0
	rts
| three-byte edge sprite: d0 = column (-8..71 visible), a0 = and,or,copy,and,or  a4 strip a1 centre
WEDGE:	movem.l %d1/%a2-%a3,-(%sp)
	jbsr WCOL
	move.b (%a0)+,%d1
	and.b (%a3),%d1
	or.b (%a0)+,%d1
	move.b %d1,(%a3)
	addq.w #1,%d0
	jbsr WCOL
	move.b (%a0)+,(%a3)
	addq.w #1,%d0
	jbsr WCOL
	move.b (%a0)+,%d1
	and.b (%a3),%d1
	or.b (%a0)+,%d1
	move.b %d1,(%a3)
	movem.l (%sp)+,%d1/%a2-%a3
	rts
WCOL:	lea WDUM,%a3			| column d0 -> address a3 (dummy if not visible)
	cmp.w #-8,%d0
	blt.s 9f
	cmp.w #72,%d0
	bge.s 9f
	tst.w %d0
	bmi.s 1f
	cmp.w #64,%d0
	bge.s 2f
.ifndef WNOC
	tst.b WCEN
	beq.s 9f
	lea (%a1,%d0.w),%a3
.endif
9:	rts
1:	lea 8(%a4,%d0.w),%a3
	rts
2:	lea -56(%a4,%d0.w),%a3
	rts
| ---- hills: a3 = 22-byte row, d0.w = CPC line address, 12(a6) = 2 * first column's offset
WHILL:	movem.l %d1/%a0-%a1/%a4,-(%sp)
	jbsr WSOF
	movea.l %a4,%a1
	move.w 12(%a6),%d1
	lsr.w #1,%d1
	subq.w #8,%d1
	bpl.s 1f
	add.w #22,%d1
1:	jbsr WH8
	move.w 12(%a6),%d1
	lsr.w #1,%d1
	subq.w #2,%d1
	bpl.s 1f
	add.w #22,%d1
1:	jbsr WH8
	movem.l (%sp)+,%d1/%a0-%a1/%a4
	rts
WH8:	lea (%a3,%d1.w),%a0
	cmp.w #15,%d1
	bcc.s 1f
	.rept 8
	move.b (%a0)+,(%a1)+
	.endr
	rts
1:	move.w %d1,%d0
	sub.w #15,%d0			| 0..6: 7-d0 bytes, then 1+d0 from the row start
	add.w %d0,%d0
	jmp 2(%pc,%d0.w)
	.rept 7
	move.b (%a0)+,(%a1)+
	.endr
	movea.l %a3,%a0
	lsr.w #1,%d0
3:	move.b (%a0)+,(%a1)+
	dbra %d0,3b
	rts
| ---- solid rows (tunnels): d3 = end address of first line, d2.w colour, B lines: centre and strips
WFILLR:	movem.l %d0/%d4-%d7/%a0-%a1/%a4,-(%sp)
	move.w %d1,(%a6)
	moveq #0,%d5
	move.b (%a6),%d5
	subq.b #1,%d5
	move.w %d2,%d6
	swap %d6
	move.w %d2,%d6
	move.b 0x1645-0x8000(%a5),(%a6)
	clr.b 1(%a6)
	move.w (%a6),%d7
1:	movea.l %d3,%a0
	.rept 16
	move.l %d6,-(%a0)
	.endr
.ifdef WIDE
	move.w %d3,%d0
	sub.w #64,%d0
	jbsr WSOF
	cmpa.l #WS,%a4
	bcs.s 2f
	cmpa.l #WS+2048,%a4
	bcc.s 2f
	move.l %d6,(%a4)+
	move.l %d6,(%a4)+
	move.l %d6,(%a4)+
	move.l %d6,(%a4)
2:
.endif
	sub.w #0x800,%d3
	cmp.w %d7,%d3
	bcc.s 3f
	add.w #0x3fc0,%d3
3:	dbra %d5,1b
	movem.l (%sp)+,%d0/%d4-%d7/%a0-%a1/%a4
	and.w #255,%d1
	rts
.ifdef WIDE
| ---- tunnel side walls: D' lines (d0), d3 end address, a3 = IY
WWALL:	movem.l %d0-%d7/%a0-%a1/%a4,-(%sp)
	move.w %d0,%d5
	subq.b #1,%d5
	and.w #255,%d5
	move.b 0x4619-0x8000(%a5),%d6
	move.b %d6,(%a6)
	move.b %d6,1(%a6)
	move.w (%a6),%d6
	moveq #0,%d0
	move.b 0x4b(%a3),%d0
	subq.b #2,%d0
	add.b %d0,%d0
	not.b %d0
	subq.b #1,%d0
	lea 0x7a00-0x8000(%a5),%a0
	adda.w %d0,%a0
	move.w (%a0),%d1		| left edge
	rol.w #8,%d1
	asr.w #3,%d1
	addq.w #1,%d1
	move.w 0x300(%a0),%d2		| right edge
	rol.w #8,%d2
	asr.w #3,%d2
	move.w %d3,%d0
	sub.w #64,%d0
	jbsr WSOF
1:	cmpa.l #WS,%a4
	bcs.s 5f
	cmpa.l #WS+2048,%a4
	bcc.s 5f
	movea.l %a4,%a0
	moveq #-4,%d0
2:	cmp.w %d1,%d0
	blt.s 3f
	cmp.w %d2,%d0
	blt.s 4f
3:	move.w %d6,(%a0)
4:	addq.l #2,%a0
	addq.w #1,%d0
	bne.s 6f
	moveq #32,%d0
6:	cmp.w #36,%d0
	bne.s 2b
5:	lea -16(%a4),%a4
	dbra %d5,1b
	movem.l (%sp)+,%d0-%d7/%a0-%a1/%a4
	rts
| ---- fade masks
WFADE:	movem.l %d0-%d3/%a0-%a1,-(%sp)
	move.b 0x12fa-0x8000(%a5),1(%a6)
	move.b 0x12fb-0x8000(%a5),(%a6)
	move.l %a5,%d0
	move.w (%a6),%d0
	movea.l %d0,%a0
.ifdef HUD
	jbsr TFADE
.endif
	lea WS,%a1
	moveq #7,%d2
1:	move.b (%a0)+,(%a6)
	move.b (%a0)+,1(%a6)
	move.w (%a6),%d0
	swap %d0
	move.w (%a6),%d0
	move.l %a1,-(%sp)
	moveq #15,%d3
2:	and.l %d0,(%a1)
	and.l %d0,4(%a1)
	and.l %d0,8(%a1)
	and.l %d0,12(%a1)
	lea 128(%a1),%a1
	dbra %d3,2b
	movea.l (%sp)+,%a1
	lea 16(%a1),%a1
	dbra %d2,1b
	movem.l (%sp)+,%d0-%d3/%a0-%a1
	rts
| ---- forked road scanline. d0.w = low byte index of the edge words
WFORK:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	st WDRAW
	lea 0x7a00-0x8000(%a5),%a2
	and.w #255,%d0
	adda.w %d0,%a2
	move.b 0x4ea1-0x8000(%a5),1(%a6)
	move.b 0x4ea2-0x8000(%a5),(%a6)
	move.w (%a6),%d0
	jbsr WSOF
	| colours
	moveq #0,%d6
	btst #0,8(%a6)			| carry of the last rotate
	sne %d3
	tst.b 0x4ead-0x8000(%a5)
	bne.s 2f
	move.b 0x4eb7-0x8000(%a5),%d6
	move.b 0x4ebe-0x8000(%a5),%d7
	tst.b %d3
	beq.s 3f
	move.b 0x4eb9-0x8000(%a5),%d7
	bra.s 3f
2:	move.b 0x4ec6-0x8000(%a5),%d7
	move.b 0x4ecd-0x8000(%a5),%d6
	tst.b %d3
	beq.s 3f
	move.b 0x4ec8-0x8000(%a5),%d6
3:	move.b %d6,(%a6)
	move.b %d6,1(%a6)
	move.w (%a6),%d6
	move.b %d7,(%a6)
	move.b %d7,1(%a6)
	move.w (%a6),%d7
	move.w (%a2),%d1
	rol.w #8,%d1
	asr.w #3,%d1
	addq.w #1,%d1
	move.w 0x200(%a2),%d2
	rol.w #8,%d2
	asr.w #3,%d2
	addq.w #1,%d2
	move.w 0x300(%a2),%d3
	rol.w #8,%d3
	asr.w #3,%d3
	addq.w #1,%d3
	move.w 0x500(%a2),%d4
	rol.w #8,%d4
	asr.w #3,%d4
	movea.l %a4,%a0
	moveq #-4,%d0
1:	move.w %d6,%d5
	cmp.w %d1,%d0
	blt.s 2f
	cmp.w %d2,%d0
	blt.s 3f
2:	cmp.w %d3,%d0
	blt.s 4f
	cmp.w %d4,%d0
	bge.s 4f
3:	move.w %d7,%d5
4:	move.w %d5,(%a0)+
	addq.w #1,%d0
	bne.s 5f
	moveq #32,%d0
5:	cmp.w #36,%d0
	bne.s 1b
	clr.b WCEN
	move.w (%a2),%d0
	moveq #0,%d5
	jbsr WFE
	move.w 0x200(%a2),%d0
	moveq #1,%d5
	jbsr WFE
	move.w 0x300(%a2),%d0
	moveq #0,%d5
	jbsr WFE
	move.w 0x500(%a2),%d0
	moveq #2,%d5
	jbsr WFE
	tst.b 0x4ead-0x8000(%a5)
	beq.s 9f
	move.w 0x100(%a2),%d0
	tst.b %d0
	beq.s 6f
	jbsr WLANE
6:	move.w 0x400(%a2),%d0
	tst.b %d0
	beq.s 9f
	jbsr WLANE
9:	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
WFE:	rol.w #8,%d0
	lea 0xd700-0x8000(%a5),%a0
	moveq #0,%d4
	move.b 0x4f93-0x8000(%a5),%d4
	adda.w %d4,%a0
	asr.w #2,%d0
	bcc.s 1f
	addq.l #8,%a0
1:	sub.w %d5,%d0
	jbra WEDGE
| ---- gantry bars etc: rows of one byte value. d3 screen, d2 source, B lines
WPOST:	movem.l %d0/%d4-%d7/%a0-%a4,-(%sp)
	moveq #0,%d5
	move.b 0x253c-0x8000(%a5),%d5
	lsr.w #1,%d5
	neg.w %d5
	add.w #64,%d5			| bytes per row
	ble 9f
	move.w %d3,%d6
	and.w #63,%d6			| shifted column
	cmp.b #1,SMODE
	bne.s 1f
	moveq #8,%d0			| left strip: columns < 8
	sub.w %d6,%d0
	cmp.w %d5,%d0
	bge.s 2f
	move.w %d0,%d5
	bra.s 2f
1:	moveq #56,%d0			| right strip: columns >= 56
	sub.w %d6,%d0
	bmi.s 3f
	sub.w %d0,%d5
	move.w #56,%d6
3:	sub.w #48,%d6
2:	tst.w %d5
	ble 9f
	subq.w #1,%d5
	move.w %d3,%d0
	jbsr WSOF
	move.w %d1,(%a6)
	moveq #0,%d7
	move.b (%a6),%d7
	subq.b #1,%d7
	movea.l %d2,%a0
4:	move.b (%a0)+,%d4
	cmpa.l #WS,%a4
	bcs.s 6f
	cmpa.l #WS+2048,%a4
	bcc.s 6f
	lea (%a4,%d6.w),%a1
	move.w %d5,%d0
5:	move.b %d4,(%a1)+
	dbra %d0,5b
6:	lea -16(%a4),%a4
	dbra %d7,4b
9:	movem.l (%sp)+,%d0/%d4-%d7/%a0-%a4
	rts
| ---- sprite into a strip (and the centre if the game itself skipped the object)
| d4: 0/1 normal even/odd width, 2/3 mirrored. in/out registers as the native plotters
SPLOT:	movem.l %d5/%a0-%a4,-(%sp)
	move.w %d4,SKIND
	moveq #0,%d0
	move.w %a2,%d0
	lsl.w #2,%d4
	lea SKTAB,%a0
	adda.w %d4,%a0
	sub.w (%a0)+,%d0
	divu (%a0),%d0
	add.w %d0,%d0
	neg.w %d0
	add.w #16,%d0
	btst #0,SKIND+1
	beq.s 1f
	subq.w #1,%d0
1:	move.w %d0,%d5			| bytes per row
	move.w %d7,%d0
	btst #1,SKIND+1
	beq.s 1f
	move.w %d6,%d0
1:	move.w %d0,SLINE
	and.w #0xffc0,SLINE
	and.w #63,%d0			| col'
	move.w %d0,%d4
	btst #1,SKIND+1
	jbne SMIR
	cmp.b #1,SMODE
	bne.s 2f
	| normal, left strip
	neg.w %d0
	addq.w #8,%d0
	jbsr CLAMP			| strip count
	clr.w SIS
	move.w %d0,SNS
	move.w %d4,SPS
	move.w %d0,SIC
	sub.w %d0,%d5
	move.w %d5,SNC
	add.w %d4,%d0
	subq.w #8,%d0
	move.w %d0,SPC
	jbra SGO
2:	| normal, right strip
	neg.w %d0
	add.w #56,%d0
	jbsr CLAMP
	move.w %d0,SIS
	move.w %d0,SNC
	clr.w SIC
	sub.w %d0,%d5
	move.w %d5,SNS
	add.w %d4,%d0
	sub.w #48,%d0
	move.w %d0,SPS
	addq.w #8,%d4
	move.w %d4,SPC
	jbra SGO
SKTAB:	.dc.w 0x28bc,13,0x2968,13,0x2a19,19,0x2af7,19
CLAMP:	tst.w %d0			| d0 -> 0..d5
	bpl.s 1f
	moveq #0,%d0
1:	cmp.w %d5,%d0
	ble.s 2f
	move.w %d5,%d0
2:	rts
SMIR:	cmp.b #1,SMODE
	bne.s 2f
	| mirrored, left strip
	subq.w #7,%d0
	jbsr CLAMP
	move.w %d0,SIS
	move.w %d0,SNC
	clr.w SIC
	sub.w %d0,%d5
	move.w %d5,SNS
	move.w %d4,%d5
	sub.w %d0,%d5
	move.w %d5,SPS
	subq.w #8,%d4
	move.w %d4,SPC
	jbra SGO
2:	| mirrored, right strip
	sub.w #55,%d0
	jbsr CLAMP
	clr.w SIS
	move.w %d0,SNS
	move.w %d0,SIC
	sub.w %d0,%d5
	move.w %d5,SNC
	move.w %d4,%d5
	sub.w #48,%d5
	move.w %d5,SPS
	sub.w %d0,%d4
	addq.w #8,%d4
	move.w %d4,SPC
SGO:	tst.b PLOTC
	bne.s 1f
	clr.w SNC
1:	move.w SNS,%d0
	or.w SNC,%d0
	bne.s 1f
	| nothing visible here: just step the pointers
	move.w %d1,(%a6)
	moveq #0,%d5
	move.b (%a6),%d5
	subq.b #1,%d5
	move.b 0x1645-0x8000(%a5),(%a6)
	clr.b 1(%a6)
	move.w (%a6),%d4
	move.w SLINE,%d0
	sub.w %d2,%d3
2:	add.w %d2,%d3
	sub.w #0x800,%d0
	cmp.w %d4,%d0
	bcc.s 3f
	add.w #0x3fc0,%d0
3:	dbra %d5,2b
	jbra SFIN
1:	move.w SLINE,%d0
	jbsr WSOF
	movea.l %a4,%a3
	lea 0x8700-0x8000(%a5),%a4
	lea 0x8600-0x8000(%a5),%a2
	move.w %d1,(%a6)
	moveq #0,%d0
	move.b (%a6),%d0
	subq.b #1,%d0
	move.w %d0,SCNT
SROW:	move.w SNS,%d5
	ble.s 3f
	cmpa.l #WS,%a3
	bcs.s 3f
	cmpa.l #WS+2048,%a3
	bcc.s 3f
	movea.l %d3,%a0
	adda.w SIS,%a0
	movea.l %a3,%a1
	adda.w SPS,%a1
	jbsr SRUN
3:	move.w SNC,%d5
	ble.s 4f
	movea.l %d3,%a0
	adda.w SIC,%a0
	move.l %a5,%d0
	move.w SLINE,%d0
	add.w SPC,%d0
	movea.l %d0,%a1
	jbsr SRUN
4:	lea -16(%a3),%a3
	move.b 0x1645-0x8000(%a5),(%a6)
	clr.b 1(%a6)
	move.w SLINE,%d0
	sub.w #0x800,%d0
	cmp.w (%a6),%d0
	bcc.s 6f
	add.w #0x3fc0,%d0
6:	move.w %d0,SLINE
	subq.w #1,SCNT
	jbmi SFIN
	add.w %d2,%d3
	jbra SROW
SFIN:	| final screen pointer, same column
	btst #1,SKIND+1
	bne.s 6f
	and.w #63,%d7
	or.w %d0,%d7
	bra.s 7f
6:	and.w #63,%d6
	or.w %d0,%d6
7:	and.w #255,%d1
	and.w #0xfffe,6(%a6)
	movem.l (%sp)+,%d5/%a0-%a4
	rts
SRUN:	subq.w #1,%d5
	moveq #0,%d0
	btst #1,SKIND+1
	bne.s 2f
1:	move.b (%a0)+,%d0
	move.b (%a4,%d0.w),%d4
	and.b (%a1),%d4
	or.b %d0,%d4
	move.b %d4,(%a1)+
	dbra %d5,1b
	rts
2:	addq.l #1,%a1
3:	move.b (%a0)+,%d0
	move.b (%a2,%d0.w),%d0
	move.b (%a4,%d0.w),%d4
	and.b -(%a1),%d4
	or.b %d0,%d4
	move.b %d4,(%a1)
	dbra %d5,3b
	rts
| ---- add d4 to the little endian word at a0
ADDLE:	move.b (%a0),1(%a6)
	move.b 1(%a0),(%a6)
	add.w %d4,(%a6)
	move.b 1(%a6),(%a0)
	move.b (%a6),1(%a0)
	rts
| ---- roadside object of the current segment: d0 = 1/2 which side, a2 = x table, d3 = type pointer, B = segment
WOBJ:	movea.l %d3,%a0
	tst.b (%a0)
	bne.s 1f
	clr.b DRAWN
	rts
1:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	move.l 6(%a6),-(%sp)
	move.w %d0,OSIDE
	tst.b DRAWN
	seq PLOTC
.ifdef WNOC
	clr.b PLOTC
.endif
	movea.l %d3,%a0
	moveq #0,%d5
	move.b (%a0),%d5
	jbeq OEND
	sf OPOST
	move.w (%a2),%d6
	rol.w #8,%d6			| signed x
	cmp.w #2,%d0
	bne.s 1f
	cmp.b #2,%d5
	bne.s 1f
	st OPOST
	clr.b PLOTC
1:	| handler and data from the level's table
	move.l %a5,%d0
	move.b 0x5bce-0x8000(%a5),1(%a6)
	move.b 0x5bcf-0x8000(%a5),(%a6)
	cmp.w #1,OSIDE
	beq.s 2f
	move.b 0x5bd4-0x8000(%a5),1(%a6)
	move.b 0x5bd5-0x8000(%a5),(%a6)
2:	move.w (%a6),%d0
	move.w %d5,%d4
	lsl.w #3,%d4
	sub.w %d5,%d4
	add.w %d4,%d0
	movea.l %d0,%a0
	move.b (%a0)+,ODATA+1
	move.b (%a0)+,ODATA
	move.b (%a0)+,OHAND+1
	move.b (%a0)+,OHAND
	move.w %d6,OX
	| which strips can this object reach at its distance?
	move.w %d1,(%a6)
	moveq #0,%d0
	move.b (%a6),%d0
	lsl.w #2,%d0
	cmp.w #1,OSIDE
	beq.s 5f
	add.w #84,%d0
5:	lea REACH,%a1
	adda.w %d0,%a1
	tst.b OPOST
	bne.s 3f
	cmp.w #-32,%d6
	blt.s 4f
	move.w (%a1),%d0
	add.w %d6,%d0
	bpl.s 4f
3:	move.l %a1,-(%sp)
	moveq #1,%d0
	jbsr OPASS4
	movea.l (%sp)+,%a1
	move.w OX,%d6
4:	tst.b OPOST
	bne.s 3f
	cmp.w #288,%d6
	jbge OEND
	add.w 2(%a1),%d6
	cmp.w #256,%d6
	jble OEND
3:	moveq #2,%d0
	jbsr OPASS
OEND:	clr.b SMODE
	clr.b DRAWN
	move.l (%sp)+,6(%a6)
	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
OPASS4:	move.b %d0,SMODE
	movem.l 12(%sp),%d0-%d7/%a0-%a4
	bra.s 9f
OPASS:	move.b %d0,SMODE
	movem.l 8(%sp),%d0-%d7/%a0-%a4	| registers of the caller (past return address and flags)
9:	move.l %a2,OIX
	moveq #32,%d4
	cmp.b #1,SMODE
	beq.s 1f
	moveq #-32,%d4
1:	movea.l %a2,%a0
	jbsr ADDLE
	tst.b OPOST
	beq.s 2f
	lea -2(%a2),%a0
	jbsr ADDLE
2:	move.w ODATA,%d2
	move.w OHAND,%d0
	move.w %d0,%d3
	move.w #OPRET-ST,-(%sp)
	cmp.w #0x25d9,%d0
	jbeq XC_25d9
	cmp.w #0x25d4,%d0
	jbeq XC_25d4
	cmp.w #0x26ba,%d0
	jbeq XC_26ba
	cmp.w #0x26b5,%d0
	jbeq XC_26b5
	cmp.w #0x2723,%d0
	jbeq XC_2723
	cmp.w #0x26e0,%d0
	jbeq XC_26e0
	cmp.w #0x2474,%d0
	jbeq XC_2474
	addq.l #2,%sp
OPRET:	moveq #-32,%d4
	cmp.b #1,SMODE
	beq.s 1f
	moveq #32,%d4
1:	movea.l OIX,%a0
	jbsr ADDLE
	tst.b OPOST
	beq.s 2f
	movea.l OIX,%a0
	subq.l #2,%a0
	jbsr ADDLE
2:	rts
| ---- traffic (and the helicopter) in this segment
WCAR:	tst.b 0x1757-0x8000(%a5)
	bne.s 1f
	tst.b 0x23c8-0x8000(%a5)
	bne.s 1f
	rts
1:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	move.l 6(%a6),-(%sp)
	clr.b PLOTC
	move.w %d1,(%a6)
	move.b (%a6),%d5		| segment
	tst.b 0x1757-0x8000(%a5)
	jbeq WHELI
	move.b 0x363b-0x8000(%a5),1(%a6)
	move.b 0x363c-0x8000(%a5),(%a6)
	move.l %a5,%d0
	move.w (%a6),%d0
	movea.l %d0,%a0
	cmp.b (%a0),%d5
	jbne WHELI
	| which strips could be touched?
	lea 0x16ba-0x8000(%a5),%a0
	moveq #5,%d0
	moveq #0,%d7
1:	move.b (%a0),1(%a6)
	move.b 1(%a0),(%a6)
	move.w (%a6),%d6
	cmp.w #288,%d6
	bge.s 2f
	cmp.w #160,%d6
	blt.s 3f
	bset #2,%d7
3:	tst.w %d6
	bpl.s 2f
	cmp.w #-160,%d6
	blt.s 2f
	bset #1,%d7
2:	lea 20(%a0),%a0
	dbra %d0,1b
	move.w %d7,OCARS
	btst #1,%d7
	beq.s 4f
	moveq #1,%d0
	jbsr CPASS
4:	btst #2,OCARS+1
	jbeq WHELI
	moveq #2,%d0
	jbsr CPASS
WHELI:	cmp.b #0xcd,0x23c8-0x8000(%a5)
	bne.s 9f
	movem.l 4(%sp),%d0-%d7/%a0-%a4
	move.w %d1,(%a6)
	cmp.b #3,(%a6)
	bne.s 9f
	moveq #1,%d0
	jbsr HPASS
	moveq #2,%d0
	jbsr HPASS
9:	clr.b SMODE
	clr.b DRAWN
	move.l (%sp)+,6(%a6)
	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
CSHIFT:	lea 0x16ba-0x8000(%a5),%a0
	moveq #5,%d0
1:	jbsr ADDLE
	lea 20(%a0),%a0
	dbra %d0,1b
	rts
CPASS:	move.b %d0,SMODE
	movem.l 8(%sp),%d0-%d7/%a0-%a4
	move.b 0x1757-0x8000(%a5),CSAVE
	move.b 0x363b-0x8000(%a5),CSAVE+1
	move.b 0x363c-0x8000(%a5),CSAVE+2
	move.b 0x533a-0x8000(%a5),CSAVE+3
	move.b 0x5347-0x8000(%a5),CSAVE+4
	move.b 0x5354-0x8000(%a5),CSAVE+5
	moveq #32,%d4
	cmp.b #1,SMODE
	beq.s 1f
	moveq #-32,%d4
1:	jbsr CSHIFT
	move.w #CPRET-ST,-(%sp)
	jbra XC_363a
CPRET:	moveq #-32,%d4
	cmp.b #1,SMODE
	beq.s 1f
	moveq #32,%d4
1:	jbsr CSHIFT
	move.b CSAVE,0x1757-0x8000(%a5)
	move.b CSAVE+1,0x363b-0x8000(%a5)
	move.b CSAVE+2,0x363c-0x8000(%a5)
	move.b CSAVE+3,0x533a-0x8000(%a5)
	move.b CSAVE+4,0x5347-0x8000(%a5)
	move.b CSAVE+5,0x5354-0x8000(%a5)
	rts
HPASS:	move.b %d0,SMODE
	movem.l 8(%sp),%d0-%d7/%a0-%a4
	moveq #32,%d4
	cmp.b #1,SMODE
	beq.s 1f
	moveq #-32,%d4
1:	lea 0x3202-0x8000(%a5),%a0
	jbsr ADDLE
	move.w #HPRET-ST,-(%sp)
	jbra XC_31ac
HPRET:	moveq #-32,%d4
	cmp.b #1,SMODE
	beq.s 1f
	moveq #32,%d4
1:	lea 0x3202-0x8000(%a5),%a0
	jbra ADDLE
	.macro XC a
XC_\a:
	.if GL_\a
	exg %d1,%d5
	exg %d2,%d6
	exg %d3,%d7
	.endif
	jbra L\a
	.endm
	XC 25d9
	XC 25d4
	XC 26ba
	XC 26b5
	XC 2723
	XC 26e0
	XC 2474
	XC 363a
	XC 31ac
	.include "reach.s"
.endif
.ifdef HUD
	.include "hud.s"
.endif
