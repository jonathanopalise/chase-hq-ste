| ---------------------------------------------------------------------------
| read-outs. The top SKL lines have a layer of their own over the sky: NHM = see-through pixels, NHC = colours (four
| planes, laid out as on the screen), NHG = which 16-pixel groups hold anything. See-through pixels have the sky's colour 5 in
| NHC, so that a changed group can go to the screen in one blit. It is only written where a character
| changes, and each change is put on a list for each screen (HQ0, HQ1, HQ2: place in the layer, lines; HQN = how many). The glyphs come from mkhud.py.
| Colours 12, 13, 14 belong to the road, but not above the horizon: there they are yellow, red and orange
| ---------------------------------------------------------------------------
SKL = 72
ALLG = 0xfffff000
HWHT = 2
HYEL = 12
HRED = 13
HORG = 14
HMSY = 50				| line of the radio messages
HINIT:	lea HVARS,%a0
	move.w #(HVEND-HVARS)/4-1,%d0
1:	clr.l (%a0)+
	dbra %d0,1b
	st HALL0
	st HALL0+2
	st HALL0+4
	moveq #-1,%d0
	move.w %d0,HDST
	move.w %d0,HTME
	move.w %d0,HSPE
	lea NHM,%a0
	move.w #2880/4-1,%d0
1:	move.l #-1,(%a0)+
	dbra %d0,1b
	lea NHC,%a0
	move.w #11520/4-1,%d0
1:	move.l #0xffff0000,(%a0)+
	dbra %d0,1b
	lea HLAB,%a0			| what never changes
	jbra 3f
2:	move.w (%a0)+,%d1
	move.w (%a0)+,%d3
4:	moveq #0,%d2
	move.b (%a0)+,%d2
	jbeq 5f
	jbsr HCHR
	addq.w #1,%d0
	jbra 4b
5:	move.l %a0,%d1
	addq.l #1,%d1
	bclr #0,%d1
	movea.l %d1,%a0
3:	move.w (%a0)+,%d0
	jbpl 2b
	lea HKMH,%a0
	moveq #36,%d0
	moveq #24,%d1
	moveq #HORG,%d3
	moveq #3,%d4
6:	moveq #16,%d2
	jbsr HCEL
	lea 32(%a0),%a0
	addq.w #1,%d0
	dbra %d4,6b
	rts
HLAB:	.dc.w 1,8,HYEL			| column (of 8 pixels), line, colour
	.asciz "HIGH SCORE"
	.balign 2
	.dc.w 1,24,HYEL
	.asciz "SCORE"
	.balign 2
	.dc.w 18,8,HRED
	.asciz "TIME"
	.balign 2
	.dc.w 24,8,HYEL
	.asciz "DISTANCE"
	.balign 2
	.dc.w 24,24,HYEL
	.asciz "SPEED"
	.balign 2
	.dc.w -1
| small character d2.b at column d0, line d1, in colour d3
HCHR:	movem.l %d2/%a0,-(%sp)
	and.w #127,%d2
	sub.w #32,%d2
	jbcc 1f
	moveq #0,%d2
1:	and.w #63,%d2
	lsl.w #4,%d2
	lea HSML,%a0
	adda.w %d2,%a0
	moveq #8,%d2
	jbsr HCEL
	movem.l (%sp)+,%d2/%a0
	rts
| one column of a glyph into the layer: a0 = its bytes, d0 = column, d1 = line, d2 = lines, d3 = colour
HCEL:	movem.l %d0-%d7/%a0-%a5,-(%sp)
	lea NHM,%a2
	move.w %d1,%d4
	mulu #40,%d4
	adda.w %d4,%a2
	lsl.w #2,%d4
	lea NHC,%a1
	adda.w %d4,%a1
	adda.w %d0,%a2
	move.w %d0,%d4
	lsr.w #1,%d4
	move.l #0x80000000,%d5
	lsr.l %d4,%d5			| the group's flag
	lsl.w #3,%d4
	adda.w %d4,%a1
	movea.l %a2,%a5
	btst #0,%d0
	jbeq 1f
	addq.l #1,%a1
	subq.l #1,%a5
1:	jbsr HPUSH
	lsl.w #2,%d1
	lea NHG,%a4
	adda.w %d1,%a4
	subq.w #1,%d2
2:	move.b (%a0)+,(%a2)
	move.b (%a0)+,%d6
	move.b (%a2),%d7
	btst #0,%d3
	beq.s 3f
	or.b %d6,%d7
3:	move.b %d7,(%a1)
	moveq #0,%d7
	btst #1,%d3
	beq.s 3f
	move.b %d6,%d7
3:	move.b %d7,2(%a1)
	move.b (%a2),%d7
	btst #2,%d3
	beq.s 3f
	or.b %d6,%d7
3:	move.b %d7,4(%a1)
	moveq #0,%d7
	btst #3,%d3
	beq.s 3f
	move.b %d6,%d7
3:	move.b %d7,6(%a1)
	or.l %d5,(%a4)
	cmp.w #-1,(%a5)
	bne.s 4f
	eor.l %d5,(%a4)			| nothing left in this group
4:	addq.l #4,%a4
	lea 40(%a5),%a5
	lea 40(%a2),%a2
	lea 160(%a1),%a1
	dbra %d2,2b
	movem.l (%sp)+,%d0-%d7/%a0-%a5
	rts
| a change goes on every screen's list: column d0, line d1, d2 lines
HQMAX = 40
HPUSH:	movem.l %d0-%d3/%a0-%a1,-(%sp)
	lsr.w #1,%d0
	lsl.w #3,%d0
	mulu #160,%d1
	add.w %d0,%d1
	swap %d1
	move.w %d2,%d1			| place, lines
	lea HQ0,%a0
	lea HQN0,%a1
	move.w NSCN,%d3
	subq.w #1,%d3
1:	move.w (%a1),%d0
	jbeq 2f
	cmp.w #HQMAX,%d0
	jbcc 4f
	add.w %d0,%d0
	add.w %d0,%d0
	cmp.l -4(%a0,%d0.w),%d1		| the other half of the same group
	beq.s 4f
	bra.s 3f
2:	add.w %d0,%d0
	add.w %d0,%d0
3:	move.l %d1,(%a0,%d0.w)
	addq.w #1,(%a1)
	cmp.w #HQMAX,(%a1)
	bne.s 4f
	st HALL0-HQN0(%a1)		| too many: everything
4:	lea HQ1-HQ0(%a0),%a0
	addq.l #2,%a1
	dbra %d3,1b
	movem.l (%sp)+,%d0-%d3/%a0-%a1
	rts
| to one screen (a1) what has changed, on black (tunnel, briefing); on blue NHNEW does it. d5.b <> 0: everything
HQDO:	movem.l %d0-%d4/%d6/%a0/%a2-%a5,-(%sp)
	jbsr HQLST
	jbeq 5f
	moveq #0,%d0			| everything: 20 columns
2:	move.w #SKL,%d2
	jbsr HQ1E
	addq.w #8,%d0
	cmp.w #160,%d0
	jbne 2b
	jbra 9f
4:	move.w (%a5)+,%d0
	move.w (%a5)+,%d2
	jbsr HQ1E
5:	dbra %d4,4b
9:	movem.l (%sp)+,%d0-%d4/%d6/%a0/%a2-%a5
	rts
| this screen's list: -> a5, d4 = entries; d5.b and the flags: everything? d6 changed. The list is empty afterwards
HQLST:	lea HQ0,%a5
	lea HQN0,%a4
	move.w CUR,%d4
	add.w %d4,%d4
	adda.w %d4,%a4
	mulu #(HQ1-HQ0)/2,%d4
	adda.w %d4,%a5
1:	move.w (%a4),%d4
	clr.w (%a4)
	move.b HALL0-HQN0(%a4),%d6
	clr.b HALL0-HQN0(%a4)
	or.b %d6,%d5
	rts
HQ1E:	lea NHC,%a2
	adda.w %d0,%a2
	lea (%a1,%d0.w),%a3
	move.w %d0,%d1
	lsr.w #2,%d1
	lea NHM,%a0
	adda.w %d1,%a0
	subq.w #1,%d2
1:	move.w (%a0),%d3
	swap %d3
	move.w (%a0),%d3
	not.l %d3
	move.l (%a2),%d1
	and.l %d3,%d1
	move.l %d1,(%a3)
	and.l 4(%a2),%d3
	move.l %d3,4(%a3)
	lea 40(%a0),%a0
	lea 160(%a2),%a2
	lea 160(%a3),%a3
	dbra %d2,1b
	rts
| one character for another at column d0, line d1: nothing to do but the pixels. d2.b = character, d3 = white or red
HFST:	movem.l %d0-%d2/%d4/%a0-%a2,-(%sp)
	and.w #127,%d2
	sub.w #32,%d2
	lsl.w #4,%d2
	lea HSML,%a0
	adda.w %d2,%a0
	moveq #8,%d2
	jbsr HPUSH
	mulu #40,%d1
	lea NHM,%a2
	adda.w %d1,%a2
	adda.w %d0,%a2
	lsl.w #2,%d1
	lea NHC,%a1
	adda.w %d1,%a1
	lsr.w #1,%d0
	bcc.s 1f
	addq.l #1,%a1
1:	lsl.w #3,%d0
	adda.w %d0,%a1
	cmp.w #HWHT,%d3
	jbne 3f
L = 0
	.rept 8
	move.b (%a0)+,%d4
	move.b %d4,40*L(%a2)
	move.b %d4,160*L(%a1)
	move.b %d4,160*L+4(%a1)
	move.b (%a0)+,160*L+2(%a1)
L = L+1
	.endr
	movem.l (%sp)+,%d0-%d2/%d4/%a0-%a2
	rts
3:
L = 0
	.rept 8
	move.b (%a0)+,%d1
	move.b %d1,40*L(%a2)
	move.b (%a0)+,%d4
	move.b %d4,160*L+6(%a1)
	or.b %d1,%d4
	move.b %d4,160*L(%a1)
	move.b %d4,160*L+4(%a1)
L = L+1
	.endr
	movem.l (%sp)+,%d0-%d2/%d4/%a0-%a2
	rts
| the same for a digit two columns wide (d0 even): d2.w = digit 0..9, d5 = lines, a4 = its rows ready to write
HFWT:	movem.l %d0-%d2/%d5/%a0-%a2,-(%sp)
	mulu %d5,%d2
	mulu #10,%d2
	lea (%a4,%d2.w),%a0
	move.w %d5,%d2
	jbsr HPUSH
	mulu #40,%d1
	lea NHM,%a2
	adda.w %d1,%a2
	adda.w %d0,%a2
	lsl.w #2,%d1
	lea NHC,%a1
	adda.w %d1,%a1
	lsl.w #2,%d0
	adda.w %d0,%a1
	subq.w #1,%d5
1:	move.w (%a0)+,(%a2)
	move.l (%a0)+,(%a1)
	move.l (%a0)+,4(%a1)
	lea 40(%a2),%a2
	lea 160(%a1),%a1
	dbra %d5,1b
9:	movem.l (%sp)+,%d0-%d2/%d5/%a0-%a2
	rts
| characters a0.. (d4 of them) where they differ from the ones shown (a1..), from column d0 on
HFLD:	subq.w #1,%d4
1:	move.b (%a0)+,%d2
	cmp.b (%a1)+,%d2
	beq.s 2f
	move.b -1(%a1),%d5
	move.b %d2,-1(%a1)
	cmp.b #33,%d5			| from or to a space takes longer
	bcs.s 3f
	cmp.b #33,%d2
	bcs.s 3f
	jbsr HFST
	bra.s 2f
3:	jbsr HCHR
2:	addq.w #1,%d0
	dbra %d4,1b
	rts
| the same for digits two columns wide: a2 = their glyphs, a4 = the same by rows, d5 = lines
HFLW:	subq.w #1,%d4
1:	moveq #0,%d2
	move.b (%a0)+,%d2
	cmp.b (%a1)+,%d2
	beq.s 3f
	move.b -1(%a1),%d6
	move.b %d2,-1(%a1)
	cmp.b #33,%d6
	bcs.s 4f
	cmp.b #33,%d2
	bcs.s 4f
	sub.w #48,%d2
	jbsr HFWT
	bra.s 3f
4:	move.l %a0,-(%sp)
	lea HNONE,%a0
	sub.w #48,%d2
	bcs.s 2f
	mulu %d5,%d2
	lsl.w #2,%d2
	lea (%a2,%d2.w),%a0
2:	move.w %d5,%d2
	jbsr HCEL
	addq.w #1,%d0
	adda.w %d5,%a0
	adda.w %d5,%a0
	jbsr HCEL
	subq.w #1,%d0
	movea.l (%sp)+,%a0
3:	addq.w #2,%d0
	dbra %d4,1b
	rts
HNONE:	.rept 48
	.byte 255,0
	.endr
| d0 = decimal digits, d1 of them, first one in the top four bits -> characters at a0, without leading zeros
HBCD:	subq.w #1,%d1
	moveq #32,%d3
1:	rol.l #4,%d0
	moveq #15,%d2
	and.b %d0,%d2
	bne.s 2f
	tst.w %d1
	bne.s 3f
2:	moveq #48,%d3
3:	add.b %d3,%d2
	move.b %d2,(%a0)+
	dbra %d1,1b
	rts
| d0.w = number below 10000 -> its four digits in the top half of d0
HDEC:	movem.l %d1-%d2,-(%sp)
	moveq #0,%d1
	moveq #3,%d2
	and.l #0xffff,%d0
1:	divu #10,%d0
	swap %d0
	or.b %d0,%d1
	ror.w #4,%d1
	clr.w %d0
	swap %d0
	dbra %d2,1b
	move.l %d1,%d0
	swap %d0
	movem.l (%sp)+,%d1-%d2
	rts
| bring the layer up to date with the game's numbers. a5 = RAM+$8000
HUDUP:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	lea HSTR,%a0
	move.b 0x164b-0x8000(%a5),%d0	| score: eight digits, lowest pair first
	lsl.l #8,%d0
	move.b 0x164a-0x8000(%a5),%d0
	lsl.l #8,%d0
	move.b 0x1649-0x8000(%a5),%d0
	lsl.l #8,%d0
	move.b 0x1648-0x8000(%a5),%d0
	tst.b HSHN			| nothing shown yet
	jbeq 1f
	cmp.l HSCO,%d0
	jbeq HUD3
1:	move.l %d0,HSCO
	cmp.l HHIGH,%d0
	jbls 1f
	move.l %d0,HHIGH
1:	moveq #8,%d1
	jbsr HBCD
	lea HSTR,%a0
	lea HSHN,%a1
	moveq #8,%d0
	moveq #32,%d1
	moveq #HWHT,%d3
	moveq #8,%d4
	jbsr HFLD
	lea HSTR+8,%a0			| high score
	move.l HHIGH,%d0
	moveq #8,%d1
	jbsr HBCD
	lea HSTR+8,%a0
	lea HSHN+8,%a1
	moveq #8,%d0
	moveq #16,%d1
	moveq #HWHT,%d3
	moveq #8,%d4
	jbsr HFLD
HUD3:	move.b 0x1762-0x8000(%a5),%d0	| points just won, while their timer runs
	move.b HPTS,%d1
	move.b %d0,HPTS
	or.b %d1,%d0
	or.b 0x1761-0x8000(%a5),%d0
	jbeq HUD4
	lea HSTR+16,%a0
	move.l #0x20202020,(%a0)+
	move.l #0x20202020,(%a0)+
	tst.b 0x1762-0x8000(%a5)
	jbeq 3f
	move.l %a5,%d0
	move.b 0x21de-0x8000(%a5),(%a6)
	move.b 0x21dd-0x8000(%a5),1(%a6)
	move.w (%a6),%d0
	movea.l %d0,%a1
	moveq #-1,%d2
1:	addq.w #1,%d2
	tst.b (%a1)+			| to its end
	bmi.s 2f
	cmp.w #7,%d2
	bne.s 1b
2:	moveq #15,%d0
	and.b -(%a1),%d0
	add.b #48,%d0
	move.b %d0,-(%a0)
	dbra %d2,2b
3:	lea HSTR+16,%a0
	lea HSHN+16,%a1
	moveq #8,%d0
	moveq #40,%d1
	moveq #HRED,%d3
	moveq #8,%d4
	jbsr HFLD
HUD4:	lea HSTR+24,%a0			| distance
	moveq #0,%d0
	move.b 0x16c9-0x8000(%a5),%d0
	lsl.w #8,%d0
	move.b 0x16b9-0x8000(%a5),%d0
	cmp.w #9999,%d0
	jbls 1f
	move.w #9999,%d0
1:	cmp.w HDST,%d0
	jbeq HUD5
	move.w %d0,HDST
	jbsr HDEC
	moveq #4,%d1
	jbsr HBCD
	lea HSTR+24,%a0
	lea HSHN+24,%a1
	moveq #33,%d0
	moveq #8,%d1
	moveq #HWHT,%d3
	moveq #4,%d4
	jbsr HFLD
HUD5:	lea HSTR+28,%a0			| time: two digits
	moveq #0,%d0
	move.b 0x16a8-0x8000(%a5),%d0
	cmp.w HTME,%d0
	jbeq HUD6
	move.w %d0,HTME
	ror.l #8,%d0
	moveq #2,%d1
	jbsr HBCD
	lea HSTR+28,%a0
	lea HSHN+28,%a1
	lea HTIM,%a2
	lea HTIW,%a4
	moveq #18,%d0
	moveq #17,%d1
	moveq #HYEL,%d3
	moveq #2,%d4
	moveq #22,%d5
	jbsr HFLW
HUD6:	lea HSTR+30,%a0			| speed: 0.82 of the game's
	move.b 0x177f-0x8000(%a5),(%a6)
	move.b 0x177e-0x8000(%a5),1(%a6)
	move.w (%a6),%d0
	cmp.w HSPE,%d0
	jbeq HUD7
	move.w %d0,HSPE
	mulu #82,%d0
	divu #100,%d0
	jbsr HDEC
	lsl.l #4,%d0
	moveq #3,%d1
	jbsr HBCD
	lea HSTR+30,%a0
	lea HSHN+30,%a1
	lea HSPD,%a2
	lea HSPW,%a4
	moveq #30,%d0
	moveq #24,%d1
	moveq #HORG,%d3
	moveq #3,%d4
	moveq #16,%d5
	jbsr HFLW
HUD7:	tst.b HMSGD			| radio message
	jbeq 9f
	clr.b HMSGD
	lea HLINE,%a0
	moveq #9,%d0
1:	move.l #0x20202020,(%a0)+
	dbra %d0,1b
	lea HLINE,%a0
	moveq #40,%d0
	sub.w HMSGT,%d0
	bpl.s 2f
	moveq #0,%d0
2:	lsr.w #1,%d0
	adda.w %d0,%a0
	lea HMSG,%a1
	move.w HMSGL,%d0
	jbra 4f
3:	move.b (%a1)+,(%a0)+
4:	dbra %d0,3b
	lea HLINE,%a0
	lea HLSHN,%a1
	moveq #0,%d0
	moveq #HMSY,%d1
	moveq #HWHT,%d3
	moveq #40,%d4
	jbsr HFLD
9:	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
| the game's radio: a letter arrives (called from 1f23). d0.b = its place, DE = letter in the top half, HL -> it in the text
HRAD:	movem.l %d0-%d1/%a0-%a1,-(%sp)
	and.w #255,%d0
	cmp.w #39,%d0
	jbcc 9f
	tst.w %d0
	jbne 3f
	movea.l %d3,%a1			| first one: how long will it be
	moveq #0,%d1
2:	addq.w #1,%d1
	tst.b (%a1)+
	bpl.s 2b
	move.w %d1,HMSGT
3:	lea HMSG,%a0
	move.w %d2,(%a6)
	move.b (%a6),%d1
	and.b #127,%d1
	move.b %d1,(%a0,%d0.w)
	addq.w #1,%d0
	move.w %d0,HMSGL
	st HMSGD
9:	movem.l (%sp)+,%d0-%d1/%a0-%a1
	rts
.ifndef NATS
| the layer on a black screen (briefing): a1 = screen, moved past it
HUDBR:	move.w %d5,-(%sp)
	moveq #0,%d5
	jbsr HQDO
	move.w (%sp)+,%d5
	lea SKL*160(%a1),%a1
	rts
| one column of a glyph straight onto the screen, d2 lines: a0 = its bytes, a1 = screen. White
HSCW:	subq.w #1,%d2
1:	move.b (%a0)+,%d3
	and.b %d3,(%a1)
	and.b %d3,4(%a1)
	and.b %d3,6(%a1)
	and.b 2(%a1),%d3
	or.b (%a0)+,%d3
	move.b %d3,2(%a1)
	lea 160(%a1),%a1
	dbra %d2,1b
	rts
| column d0, line d1 -> a1 = screen address
HSAD:	movem.l %d0-%d1,-(%sp)
	movea.l NSCR,%a1
	mulu #160,%d1
	adda.l %d1,%a1
	lsr.w #1,%d0
	bcc.s 1f
	addq.l #1,%a1
1:	lsl.w #3,%d0
	adda.w %d0,%a1
	movem.l (%sp)+,%d0-%d1
	rts
| the bottom corners (hook 216b): HTURB turbos left, and the stage. Colour 11 is red down there
HBOTY = 184
NBOT:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	moveq #0,%d6
	move.b HTURB,%d6
	jbeq 3f
	moveq #8,%d0
	move.w %d6,%d1
	lsl.w #4,%d1
	addq.w #8,%d1
	move.w #HBOTY+1,%d2
	moveq #14,%d3
	jbsr NRPX
	moveq #1,%d0
	move.w #HBOTY+1,%d1
	jbra 2f
1:	lea HTRB,%a0
	jbsr HSAD
	moveq #14,%d2
	jbsr HSCW
	addq.w #1,%d0
	jbsr HSAD
	moveq #14,%d2
	jbsr HSCW
	addq.w #1,%d0
2:	dbra %d6,1b
3:	move.w #256,%d0
	move.w #312,%d1
	move.w #HBOTY,%d2
	moveq #8,%d3
	jbsr NRPX
	moveq #32,%d0
	move.w #HBOTY,%d1
	jbsr HSAD
	lea HSTGW,%a0
	moveq #7,%d6
4:	.rept 3
	move.l (%a0)+,%d2
	move.l (%a1),%d3
	and.l %d2,%d3
	or.l (%a0)+,%d3
	move.l %d3,(%a1)+
	and.l (%a1),%d2
	or.l (%a0)+,%d2
	move.l %d2,(%a1)+
	.endr
	lea 160-24(%a1),%a1
	dbra %d6,4b
	addq.w #5,%d0
	moveq #0,%d2
	move.b 0x164d-0x8000(%a5),%d2
	cmp.w #10,%d2
	jbcc 9f
	lsl.w #4,%d2
	lea HSML+16*16,%a0
	adda.w %d2,%a0
	addq.w #1,%d0
	jbsr HSAD
	moveq #8,%d2
	jbsr HSCW
9:	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
.endif
| ---------------------------------------------------------------- captions
| (hook at 13b2) A' = 1 normal, 2 double height; DE = screen offset; HL -> text, bit 7 ends it. HL is moved past it
CAPT:	cmp.w #0x1227,%d3		| OK! PULL OVER CREEP!: not shown when there is speech
	bne.s 1f
	jbsr SPON
	beq.s 1f
	add.w #20,%d3			| (the game goes on behind the text)
	rts
1:	movem.l %d0-%d2/%d5-%d7/%a0-%a4,-(%sp)
	moveq #0,%d0
	move.b 8(%a6),%d0		| (it is in A')
	move.w %d0,CKIND
	move.w %d2,%d4
	and.w #63,%d4
	addq.w #1,%d4
	move.w %d4,CCOL
	move.w %d2,%d4
	lsr.w #8,%d4
	lsr.w #3,%d4
	and.w #7,%d4
	and.w #0x7c0,%d2
	lsr.w #3,%d2
	add.w %d2,%d4
	sub.w #64-SKL,%d4		| screen line
	move.w %d4,CLINE
.ifndef NATS
	tst.b SKYF
	jbeq CAPTO
	| over the road: in the sky, centred, one row for each line of the original
	movea.l %d3,%a0
	moveq #0,%d5			| length
	cmp.w #2,%d0
	seq %d6				| large letters? there are no others of that size
1:	addq.w #1,%d5
	move.b (%a0)+,%d1
	move.b %d1,%d2
	and.b #127,%d2
	cmp.b #32,%d2
	beq.s 2f
	cmp.b #65,%d2
	bcc.s 2f
	clr.b %d6
2:	tst.b %d1
	bpl.s 1b
	cmp.w #16,%d5
	bls.s 1f
	clr.b %d6
1:	lea CSTK,%a0
	move.w CSTKN,%d1
	jbra 4f
3:	cmp.w (%a0)+,%d4
	jbeq 5f
	addq.l #2,%a0
4:	dbra %d1,3b
	move.w %d4,(%a0)+
	move.w CNEXT,%d4
	tst.w CSTKN
	bne.s 6f
	moveq #HMSY,%d4
	tst.w HMSGL
	beq.s 6f
	add.w #12,%d4
6:	move.w %d4,(%a0)
	move.w %d4,%d1
	add.w #12,%d1
	tst.b %d6
	beq.s 7f
	addq.w #6,%d1
7:	move.w %d1,CNEXT
	cmp.w #15,CSTKN
	bcc.s 2f
	addq.w #1,CSTKN
	jbra 2f
5:	move.w (%a0),%d4
2:	move.w %d4,%d1			| line
	moveq #40,%d0
	tst.b %d6
	jbne 8f
	sub.w %d5,%d0			| small
	bpl.s 1f
	moveq #0,%d0
1:	lsr.w #1,%d0
	moveq #8,%d7
	jbra 1f
8:	lsr.w #1,%d0
	sub.w %d5,%d0
	moveq #15,%d7
1:	movem.l %d0-%d3,-(%sp)		| remember the rectangle
	move.w %d1,%d2
	move.w %d7,%d3
	move.w %d5,%d1
	tst.b %d6
	beq.s 1f
	add.w %d1,%d1
1:	add.w %d0,%d1
	lsl.w #3,%d0
	lsl.w #3,%d1
	jbsr NRPX
	movem.l (%sp)+,%d0-%d3
	movea.l %d3,%a2
1:	cmp.w #40,%d0
	jbcc 9f
	moveq #127,%d2
	and.b (%a2),%d2
	tst.b %d6
	jbne 6f
	sub.w #32,%d2
	jbls 4f
	and.w #63,%d2
	lsl.w #4,%d2
	lea HSML,%a0
	adda.w %d2,%a0
	jbsr HSAD
	move.w %d7,%d2
	move.w %d3,-(%sp)
	jbsr HSCW
	move.w (%sp)+,%d3
4:	addq.w #1,%d0
	jbra 7f
6:	sub.w #65,%d2
	jbcs 5f
	mulu #60,%d2
	lea HBIG,%a0
	adda.w %d2,%a0
	move.w %d3,-(%sp)
	jbsr HSAD
	move.w %d7,%d2
	jbsr HSCW
	addq.w #1,%d0
	jbsr HSAD
	move.w %d7,%d2
	jbsr HSCW
	subq.w #1,%d0
	move.w (%sp)+,%d3
5:	addq.w #2,%d0
7:	tst.b (%a2)+
	jbpl 1b
9:	jbra CDONE
CAPTO:
.endif
	| in the CPC's own picture (briefing), with its font
	| start with an empty row above
	lea CPREV,%a0
	moveq #17,%d0
1:	clr.l (%a0)+
	dbra %d0,1b
	lea CROWS1,%a4
	cmp.w #1,CKIND
	jbeq 1f
	lea CROWS2,%a4
1:	move.l %a4,CROWP
CLOOP:	movea.l CROWP,%a4
	move.b (%a4)+,%d0
	jbmi CDONE
	move.l %a4,CROWP
	ext.w %d0
	| build this row of text: pixels in CCUR, colours in CCLR
	movea.l %d3,%a0
	lea CCUR+2,%a1
	lea CCLR+2,%a2
	lea HCHM,%a3
	moveq #0,%d6
	cmp.w #16,%d0
	jbcc 5f			| blank row
	move.l %a5,%d1
	move.w #0x56bf,%d1
	add.w %d0,%d1
	movea.l %d1,%a4
	lea HFG1,%a5
	lea HCOY,%a6
1:	moveq #0,%d1
	move.b (%a0),%d1
	and.w #127,%d1
	move.b (%a3,%d1.w),%d1
	lsl.w #4,%d1
	moveq #0,%d2
	move.b (%a4,%d1.w),%d2
	move.b (%a5,%d2.w),(%a1)+
	move.b (%a6,%d2.w),(%a2)+
	move.b 1(%a4,%d1.w),%d2
	move.b (%a5,%d2.w),(%a1)+
	move.b (%a6,%d2.w),(%a2)+
	addq.w #1,%d6
	cmp.w #31,%d6
	jbcc 2f
	tst.b (%a0)+
	jbpl 1b
2:	lea ST,%a6
	move.w #0x8000,-2(%a6)
	movea.l -4(%a6),%a5
	jbra 6f
5:	clr.w (%a1)+
	clr.w (%a2)+
	addq.w #1,%d6
	cmp.w #31,%d6
	jbcc 6f
	tst.b (%a0)+
	jbpl 5b
6:	clr.w (%a1)
	clr.w (%a2)
	add.w %d6,%d6			| bytes
	move.w CLINE,%d4
	cmp.w #200,%d4
	jbcc 8f
	cmp.w #SKL,%d4
	jbcs 8f
	sub.w #SKL-64,%d4
	add.w %d4,%d4
	lea HLAD,%a0
	move.l %a5,%d0
	move.b 0x1645-0x8000(%a5),(%a6)
	clr.b 1(%a6)
	move.w (%a6),%d0
	add.w (%a0,%d4.w),%d0
	add.w CCOL,%d0
	movea.l %d0,%a2
1:	lea CCUR+2,%a0
	lea CPREV+2,%a1
	lea CCLR+2,%a3
	moveq #0,%d7			| black behind the text
	move.w %d6,%d5			| one byte more for the shadow
3:	move.b -1(%a1),%d0
	add.b %d0,%d0
	and.b #0xaa,%d0
	move.b (%a1)+,%d1
	lsr.b #1,%d1
	and.b #0x55,%d1
	or.b %d1,%d0
	move.b (%a0)+,%d1
	move.b %d1,%d2
	not.b %d2
	and.b %d2,%d0			| shadow
	or.b %d0,%d1
	not.b %d1
	and.b %d7,%d1
	and.b (%a2),%d1
	and.b #0xc0,%d0
	or.b %d0,%d1
	or.b (%a3)+,%d1
	move.b %d1,(%a2)+
	dbra %d5,3b
8:	lea CCUR,%a0
	lea CPREV,%a1
	moveq #17,%d0
1:	move.l (%a0)+,(%a1)+
	dbra %d0,1b
	addq.w #1,CLINE
	jbra CLOOP
CDONE:	movea.l %d3,%a0
1:	tst.b (%a0)+
	jbpl 1b
	move.l %a5,%d3
	move.w %a0,%d3
	movem.l (%sp)+,%d0-%d2/%d5-%d7/%a0-%a4
	rts
CROWS1:	.byte 16,0,2,4,6,8,10,12,14,16,-1
CROWS2:	.byte 16,0,2,2,4,4,6,6,8,8,10,10,12,12,14,16,-1
	.balign 2
| ---- tiled column: d0.b = its height, d1.b = lines already below it
TTILE:	movem.l %d0-%d1,-(%sp)
	and.w #255,%d0
	and.w #255,%d1
	add.w %d1,%d0
	move.w %d0,TEXTN
	clr.b TDONE
	movem.l (%sp)+,%d0-%d1
	rts
| ---- d0 = first, d1 = last column -> d0 = group mask. d1 changed
GMASK:	movem.l %d2-%d3,-(%sp)
	lsr.w #2,%d0
	lsr.w #2,%d1
	moveq #-1,%d2
	lsr.l %d0,%d2
	moveq #-1,%d3
	lsr.l #1,%d3
	lsr.l %d1,%d3
	not.l %d3
	and.l %d3,%d2
	move.l %d2,%d0
	movem.l (%sp)+,%d2-%d3
	rts
	.include "hudart.s"
	.balign 2
