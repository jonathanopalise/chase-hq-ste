| ---------------------------------------------------------------------------
| native STE drawing. Colours 12-15 are the ground (planes 0/1 vary, 2/3 stay set) and are
| changed down the screen by Timer B; everything else uses 0-11.
| ---------------------------------------------------------------------------
SKYL = 72			| screen line of playfield line 0
B_SXI = 0xffff8a20
B_SYI = 0xffff8a22
B_SRC = 0xffff8a24
B_EM1 = 0xffff8a28
B_EM2 = 0xffff8a2a
B_EM3 = 0xffff8a2c
B_DXI = 0xffff8a2e
B_DYI = 0xffff8a30
B_DST = 0xffff8a32
B_XC  = 0xffff8a36
B_YC  = 0xffff8a38
B_HOP = 0xffff8a3a
B_CTL = 0xffff8a3c
B_SKW = 0xffff8a3d
	.macro SUP r
	move.l #\r,NVEC
	trap #3
	.endm
	.macro BGO
	move.b #0x80,B_CTL.w
77:	bset #7,B_CTL.w
	nop
	bne.s 77b
	.endm
| the same holding the bus if it does not take long (some 320 cycles: longer makes colour changes on neighbouring lines go wrong).
| Long ones do as well sharing it: the loop gives the blitter nearly all of it. BGOX: 1(a6) = is it a long one?
	.macro BGOX
	tst.b 1(%a6)
	bne.s 76f
	move.b #0xc0,B_CTL.w
	bra.s 77f
76:	jbsr HOGL
77:
	.endm
| words in d\w, lines in d\l: sets 1(a6), for up to 12 cycles a word. \w and a2 are lost
	.macro SLICE w,l
	add.w %d\w,%d\w
	lea SLT,%a2
	move.w (%a2,%d\w\().w),%d\w
	cmp.w %d\w,%d\l
	shi 1(%a6)
	.endm
HOGL:	BGO
	rts
TRAP3:	pea 1f(%pc)
	move.l NVEC,-(%sp)
	rts
1:	rte
| ---- once
NINIT:	lea NVARS,%a0
	move.w #(NVEND-NVARS)/4-1,%d0
1:	clr.l (%a0)+
	dbra %d0,1b
	jbsr NMKRL
	moveq #1,%d0
	| ---- a stage's own colours: d0.b = 1..5 (anything else: keep the current ones)
NSTAGE:	movem.l %d0-%d5/%a0-%a3,-(%sp)
	and.w #255,%d0
	subq.w #1,%d0
	cmp.w #5,%d0
	jbcc 9f
	lsl.w #2,%d0
	lea APAL,%a0
	move.l (%a0,%d0.w),NPALC
	lea ALST,%a0
	move.l (%a0,%d0.w),NLSTC
	lea LGT,%a0
	move.l (%a0,%d0.w),LGTC
	lea LGG,%a0
	move.l (%a0,%d0.w),LGGC
	lea LGR,%a0
	move.l (%a0,%d0.w),LGRC
	jbsr LRESET
	lea ABGP,%a0
	move.l (%a0,%d0.w),NBGA
	move.w %d0,-(%sp)
	lea APEN,%a0
	movea.l (%a0,%d0.w),%a2
	lea NTB,%a0
	jbsr NMKT
	move.w (%sp)+,%d0
	jbsr NCARM
	clr.b NBUF0			| everything on both screens has to be drawn again
	clr.b NBUF1
	clr.b NBUF2
	jbsr NFLUSH
9:	movem.l (%sp)+,%d0-%d5/%a0-%a3
	rts
| copy a table of low halves (a0) to a1-1024, and its high halves to a1
NMKH:	move.w #255,%d0
1:	move.l (%a0)+,%d1
	move.l %d1,-1024(%a1)
	lsl.l #4,%d1
	move.l %d1,(%a1)+
	dbra %d0,1b
	rts
| a0 = table to make, a2 = colour for each CPC pen: CPC byte -> 4 planes, low nibble = four STE pixels. NTM = its see-through pixels
NMKT:	lea NTM,%a1
	moveq #0,%d0
2:	moveq #0,%d2
	moveq #0,%d4
	moveq #1,%d5
	move.w %d0,%d1
3:	moveq #0,%d3			| pen of the left pixel
	btst #7,%d1
	beq.s 4f
	addq.w #1,%d3
4:	btst #3,%d1
	beq.s 4f
	addq.w #2,%d3
4:	btst #5,%d1
	beq.s 4f
	addq.w #4,%d3
4:	btst #1,%d1
	beq.s 4f
	addq.w #8,%d3
4:	lsl.b #2,%d4
	tst.w %d3
	bne.s 5f
	addq.b #3,%d4
5:	move.b (%a2,%d3.w),%d3
	lsl.l #2,%d2
	btst #0,%d3
	beq.s 4f
	or.l #0x03000000,%d2
4:	btst #1,%d3
	beq.s 4f
	or.l #0x00030000,%d2
4:	btst #2,%d3
	beq.s 4f
	or.l #0x00000300,%d2
4:	btst #3,%d3
	beq.s 4f
	or.l #0x00000003,%d2
4:	add.w %d1,%d1
	dbra %d5,3b
	move.l %d2,(%a0)+
	move.b %d4,(%a1)+
	addq.w #1,%d0
	cmp.w #256,%d0
	bne.s 2b
	rts
| forget all converted sprites
NFLUSH:	movem.l %d0/%a0,-(%sp)
	lea NHASH,%a0
	move.w #1023,%d0
1:	clr.l (%a0)+
	clr.l (%a0)+
	clr.l (%a0)+
	dbra %d0,1b
	move.l NARN,NHP			| back to the first place
	move.l #NARN,NARP
	clr.b NBGOK
	movem.l (%sp)+,%d0/%a0
	rts
| ---------------------------------------------------------------- blitter fills
| rectangle: d0 = first word column, d1 = words, d2 = first line, d3 = lines, d4 = colour, planes in d5 bits. all kept
NFILL:	tst.w %d3
	jble 9f
	movem.l %d0-%d7/%a0,-(%sp)
	movea.l NSCR,%a0
	lsl.w #3,%d0
	adda.w %d0,%a0
	mulu #160,%d2
	adda.l %d2,%a0
	moveq #-1,%d0
	move.l %d0,B_EM1.w
	move.w %d0,B_EM3.w
	move.w #8,B_DXI.w
	move.w %d1,%d2
	subq.w #1,%d2
	lsl.w #3,%d2
	neg.w %d2
	add.w #160,%d2
	move.w %d2,B_DYI.w
	clr.b B_SKW.w
	moveq #0,%d6
1:	btst %d6,%d5
	jbeq 3f
	move.l %a0,B_DST.w
	move.w %d1,B_XC.w
	move.w %d3,B_YC.w
	move.w #0x0000,%d0		| all zero
	btst %d6,%d4
	jbeq 2f
	moveq #0x0f,%d0			| all one
2:	move.w %d0,B_HOP.w
	BGO
3:	addq.l #2,%a0
	addq.w #1,%d6
	cmp.w #4,%d6
	jbne 1b
	movem.l (%sp)+,%d0-%d7/%a0
9:	rts
SLT:	.dc.w 27,27,13,9,6,5,4,3,3,3,2,2,2,2,1,1,1,1,1,1,1,1	| lines for up to 324 cycles at 12 a word: longer makes
SLF:	.dc.w 80,80,40,26,20,16,13,11,10,8,8,7,6,6,5,5,5,4,4,4,4,3,3,3,3,3,3,2,2,2,2,2,2,2,2,2,2,2,2,2,2,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1	| ... colour changes on neighbouring lines go wrong. At 4 a word
| remember a touched rectangle: d0 = word column, d1 = words, d2 = line, d3 = lines
NRECT:	movem.l %d0-%d3/%a0-%a1,-(%sp)
	movea.l NRL,%a0
	move.w (%a0),%d4
	cmp.w #NRMAX,%d4
	jbcc 9f
	addq.w #1,(%a0)
	lsl.w #2,%d4
	lea 2(%a0,%d4.w),%a0
	move.b %d0,(%a0)+
	move.b %d1,(%a0)+
	move.b %d2,(%a0)+
	move.b %d3,(%a0)+
	cmp.w #SKL,%d2
	jbcc 9f
	jbra NMARK1
| read-outs under a rectangle have to be laid over it again (arguments as NRECT)
NMARK:	movem.l %d0-%d3/%a0-%a1,-(%sp)
NMARK1:	add.w %d0,%d1
	subq.w #1,%d1
	lsl.w #2,%d0
	lsl.w #2,%d1
	jbsr GMASK
	add.w %d2,%d3
	cmp.w #SKL,%d3
	jble 1f
	move.w #SKL,%d3
1:	sub.w %d2,%d3
	lea TSD,%a0
	lsl.w #2,%d2
	adda.w %d2,%a0
	jbra 3f
2:	or.l %d0,(%a0)+
3:	dbra %d3,2b
9:	movem.l (%sp)+,%d0-%d3/%a0-%a1
	rts
| ---------------------------------------------------------------- start of a frame
NBEGIN:	movem.l %d0-%d7/%a0-%a5,-(%sp)
	cmp.w #3,NSCN			| with a third screen there is always a free one
	beq.s 11f
1:	tst.l PEND			| the buffer must be off the screen
	jbne 1b
11:
	st NDRV
	st SKYF
	clr.w NHZN
	clr.b NSKV
	move.w CUR,%d0
	move.w %d0,%d1
	lsl.w #2,%d1
	lea SCR0,%a4
	move.l (%a4,%d1.w),%d1
	mulu #NBUF1-NBUF0,%d0
	lea NBUF0,%a4
	adda.w %d0,%a4
	move.l %d1,NSCR
	move.l %a4,NBUF
	st 6(%a4)			| holds a picture of the road, whatever NSTAGE says later
	lea 8(%a4),%a0
	move.l %a0,NRL
	| read-outs: find what changed
	jbsr HUDUP
	movea.l NBUF,%a4
	tst.b (%a4)
	jbne 3f
	| buffer held another kind of screen: start afresh (sky and ground are filled by the hooks)
	clr.w 8(%a4)
	clr.w 2(%a4)			| sky lines
	move.w #200,4(%a4)		| first ground line
	move.b #0xff,1(%a4)		| sky colour
	jbra 8f
3:	| erase last time's sprites
	moveq #0,%d7
	move.b 1(%a4),%d7		| sky colour
	lea 10(%a4),%a2
	move.w 8(%a4),%d6
	clr.w 8(%a4)
	moveq #-1,%d0
	move.l %d0,B_EM1.w
	move.w %d0,B_EM3.w
	clr.b B_SKW.w
	lea SLF,%a3
	lea B_YC.w,%a5
	jbra 7f
4:	moveq #0,%d0
	moveq #0,%d1
	moveq #0,%d2
	moveq #0,%d3
	move.b (%a2)+,%d0		| column
	move.b (%a2)+,%d1		| words
	move.b (%a2)+,%d2		| line
	move.b (%a2)+,%d3
	add.w %d2,%d3			| end line
	lsl.w #3,%d0
	movea.w %d0,%a1
	adda.l NSCR,%a1			| column on the screen
	cmp.w 2(%a4),%d2
	jbge 6f
	| ---- part in the sky, all planes
	movem.w %d1-%d3,-(%sp)
	cmp.w 2(%a4),%d3
	ble.s 5f
	move.w 2(%a4),%d3
5:	sub.w %d2,%d3			| lines
	cmp.w #SKL,%d2
	bge.s 5f
	lsr.w #3,%d0
	jbsr NMARK
5:	move.w %d2,%d0
	lsl.w #2,%d0
	add.w %d2,%d0
	lsl.w #5,%d0
	lea (%a1,%d0.w),%a0
	add.w %d1,%d1			| planes 0 and 2 of all columns are 4 bytes apart, 1 and 3 likewise
	move.w #164,%d2
	sub.w %d1,%d2
	sub.w %d1,%d2
	sub.w %d1,%d2
	sub.w %d1,%d2
	move.w %d2,B_DYI.w
	move.w #4,B_DXI.w
	move.w %d1,B_XC.w
	add.w %d1,%d1
	move.w (%a3,%d1.w),%d1
	moveq #0,%d2			| planes 0 and 2, 1 and 3: colour 5 or 0
	btst #0,%d7
	beq.s 51f
	moveq #15,%d2
51:	move.w %d2,B_HOP.w
	move.l %a0,B_DST.w
	move.w %d3,(%a5)
	cmp.w %d1,%d3
	bhi.s 52f
	move.b #0xc0,B_CTL-B_YC(%a5)
	bra.s 53f
52:	jbsr HOGL
53:	addq.l #2,%a0
	clr.w B_HOP.w
	move.l %a0,B_DST.w
	move.w %d3,(%a5)
	cmp.w %d1,%d3
	bhi.s 54f
	move.b #0xc0,B_CTL-B_YC(%a5)
	bra.s 55f
54:	jbsr HOGL
55:	movem.w (%sp)+,%d1-%d3
6:	| ---- part on the ground: planes 2 and 3 only, the others are cleared all over
	cmp.w 4(%a4),%d2
	bge.s 5f
	move.w 4(%a4),%d2
5:	sub.w %d2,%d3
	jble 7f
	move.w %d2,%d0
	lsl.w #2,%d0
	add.w %d2,%d0
	lsl.w #5,%d0
	lea 4(%a1,%d0.w),%a0
	move.w %d1,B_XC.w
	move.w %d1,%d2
	lsl.w #3,%d2
	neg.w %d2
	add.w #168,%d2
	move.w %d2,B_DYI.w
	move.w #8,B_DXI.w
	move.w #15,B_HOP.w
	add.w %d1,%d1
	move.w (%a3,%d1.w),%d1
	cmp.w %d1,%d3
	bhi.s 62f
	move.l %a0,B_DST.w
	move.w %d3,(%a5)
	move.b #0xc0,B_CTL-B_YC(%a5)
	addq.l #2,%a0
	move.l %a0,B_DST.w
	move.w %d3,(%a5)
	move.b #0xc0,B_CTL-B_YC(%a5)
	bra.s 7f
62:	move.l %a0,B_DST.w
	move.w %d3,(%a5)
	jbsr HOGL
	addq.l #2,%a0
	move.l %a0,B_DST.w
	move.w %d3,(%a5)
	jbsr HOGL
7:	dbra %d6,4b
8:	jbsr NHNEW
	| ground planes 0/1: empty from the previous hill tops down
	move.w 2(%a4),%d2
	cmp.w #SKL,%d2
	jbge 1f
	move.w #SKL,%d2
1:	move.w %d2,NCLR
	move.w %d2,NCLRY
	sub.w #SKYL,NCLRY
	move.w #200,%d3
	sub.w %d2,%d3
	moveq #0,%d0
	moveq #20,%d1
	moveq #0,%d4
	moveq #3,%d5
	jbsr NFILL
	move.w #128,NYMIN
	move.l #RLBL1,0x90.w
	movem.l (%sp)+,%d0-%d7/%a0-%a5
	rts
| changed text groups: written with sky behind them. a4 = buffer record
NHNEW:	movem.l %d0-%d2/%d4-%d6/%a0-%a5,-(%sp)
	tst.b (%a4)
	seq %d5				| fresh buffer: everything
	movea.l NSCR,%a1
	cmp.b #5,1(%a4)
	jbeq 1f
	jbsr HQDO			| black behind the text
	jbra 9f
1:	jbsr HQLST			| blue: the layer has it in the gaps already. One blit a group, all four planes
	sne %d5
	moveq #-1,%d0
	move.l %d0,B_EM1.w
	move.w %d0,B_EM3.w
	move.w #2,B_SXI.w
	move.w #2,B_DXI.w
	clr.b B_SKW.w
	move.w #0x0203,B_HOP.w
	lea NHC,%a0
	tst.b %d5
	jbeq 3f
	move.w #2,B_SYI.w
	move.w #2,B_DYI.w
	move.l %a0,B_SRC.w
	move.l %a1,B_DST.w
	move.w #80,B_XC.w
	move.w #SKL,B_YC.w
	BGO
	jbra 9f
3:	move.w #160-6,B_SYI.w
	move.w #160-6,B_DYI.w
	moveq #4,%d2
	jbra 5f
4:	move.w (%a5)+,%d0
	lea (%a0,%d0.w),%a2
	lea (%a1,%d0.w),%a3
	move.l %a2,B_SRC.w
	move.l %a3,B_DST.w
	move.w %d2,B_XC.w
	move.w (%a5)+,B_YC.w
	BGO
5:	dbra %d4,4b
9:	movem.l (%sp)+,%d0-%d2/%d4-%d6/%a0-%a5
	rts
| ---------------------------------------------------------------- one road line
| a2/a3 -> left/right edge words, d6.b ground colour, d7.b road colour, NY = playfield line,
| a4 = its screen address (stepped up a line at the end). d0,d4,d5,a0 used
| kerb width d5 for a road from d0 to d4: 10/256 of its width, 1 to 11 pixels. The kerbs are inside d0..d4
	.macro KERBW
	move.w %d4,%d5
	sub.w %d0,%d5
	add.w %d5,%d5
	move.w %d5,%d1
	lsl.w #2,%d5
	add.w %d1,%d5
	add.w #128,%d5
	lsr.w #8,%d5
	bne.s 88f
	moveq #1,%d5
88:	cmp.w #11,%d5
	bls.s 89f
	moveq #11,%d5
89:
	.endm
| ---------------------------------------------------------------- ready-made road lines
| For every width from RLMIN to RLMAX pixels: surface (plane 0), then kerbs (plane 1) with no lane markings and with 1, 2 and 3 of
| them at equal distances. Each row begins with an empty word and ends with one that is the next row's first: the blitter's shift
| needs them. RLT, 32 bytes a width: address of the surface's empty word, from the last word of the surface to the empty one of the
| kerbs with 0..3 markings, place of the first marking for 1, 2, 3, words on the screen, from the last of them to the kerbs' first,
| last left edge (without its lowest 4 bits) at which all of it is on the screen
RLMIN = 17
RLMAX = 296
NMKRL:	movem.l %d0-%d7/%a0-%a6,-(%sp)
	lea RLB,%a2
	clr.w (%a2)
	lea RLT,%a3
	move.w #RLMIN,%d7
1:	move.l %a2,(%a3)
	move.w %d7,%d6
	add.w #15,%d6
	lsr.w #4,%d6			| words
	move.w %d6,%d0
	addq.w #1,%d0
	move.w %d0,18(%a3)
	move.w %d0,%d1
	add.w %d1,%d1
	lea (%a2,%d1.w),%a5		| last word of the surface
	lsl.w #2,%d1
	neg.w %d1
	add.w #10,%d1
	move.w %d1,20(%a3)
	lsl.w #4,%d0
	neg.w %d0
	add.w #320,%d0
	move.w %d0,22(%a3)
	addq.l #4,%a3
	moveq #-1,%d3			| markings; -1: the surface's turn
2:	movem.l %d3/%a2-%a3,-(%sp)
	lea SCRBUF,%a4
	movea.l %a4,%a0
	moveq #41,%d0
3:	clr.l (%a0)+
	dbra %d0,3b
	moveq #0,%d0
	move.w %d7,%d4
	KERBW
	jbsr NSURF
	move.w 2(%sp),%d3
	jble 6f
	move.w %d3,%d5			| thickness
	lsl.w #2,%d5
	lea RLTH-4(%pc),%a0
	moveq #1,%d2
	cmp.w (%a0,%d5.w),%d7
	bcs.s 4f
	addq.w #1,%d2
	cmp.w 2(%a0,%d5.w),%d7
	bcs.s 4f
	addq.w #1,%d2
4:	lsl.w #2,%d2
	lea NKM(%pc),%a0
	move.l (%a0,%d2.w),%d5
	move.w %d3,%d1			| marking number
5:	move.w %d7,%d0
	mulu %d1,%d0
	move.w %d3,%d2
	addq.w #1,%d2
	divu %d2,%d0			| its place
	move.w %d0,%d2
	and.w #15,%d2
	move.l %d5,%d4
	lsr.l %d2,%d4
	lsr.w #4,%d0
	lsl.w #3,%d0
	or.w %d4,10(%a4,%d0.w)
	swap %d4
	or.w %d4,2(%a4,%d0.w)
	subq.w #1,%d1
	bne.s 5b
6:	movem.l (%sp)+,%d3/%a2-%a3
	movea.l %a4,%a0
	tst.w %d3
	bmi.s 7f
	move.l %a2,%d0
	sub.l %a5,%d0
	move.w %d0,(%a3)+
	addq.l #2,%a0
7:	addq.l #2,%a2
	move.w %d6,%d0
	subq.w #1,%d0
8:	move.w (%a0),(%a2)+
	addq.l #8,%a0
	dbra %d0,8b
	clr.w (%a2)
	addq.w #1,%d3
	cmp.w #4,%d3
	jbne 2b
	moveq #1,%d3
9:	moveq #0,%d0
	move.w %d7,%d0
	move.w %d3,%d1
	addq.w #1,%d1
	divu %d1,%d0
	move.w %d0,(%a3)+
	addq.w #1,%d3
	cmp.w #4,%d3
	bne.s 9b
	lea 32-18(%a3),%a3
	addq.w #1,%d7
	cmp.w #RLMAX+1,%d7
	jbne 1b
	lea SCRBUF,%a0			| (was used for drawing)
	moveq #41,%d0
1:	clr.l (%a0)+
	dbra %d0,1b
	movem.l (%sp)+,%d0-%d7/%a0-%a6
	rts
RLTH:	.dc.w 48,98, 74,147, 100,196	| widths from which markings are 2 and 3 pixels thick
NLADR:	move.w NY,%d0			| screen address of line NY -> a4
	add.w #SKYL,%d0
	mulu #160,%d0
	movea.l NSCR,%a4
	adda.l %d0,%a4
	rts
| one ready-made line to the screen (trap #4: the blitter is for the supervisor only): a0 = its entry in RLT, a4 = screen line,
| d0 = left edge on the screen, d5 = 2 x lane markings. d0,d4 used
RLBL1:	moveq #-1,%d4			| the first of a picture: what is the same for all
	move.l %d4,B_EM1.w
	move.w %d4,B_EM3.w
	move.w #2,B_SXI.w
	move.w #8,B_DXI.w
	move.w #0x0203,B_HOP.w
	move.l #RLBLT,0x90.w
RLBLT:	moveq #15,%d4
	and.w %d0,%d4
	sub.w %d4,%d0
	bmi.s 1f			| cut off on the left
	cmp.w 22(%a0),%d0
	bgt.s 1f			| on the right
	lsr.w #1,%d0
	ext.l %d0
	add.l %a4,%d0
	move.l %d0,B_DST.w
	move.l (%a0),B_SRC.w
	move.w 4(%a0,%d5.w),B_SYI.w
	move.w 18(%a0),B_XC.w
	move.w 20(%a0),B_DYI.w
	move.w #2,B_YC.w
	or.w #0xc080,%d4		| go, without sharing the bus; shift; one word more to read at the start
	move.w %d4,B_CTL.w
	rte
1:	movem.l %d1-%d3/%a1,-(%sp)
	or.w #0xc080,%d4
	asr.w #4,%d0			| word column
	movea.l (%a0),%a1
	move.w 18(%a0),%d1		| words
	move.w 4(%a0,%d5.w),%d2		| from the end of the surface to the kerbs
	add.w %d1,%d2
	add.w %d1,%d2
	tst.w %d0
	bpl.s 2f
	add.w %d0,%d1
	ble.s 9f
	add.w %d0,%d0
	suba.w %d0,%a1
	moveq #0,%d0
2:	moveq #20,%d3
	sub.w %d0,%d3
	ble.s 9f
	cmp.w %d3,%d1
	ble.s 3f
	move.w %d3,%d1
3:	lsl.w #3,%d0
	ext.l %d0
	add.l %a4,%d0
	move.l %a1,B_SRC.w
	move.l %d0,B_DST.w
	move.w %d1,B_XC.w
	move.w #2,B_YC.w
	add.w %d1,%d1
	sub.w %d1,%d2
	move.w %d2,B_SYI.w
	add.w %d1,%d1
	add.w %d1,%d1
	moveq #10,%d0
	sub.w %d1,%d0
	move.w %d0,B_DYI.w
	move.w %d4,B_CTL.w
9:	movem.l (%sp)+,%d1-%d3/%a1
	rte
| ---------------------------------------------------------------- all lines of a stretch (what MARST, RLINE and RDONE do in hot.py, without
| the CPC's screen). d1.b = lines, d2.w = CPC address below the first, d3.b = place of its edges in their pages, 8(a6) = pattern for
| the stripes. Goes on at MARST if it is nothing for this routine, otherwise at L4b68 with d0-d7/a0-a3 as after the original.
| Colours, edges, markings and kind of line are the same for every other stretch: they are kept in two records (RLC) which the
| game's own writes to the bytes they come from make invalid (RLCV, build.py). What goes on from stretch to stretch: RLNEXT, NY,
| NKP, NLAD; RLCOL, RLBAS and RLLIM hold for as long as it goes on.
	.macro CPCB a,r			| byte of the CPC's memory
	move.b \a-0x8000(%a5),\r
	.endm
NSEG:	move.b 8(%a6),%d0		| the two usual patterns only
	cmp.b #0x55,%d0
	beq.s 1f
	cmp.b #0xaa,%d0
	jbne 99f
1:	tst.b RLCV-ST(%a6)
	jbeq 80f
2:	cmp.w RLNEXT-ST(%a6),%d2	| goes on where the last one ended?
	jbne 85f
3:	moveq #0,%d4
	move.b %d1,%d4
	jbeq 99f
	move.w NY-ST(%a6),%d5
	sub.w %d4,%d5			| the line above the topmost
	cmp.w RLLIM-ST(%a6),%d5
	jblt 99f			| above the last hill's top (lines to be cleared first) or the screen
	move.w %d5,RLTOP-ST(%a6)
	addq.w #1,%d5
	cmp.w NYMIN-ST(%a6),%d5
	bge.s 4f
	move.w %d5,NYMIN-ST(%a6)
4:	add.w %d5,%d5			| the CPC's address of the topmost line: in the 16K from the screen's first page on
	lea RLADR,%a0
	move.w (%a0,%d5.w),%d5
	add.w RLCOL-ST(%a6),%d5
	and.w #0x3fff,%d5
	add.w RLBAS-ST(%a6),%d5
	move.w %d5,RLNEXT-ST(%a6)
RLREC:	lea RLC-ST(%a6),%a0
	tst.b 0x4a51-0x8000(%a5)
	beq.s 6f
	lea RLCE(%a0),%a0
6:	movem.l (%a0),%d2/%d6-%d7/%a0/%a2-%a3
	move.l %a0,%d5
	jbeq 90f
	moveq #0,%d5			| edges
	move.b %d3,%d5
	adda.w %d5,%a2
	adda.w %d5,%a3
	move.w RLPG-ST(%a6),%d5		| and where the next ones are
	move.b %d3,%d5
	sub.b %d4,%d5
	sub.b %d4,%d5
	move.w %d5,%d3
	move.w %d4,%d1
	subq.w #1,%d1			| counter
	tst.b %d0
	bpl.s 7f
	exg %d6,%d7
7:	btst #0,%d4			| the pattern turns with every line; its last bit is F' carry
	beq.s 8f
	not.b %d0
	move.b %d0,8(%a6)
8:	tst.b %d0
	bmi.s 9f
	bset #0,7(%a6)
	movem.l NKP-ST(%a6),%a1/%a4
	jmp (%a0)
9:	bclr #0,7(%a6)
	movem.l NKP-ST(%a6),%a1/%a4
	jmp (%a0)
	| ---- lines without markings, or with all of them where they belong. a1 -> colours, a2/a3 -> edges, a4 = screen
RLP1:	move.l %d6,-(%a1)
	exg %d6,%d7
	move.w -(%a2),%d0
	rol.w #8,%d0
	move.w -(%a3),%d5
	rol.w #8,%d5
	sub.w %d0,%d5
	sub.w #RLMIN,%d5
	cmp.w #RLMAX-RLMIN+1,%d5
	bcc.s 12f
	lsl.w #5,%d5
	lea RLT,%a0
	adda.w %d5,%a0
	add.w #32,%d0
	move.w %d2,%d5
	trap #4
	lea -160(%a4),%a4
	dbra %d1,RLP1
	jbra 40f
12:	bsr 35f
	dbra %d1,RLP1
	jbra 40f
	| ---- with markings that have to be looked at
RLP2:	move.l %d6,-(%a1)
	exg %d6,%d7
	move.w -(%a2),%d0
	rol.w #8,%d0
	move.w -(%a3),%d5
	rol.w #8,%d5
	sub.w %d0,%d5
	sub.w #RLMIN,%d5
	cmp.w #RLMAX-RLMIN+1,%d5
	bcc.s 22f
	lsl.w #5,%d5
	lea RLT,%a0
	adda.w %d5,%a0
	move.w %d2,%d5
	move.w 256(%a2),%d4
	rol.w #8,%d4
	sub.w %d0,%d4
	sub.w 10(%a0,%d5.w),%d4
	addq.w #2,%d4
	cmp.w #4,%d4
	bhi.s 22f
	cmp.w #2*2,%d5
	bne.s 21f
	move.w 512(%a2),%d4
	rol.w #8,%d4
	sub.w %d0,%d4
	sub.w 14(%a0),%d4
	sub.w 14(%a0),%d4
	addq.w #2,%d4
	cmp.w #5,%d4
	bhi.s 22f
21:	add.w #32,%d0
	trap #4
	lea -160(%a4),%a4
	dbra %d1,RLP2
	bra.s 40f
22:	bsr.s 35f
	dbra %d1,RLP2
	bra.s 40f
	| ---- more markings than there are lines for
RLP3:	move.l %d6,-(%a1)
	exg %d6,%d7
	subq.l #2,%a2
	subq.l #2,%a3
	bsr.s 35f
	dbra %d1,RLP3
	bra.s 40f
35:	move.l %a1,%d0			| one line by the CPU
	sub.l #NKEY,%d0
	lsr.w #2,%d0
	move.w %d0,NY-ST(%a6)
	move.w %d2,%d0			| markings
	lsr.w #1,%d0
	move.w %d0,24(%a6)
	swap %d2
	move.w %d2,RLSTD-ST(%a6)
	swap %d2
	jbra NLCPU
40:	| ---- what the original leaves behind
	movem.l %a1/%a4,NKP-ST(%a6)
	move.w RLTOP-ST(%a6),NY-ST(%a6)
	move.l %a5,%d2
	move.w RLNEXT-ST(%a6),%d2
	clr.w %d1
	move.l %a5,%d5
	move.l %a5,%d6
	move.l %a5,%d7
	movem.l 28(%a6),%a2-%a3
	jbra L4b68
	| ---- one of the bytes has changed: both records are to be made again
80:	clr.l RLC+12-ST(%a6)
	clr.l RLC+RLCE+12-ST(%a6)
	CPCB 0x4b35,RLPG-ST(%a6)
	clr.b RLPG+1-ST(%a6)
	st RLCV-ST(%a6)
	jbra 2b
	| ---- somewhere else than the last one: line and screen address from the CPC's
85:	move.w %d2,%d0
	jbsr WSTEP
	jbsr WSOF
	move.l %a4,%d0
	sub.l #WS,%d0
	asr.w #4,%d0
	move.w %d0,NY-ST(%a6)
	cmp.w #128,%d0
	jbcc 99f			| below the screen
	jbsr NLADR
	move.l %a4,NLAD-ST(%a6)
	move.w NY-ST(%a6),%d0
	addq.w #1,%d0
	lsl.w #2,%d0
	lea NKEY,%a1
	adda.w %d0,%a1
	move.l %a1,NKP-ST(%a6)
	CPCB 0x49f6,RLBAS-ST(%a6)
	clr.b RLBAS+1-ST(%a6)
	moveq #0x3f,%d0
	and.w %d2,%d0
	sub.w RLBAS-ST(%a6),%d0
	move.w %d0,RLCOL-ST(%a6)
	move.w NCLRY-ST(%a6),%d0
	bpl.s 1f
	moveq #0,%d0
1:	subq.w #1,%d0
	move.w %d0,RLLIM-ST(%a6)
	move.b 8(%a6),%d0
	st WDRAW
	jbra 3b
99:	clr.w RLNEXT-ST(%a6)
	jbra MARST
	| ---- a record: d2 = RLSTD, 2 x lane markings; d6/d7 = colours of the lines in turn for pattern 55: what NEND makes the
	| colours from, ground, road, kerb, 0; kind of line; the two pages of edges, one entry further: they are read backwards
90:	movem.l %d0-%d1/%d3-%d4,-(%sp)
	moveq #0,%d6
	moveq #0,%d5
	lea 0xd702-0x8000(%a5),%a0
	CPCB 0x4af8,%d5
	move.b (%a0,%d5.w),%d4		| kerb
	lea RLC-ST(%a6),%a4
	tst.b 0x4a51-0x8000(%a5)
	bne.s 4f
	CPCB 0x4a5b,%d6
	move.b %d6,%d7
	lsl.w #8,%d6
	lsl.w #8,%d7
	CPCB 0x4a62,%d6
	CPCB 0x4a5d,%d7
	moveq #0,%d2			| no lane markings
	bra.s 5f
4:	lea RLCE(%a4),%a4
	CPCB 0x4a6e,%d6
	CPCB 0x4a69,%d7
	lsl.w #8,%d6
	lsl.w #8,%d7
	CPCB 0x4a67,%d6
	move.b %d6,%d7
	moveq #0,%d2
	CPCB 0x4a00,%d2
	not.b %d2
	add.w %d2,%d2
5:	tst.b 0x4a73-0x8000(%a5)
	beq.s 6f
	and.w #0xff,%d6
	or.w #0xc000,%d6
	and.w #0xff,%d7
	or.w #0xc000,%d7
6:	swap %d6
	swap %d7
	move.b %d4,(%a6)
	clr.b 1(%a6)
	move.w (%a6),%d6
	move.w %d6,%d7
	clr.b 1(%a6)			| edges
	CPCB 0x4a07,%d4
	move.b %d4,(%a6)
	move.w (%a6),%d0
	lea -0x8000+1(%a5),%a2
	adda.w %d0,%a2
	CPCB 0x4a26,%d5
	move.b %d5,(%a6)
	move.w (%a6),%d0
	lea -0x8000+1(%a5),%a3
	adda.w %d0,%a3
	tst.b LAZY-ST(%a6)		| RLSTD: road of the full width on a stretch without a fork, as in hot.py
	beq.s 7f
	cmp.b #0x7a,%d4
	bne.s 7f
	cmp.b #0x7e,%d5
	bne.s 7f
	or.l #0xff000000,%d2
7:	lea RLP1(%pc),%a0
	tst.w %d2
	beq.s 8f
	lea RLP3(%pc),%a0
	cmp.w #3*2,%d2
	bhi.s 8f
	lea RLP1(%pc),%a0
	tst.l %d2
	bmi.s 8f
	lea RLP2(%pc),%a0
8:	movem.l %d2/%d6-%d7/%a0/%a2-%a3,(%a4)
	movem.l (%sp)+,%d0-%d1/%d3-%d4
	jbra RLREC
	.set yy,0
RLADR:	.rept 128			| playfield line -> CPC address in its 16K
	.dc.w ((yy+64)&7)*2048+((yy+64)>>3)*64
	.set yy,yy+1
	.endr
| next line of the road, from the bottom up: a4 = its screen address, moved up. d0,d4,d5,a0 used
NLINE:	move.w NY,%d5
	cmp.w #128,%d5
	jbcc 9f
	cmp.w NYMIN,%d5
	bcc.s 1f
	move.w %d5,NYMIN
1:	cmp.w NCLRY,%d5
	bcc.s 1f
	jbsr NCLRL
1:	movea.l 16(%a6),%a0
	move.b 2(%a0),%d4
	lea NKEY,%a0			| colours of this line
	add.w %d5,%d5
	add.w %d5,%d5
	adda.w %d5,%a0
	move.b %d6,(%a0)+
	move.b %d7,(%a0)+
	move.b %d4,(%a0)
	| a ready-made line (NMKRL) for this width
	move.w (%a2),%d0
	rol.w #8,%d0			| left edge
	move.w (%a3),%d5
	rol.w #8,%d5
	sub.w %d0,%d5			| width
	sub.w #RLMIN,%d5
	cmp.w #RLMAX-RLMIN+1,%d5
	jbcc 10f			| none that wide (also when negative)
	lsl.w #5,%d5
	lea RLT,%a0
	adda.w %d5,%a0
	move.w 24(%a6),%d5		| markings
	beq.s 3f
	cmp.w #3,%d5
	jbhi 10f
	add.w %d5,%d5
	tst.b RLSTD
	bne.s 3f
	move.w 256(%a2),%d4		| where they should be? They are not when lanes come and go
	rol.w #8,%d4
	sub.w %d0,%d4
	sub.w 10(%a0,%d5.w),%d4
	addq.w #2,%d4
	cmp.w #4,%d4
	jbhi 10f
	cmp.w #2*2,%d5
	bne.s 3f
	move.w 512(%a2),%d4		| two: the second as well (twice as far in)
	rol.w #8,%d4
	sub.w %d0,%d4
	sub.w 14(%a0),%d4
	sub.w 14(%a0),%d4
	addq.w #2,%d4
	cmp.w #5,%d4
	jbhi 10f
3:	add.w #32,%d0
	trap #4
9:	lea -160(%a4),%a4
	rts
10:	| other widths, lanes on the move: drawn by the CPU
NLCPU:	movem.l %d1-%d3/%a1,-(%sp)
	tst.b RLSTD
	beq.s 1f
	movea.l %a2,%a0			| the lanes of this line have not been worked out
	moveq #0,%d1
	moveq #0,%d3
	jbsr LROWS
1:
	move.w (%a2),%d0
	rol.w #8,%d0
	add.w #32,%d0
	move.w (%a3),%d4
	rol.w #8,%d4
	add.w #32,%d4
	cmp.w %d0,%d4
	jble 7f
	KERBW
	jbsr NSURF
7:	| lane markings
	move.w 24(%a6),%d5
	beq.s 9f
	subq.w #1,%d5
	movea.l %a2,%a1
	move.w NY,%d3
	lsr.w #5,%d3
	lea NLW(%pc),%a0
	move.b (%a0,%d3.w),%d3
	lsl.w #2,%d3
	lea NKM(%pc),%a0
	move.l (%a0,%d3.w),%d3
1:	lea 256(%a1),%a1
	move.w (%a1),%d0
	rol.w #8,%d0
	add.w #32,%d0
	cmp.w #303,%d0
	bcc.s 2f
	move.l %d3,%d2
	moveq #15,%d1
	and.w %d0,%d1
	lsr.l %d1,%d2
	lsr.w #4,%d0
	lsl.w #3,%d0
	lea 2(%a4,%d0.w),%a0
	or.w %d2,8(%a0)
	swap %d2
	or.w %d2,(%a0)
2:	dbra %d5,1b
9:	movem.l (%sp)+,%d1-%d3/%a1
	lea -160(%a4),%a4
	rts
| kerbs and surface of one road on the empty line a4: from pixel d0 to d4, kerbs d5 wide. d0-d4,a0,a1 used
NSURF:
	cmp.w #320,%d0
	jbge 7f
	tst.w %d4
	jble 7f
	move.w %d5,%d1
	lsl.w #2,%d1
	lea NKM(%pc),%a0
	move.l (%a0,%d1.w),%d3		| kerb pixels
	cmp.w #303,%d0
	bcc.s 5f			| also when negative
	move.l %d3,%d2
	moveq #15,%d1
	and.w %d0,%d1
	lsr.l %d1,%d2
	move.w %d0,%d1
	lsr.w #4,%d1
	lsl.w #3,%d1
	lea 2(%a4,%d1.w),%a0
	or.w %d2,8(%a0)
	swap %d2
	or.w %d2,(%a0)
	add.w %d5,%d0			| surface from here
	bra.s 6f
5:	add.w %d5,%d0
	ble.s 51f			| left kerb wholly outside
	jbsr NKERB
	bra.s 6f
51:	moveq #0,%d0
6:	sub.w %d5,%d4			| to here, where the right kerb begins
	cmp.w #303,%d4
	bcc.s 5f
	moveq #15,%d1
	and.w %d4,%d1
	lsr.l %d1,%d3
	move.w %d4,%d1
	lsr.w #4,%d1
	lsl.w #3,%d1
	lea 2(%a4,%d1.w),%a0
	or.w %d3,8(%a0)
	swap %d3
	or.w %d3,(%a0)
	bra.s 61f
5:	cmp.w #320,%d4
	bge.s 51f			| right kerb wholly outside
	exg %d0,%d4
	add.w %d5,%d0
	jbsr NKERB
	sub.w %d5,%d0
	exg %d0,%d4
	bra.s 61f
51:	move.w #320,%d4
61:	cmp.w %d0,%d4
	jble 7f
4:	| surface d0..d4-1
	subq.w #1,%d4
	lea NLM(%pc),%a1
	move.w %d0,%d1
	and.w #15,%d1
	add.w %d1,%d1
	move.w (%a1,%d1.w),%d2
	move.w %d4,%d1
	and.w #15,%d1
	add.w %d1,%d1
	move.w 32(%a1,%d1.w),%d3
	lsr.w #4,%d0
	lsr.w #4,%d4
	sub.w %d0,%d4
	lsl.w #3,%d0
	lea (%a4,%d0.w),%a0
	tst.w %d4
	beq.s 3f
	or.w %d2,(%a0)
	move.w %d4,%d1
	lsl.w #3,%d1
	or.w %d3,(%a0,%d1.w)
	neg.w %d4
	addq.w #1,%d4
	lsl.w #2,%d4
	moveq #-1,%d0
	jmp 2f(%pc,%d4.w)
	.irp n,19,18,17,16,15,14,13,12,11,10,9,8,7,6,5,4,3,2,1
	move.w %d0,8*\n(%a0)
	.endr
2:	bra.s 7f
3:	and.w %d3,%d2
	or.w %d2,(%a0)
7:	rts
| kerb d5 wide ending at d0, partly outside. all kept
NKERB:	movem.l %d0-%d4/%a0,-(%sp)
	move.w %d0,%d3
	move.w %d0,%d2
	sub.w %d5,%d2
	moveq #2,%d1
	jbsr NSPAN
	movem.l (%sp)+,%d0-%d4/%a0
	rts
NLW:	.byte 1,1,2,3			| width of a lane marking, by quarters of the playfield from the top
NKM:	.dc.l 0,0x80000000,0xc0000000,0xe0000000,0xf0000000,0xf8000000,0xfc000000,0xfe000000,0xff000000
	.dc.l 0xff800000,0xffc00000,0xffe00000,0xfff00000,0xfff80000,0xfffc0000,0xfffe0000,0xffff0000,0xffff8000
| a4 = screen address of playfield line NY (planes 0/1 are made empty if they were not)
NROW:	move.w NY,%d0
	add.w #SKYL,%d0
	movea.l NSCR,%a4
	move.w %d0,%d4
	mulu #160,%d4
	adda.l %d4,%a4
	cmp.w NCLR,%d0
	jbcc 2f
NCLRL:	movea.l %a4,%a0
	moveq #19,%d4
1:	clr.l (%a0)
	addq.l #8,%a0
	dbra %d4,1b
2:	rts
| d0 = left, d4 = right edge in game coordinates: kerbs and surface
NSPAN2:	movem.l %d1-%d3/%d5/%a1,-(%sp)
	add.w #32,%d0
	add.w #32,%d4
	cmp.w %d4,%d0
	jbge 9f
	move.w NKW,%d5
	jbsr NSURF
9:	movem.l (%sp)+,%d1-%d3/%d5/%a1
	rts
| byte-swapped lane mark in d0
NLANE:	movem.l %d1-%d3,-(%sp)
	rol.w #8,%d0
	add.w #32,%d0
	move.w %d0,%d2
	move.w NY,%d3
	lsr.w #5,%d3
	lea NLW(%pc),%a0
	move.b (%a0,%d3.w),%d3
	add.w %d2,%d3
	moveq #2,%d1
	jbsr NSPAN
	movem.l (%sp)+,%d1-%d3
	rts
| set pixels d2..d3-1 on line a4 in the plane at offset d1. d0,d2,d3,d4,a0 used
NSPAN:	tst.w %d2
	jbpl 1f
	moveq #0,%d2
1:	cmp.w #320,%d3
	jble 1f
	move.w #320,%d3
1:	cmp.w %d2,%d3
	jble 9f
	subq.w #1,%d3			| last pixel
	move.w %d2,%d0
	lsr.w #4,%d0
	move.w %d3,%d4
	lsr.w #4,%d4
	sub.w %d0,%d4			| words - 1
	lsl.w #3,%d0
	add.w %d1,%d0
	lea (%a4,%d0.w),%a0
	and.w #15,%d2
	and.w #15,%d3
	add.w %d2,%d2
	add.w %d3,%d3
	move.w NLM(%pc,%d2.w),%d2
	move.w NRM(%pc,%d3.w),%d3
	subq.w #1,%d4
	jbmi 5f
	or.w %d2,(%a0)
	addq.l #8,%a0
	moveq #-1,%d0
	jbra 4f
3:	move.w %d0,(%a0)
	addq.l #8,%a0
4:	dbra %d4,3b
	or.w %d3,(%a0)
9:	rts
5:	and.w %d3,%d2
	or.w %d2,(%a0)
	rts
NLM:	.dc.w 0xffff,0x7fff,0x3fff,0x1fff,0x0fff,0x07ff,0x03ff,0x01ff,0x00ff,0x007f,0x003f,0x001f,0x000f,0x0007,0x0003,0x0001
NRM:	.dc.w 0x8000,0xc000,0xe000,0xf000,0xf800,0xfc00,0xfe00,0xff00,0xff80,0xffc0,0xffe0,0xfff0,0xfff8,0xfffc,0xfffe,0xffff
| ---- forked road line (hook 5074): d0.w = low byte index of the edge words
NFORK:	clr.w RLNEXT
	tst.b NDRV
	bne.s 1f
	NCALL NBEGIN
1:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	lea 0x7a00-0x8000(%a5),%a2
	and.w #255,%d0
	adda.w %d0,%a2
	move.b 0x4ea1-0x8000(%a5),1(%a6)
	move.b 0x4ea2-0x8000(%a5),(%a6)
	move.w (%a6),%d0
	jbsr WSOF
	move.l %a4,%d5
	sub.l #WS,%d5
	jbmi 9f
	lsr.w #4,%d5
	cmp.w #128,%d5
	jbcc 9f
	move.w %d5,NY
	btst #0,8(%a6)
	sne %d3
	tst.b 0x4ead-0x8000(%a5)
	jbne 2f
	move.b 0x4eb7-0x8000(%a5),%d6
	move.b 0x4ebe-0x8000(%a5),%d7
	tst.b %d3
	jbeq 3f
	move.b 0x4eb9-0x8000(%a5),%d7
	jbra 3f
2:	move.b 0x4ec6-0x8000(%a5),%d7
	move.b 0x4ecd-0x8000(%a5),%d6
	tst.b %d3
	jbeq 3f
	move.b 0x4ec8-0x8000(%a5),%d6
3:	cmp.w NYMIN,%d5
	scc NFDUP			| the line where the road splits has been drawn already
	jbcc 1f
	move.w %d5,NYMIN
1:	lea NKEY,%a0
	lsl.w #2,%d5
	adda.w %d5,%a0
	move.b %d6,(%a0)+
	move.b %d7,(%a0)+
	lea 0xd700-0x8000(%a5),%a1
	moveq #0,%d0
	move.b 0x4f93-0x8000(%a5),%d0
	move.b 2(%a1,%d0.w),(%a0)
	jbsr NROW
	tst.b NFDUP
	jbeq 1f
	jbsr NCLRL
1:	move.w 0x500(%a2),%d4		| kerbs go by both branches together, so they match the road before the fork
	rol.w #8,%d4
	move.w 0x300(%a2),%d0
	rol.w #8,%d0
	sub.w %d0,%d4
	move.w 0x200(%a2),%d0
	rol.w #8,%d0
	add.w %d0,%d4
	move.w (%a2),%d0
	rol.w #8,%d0
	KERBW
	move.w %d5,NKW
	move.w 0x300(%a2),%d0
	rol.w #8,%d0
	move.w 0x500(%a2),%d4
	rol.w #8,%d4
	jbsr NSPAN2
	move.w (%a2),%d0
	rol.w #8,%d0
	move.w 0x200(%a2),%d4
	rol.w #8,%d4
	jbsr NSPAN2
	tst.b 0x4ead-0x8000(%a5)
	jbeq 9f
	move.w 0x100(%a2),%d0
	jbsr NLANE
6:	move.w 0x400(%a2),%d0
	jbsr NLANE
9:	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
| ---------------------------------------------------------------- background
| placeholder background from the stage's own hills: 24 lines, 768 + 320 pixels, 4 planes
BGW = 768
BGB = (BGW+336)/2
NBGMK:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	st NBGOK
	clr.w NBGH
	move.l NBGA,%d0
	jbeq 6f
	movea.l %d0,%a0			| a drawn backdrop: lines, four colours, then 768 pixels a line
	lea NBG,%a1
	move.w (%a0)+,%d7
	move.w %d7,NBGH
	move.l (%a0)+,NBGX
	move.l (%a0)+,NBGX+4
	subq.w #1,%d7
4:	movea.l %a0,%a2
	moveq #BGW/32-1,%d6
5:	move.l (%a0)+,(%a1)+
	move.l (%a0)+,(%a1)+
	move.l (%a0)+,(%a1)+
	move.l (%a0)+,(%a1)+
	dbra %d6,5b
	move.w #(BGB-BGW/2)/4-1,%d6	| its start again
5:	move.l (%a2)+,(%a1)+
	dbra %d6,5b
	dbra %d7,4b
	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
6:	lea 0x59ab-0x8000(%a5),%a2
	lea NBG+23*BGB,%a3		| the game stores the lowest row first
	lea NTB,%a4
	moveq #23,%d7
1:	moveq #0,%d6			| source column
	movea.l %a3,%a1
	move.w #BGB/4-1,%d5		| 8 pixels at a time
	moveq #0,%d4
2:	moveq #0,%d0
	move.b (%a2,%d6.w),%d0
	lsl.w #2,%d0
	move.l (%a4,%d0.w),%d1
	lsl.l #4,%d1
	addq.w #1,%d6
	moveq #0,%d0
	move.b (%a2,%d6.w),%d0
	lsl.w #2,%d0
	or.l (%a4,%d0.w),%d1
	addq.w #1,%d6
	cmp.w #22,%d6
	jbne 3f
	moveq #0,%d6
3:	movep.l %d1,0(%a1)
	addq.l #1,%a1
	not.b %d4
	jbne 4f
	addq.l #6,%a1
4:	dbra %d5,2b
	lea 22(%a2),%a2
	lea -BGB(%a3),%a3
	dbra %d7,1b
	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
| the game's wrapped offset (d3, a step is four pixels, 22 of them) -> d4 = left edge of the screen in the backdrop
NBGHD:	move.w %d3,%d4
	sub.w NBO,%d4
	move.w %d3,NBO
	cmp.w #11,%d4
	jble 1f
	sub.w #22,%d4
1:	cmp.w #-11,%d4
	jbge 1f
	add.w #22,%d4
1:	lsl.w #2,%d4
	add.w NBX,%d4
	jbpl 1f
	add.w #BGW,%d4
1:	cmp.w #BGW,%d4
	jblt 1f
	sub.w #BGW,%d4
1:	move.w %d4,NBX
	sub.w #32,%d4			| the game's window starts 32 pixels in
	jbpl 1f
	add.w #BGW,%d4
1:	rts
| d2 lines of the backdrop from its line d1 on, at screen line d0, from its column d4 on
NBGDR:
	lea NBG,%a0
	mulu #BGB,%d1
	adda.l %d1,%a0
	move.w %d4,%d5
	lsr.w #4,%d5
	lsl.w #3,%d5
	adda.w %d5,%a0
	and.w #15,%d4
	neg.w %d4
	and.w #15,%d4
	jbne 2f
	subq.l #8,%a0			| no shift: the extra first word is not used
2:	movea.l NSCR,%a1
	move.w %d0,%d3
	mulu #160,%d3
	adda.l %d3,%a1
	moveq #-1,%d3
	move.l %d3,B_EM1.w
	move.w %d3,B_EM3.w
	move.w #8,B_SXI.w
	move.w #8,B_DXI.w
	move.w #BGB-20*8,B_SYI.w
	move.w #8,B_DYI.w
	or.b #0x80,%d4			| first source word is preloaded
	move.b %d4,B_SKW.w
	moveq #3,%d6
3:	move.l %a0,B_SRC.w
	move.l %a1,B_DST.w
	move.w #20,B_XC.w
	move.w %d2,B_YC.w
	move.w #0x0203,B_HOP.w
	BGO
	addq.l #2,%a0
	addq.l #2,%a1
	dbra %d6,3b
	cmp.w #SKL,%d0
	jbge 9f
	move.w %d2,%d3
	move.w %d0,%d2
	moveq #0,%d0
	moveq #20,%d1
	jbsr NMARK
9:	rts
| hills (hook 4d11): d0 = playfield line of the lowest row, d1 = its row, d2 = rows, d3 = first column's offset 0..21
NHILL:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	tst.b NBGOK
	jbne 1f
	jbsr NBGMK
1:	tst.w NBGH
	jbeq 1f				| drawn backdrops are taller: NSKY does them
	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
1:	jbsr NBGHD
	move.w %d0,NHZN			| the horizon: the line below their lowest row, whether that is hidden or not
	add.w %d1,NHZN
	add.w #SKYL+1,NHZN
	neg.w %d1
	add.w #24,%d1
	sub.w %d2,%d1			| bitmap row of the top line
	| d2 rows ending at line d0
	add.w #SKYL,%d0
	sub.w %d2,%d0
	addq.w #1,%d0			| top line
	jbsr NBGDR
9:	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
| a drawn backdrop (from NSKY): it can still show above a crest that hides all 24 lines of the CPC's hills, so its place comes
| from the horizon. d1 = lowest line of the sky, moved up to where the backdrop begins
NBGTL:	tst.b NBGOK
	jbne 1f
	jbsr NBGMK
1:	tst.w NBGH
	jbeq 9f
	move.b 0x4d45-0x8000(%a5),%d0	| tunnel
	or.b 0x4561-0x8000(%a5),%d0
	btst #0,%d0
	jbne 9f
	movem.l %d2-%d4/%a4,-(%sp)
	move.w %d1,-(%sp)
	moveq #22,%d3
	moveq #0,%d0
	move.b 0x4cc4-0x8000(%a5),%d0
	sub.w %d0,%d3
	jbsr NBGHD			| d4 = column
	move.w (%sp)+,%d1
	moveq #0,%d2
	move.b 0x4c7f-0x8000(%a5),%d2	| height of the road
	moveq #127,%d3
	sub.w %d2,%d3
	move.b 0x1694-0x8000(%a5),(%a6)	| height of the horizon
	move.b 0x1693-0x8000(%a5),1(%a6)
	sub.w (%a6),%d2			| lines hidden behind the crest
	jbpl 1f
	moveq #0,%d2
1:	moveq #24,%d0			| lines the CPC had
	sub.w %d2,%d0
	jbpl 1f
	moveq #0,%d0
1:	cmp.w %d3,%d0
	jble 1f
	move.w %d3,%d0
1:	add.w %d1,%d0			| lowest line that shows
	move.w %d0,%d3
	add.w %d2,%d3
	add.w #SKYL+1,%d3
	move.w %d3,NHZN
	neg.w %d2
	add.w NBGH,%d2			| lines that show
	jble 8f
	add.w #SKYL+1,%d0
	sub.w %d2,%d0			| first one on the screen
	moveq #0,%d3			| and in the picture
	cmp.w #HSPLY,%d0
	jbge 1f
	moveq #HSPLY,%d3		| not among the read-outs: its own colours begin below them
	sub.w %d0,%d3
	sub.w %d3,%d2
	jble 8f
	moveq #HSPLY,%d0
1:	move.w %d3,%d1
	move.w %d0,-(%sp)
	jbsr NBGDR
	move.w (%sp)+,%d1
	sub.w #SKYL+1,%d1
8:	movem.l (%sp)+,%d2-%d4/%a4
9:	rts
| sky (hook 4d4f): d0.b = CPC colour, d1 = playfield line of its lowest line
NSKY:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	movea.l NBUF,%a4
	moveq #5,%d4
	cmp.b #0xc0,%d0
	jbne 1f
	moveq #0,%d4
1:	jbsr NBGTL
1:	add.w #SKYL+1,%d1		| number of sky lines
	move.w %d1,%d3
	move.w 2(%a4),%d2
	cmp.b 1(%a4),%d4
	jbeq 2f
	moveq #0,%d2			| all of it
	lea TSD,%a0
	moveq #SKL-1,%d0
3:	move.l #ALLG,(%a0)+
	dbra %d0,3b
2:	move.b %d4,1(%a4)
	move.w %d3,2(%a4)
	sub.w %d2,%d3
	moveq #0,%d0
	moveq #20,%d1
	moveq #15,%d5
	jbsr NFILL
	cmp.w #SKL,%d2
	jbge 4f
	tst.w %d3
	jble 4f
	jbsr NMARK
4:	| ground that was sky or hills last time
	move.w NYMIN,%d2
	add.w #SKYL,%d2
	move.w 4(%a4),%d3
	move.w %d2,4(%a4)
	sub.w %d2,%d3
	moveq #12,%d4
	moveq #12,%d5
	jbsr NFILL
	st (%a4)			| buffer is good
	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
| ---------------------------------------------------------------- sprites
| NS_X left edge (screen), NS_B screen line of row 0 (the lowest), NS_SRC cpc address, NS_W bytes per row, NS_H rows,
| NS_M bit 0 mirrored, bit 7 upside down, NS_C lowest line that may be drawn
TALL = 96				| height of the ready-tiled posts
NSPR:	| find it among the converted ones
	move.w NS_SRC,%d0
	moveq #0,%d1
	move.b NS_W+1,%d1
	lsl.w #8,%d1
	move.b NS_M,%d1
	and.b #1,%d1
	move.w %d0,%d2
	add.w %d1,%d2
	ror.b #1,%d2
	add.w NS_H,%d2
	and.w #1023,%d2
	mulu #12,%d2
	lea NHASH,%a0
	adda.w %d2,%a0
1:	tst.w (%a0)
	jbeq 3f
	cmp.w (%a0),%d0
	jbne 2f
	cmp.w 2(%a0),%d1
	jbne 2f
	move.w NS_H,%d2
	cmp.w 4(%a0),%d2
	jbeq 4f
2:	lea 12(%a0),%a0
	cmpa.l #NHASH+1024*12,%a0
	jbcs 1b
	lea NHASH,%a0
	jbra 1b
3:	jbsr NCONV
4:	move.b 6(%a0),NS_PL
	move.l 8(%a0),NS_P
	move.w NS_W,%d0
	move.w %d0,%d1
	lsl.w #2,%d1
	move.w %d1,NS_PW
	addq.w #3,%d0
	lsr.w #2,%d0
	addq.w #1,%d0
	mulu #10,%d0
	move.w %d0,NS_STR
	move.w NS_R,%d1			| only so many of the lowest rows
	beq.s 5f
	move.w NS_H,%d2
	sub.w %d1,%d2
	move.w %d1,NS_H
	mulu %d2,%d0
	add.l %d0,NS_P
5:	jbra NBLIT
| new sprite: a0 = free slot, d0/d1 = key
NCONV:	move.l %a0,-(%sp)
	move.w NS_W,%d2
	addq.w #3,%d2
	lsr.w #2,%d2
	addq.w #1,%d2			| words, one of them blank
	mulu #10,%d2
	move.w %d2,%d3
	mulu NS_H,%d3			| bytes
2:	movea.l NARP,%a1
	move.l NHP,%d4
	add.l %d3,%d4
	cmp.l 4(%a1),%d4
	jbls 1f
	addq.l #8,%a1			| does not fit: on to the next place
	move.l %a1,NARP
	move.l (%a1),NHP
	jbne 2b
	jbsr NFLUSH			| no more: start again
	st NBGOK
	jbra 2b
1:	movea.l NHP,%a1
	move.l %d4,NHP
	movea.l (%sp),%a0
	move.w %d0,(%a0)
	move.w %d1,2(%a0)
	move.w NS_H,4(%a0)
	move.l %a1,8(%a0)
	clr.l NS_OR
	movea.l %d4,%a1			| write from the last row up, as the source runs bottom to top
	suba.w %d2,%a1
	move.w %d2,NCRB
	move.l %a5,%d4
	move.w %d0,%d4
	movea.l %d4,%a2			| source
	move.w NS_T,NS_TC
	move.l %a2,NS_TS
	lea NTB,%a3
	lea NTM,%a4
	move.w NS_H,NCNT
NCR:	move.l %a1,-(%sp)
	move.w NS_W,%d7			| bytes left
	movea.l %a2,%a0
	btst #0,NS_M
	jbeq 1f
	adda.w %d7,%a0
1:
NCW:	moveq #0,%d4			| four CPC bytes -> one word of mask and planes
	moveq #-1,%d5
	moveq #0,%d6			| planes, left half
	moveq #3,%d3
2:	lsl.w #4,%d5
	lsl.l #4,%d4
	tst.w %d7
	jbgt 3f
	or.b #15,%d5
	jbra 5f
3:	subq.w #1,%d7
	moveq #0,%d0
	btst #0,NS_M
	jbeq 4f
	move.b -(%a0),%d0
	lea 0x8600-0x8000(%a5),%a6
	move.b (%a6,%d0.w),%d0
	jbra 41f
4:	move.b (%a0)+,%d0
41:	or.b (%a4,%d0.w),%d5
	lsl.w #2,%d0
	or.l (%a3,%d0.w),%d4
5:	cmp.w #2,%d3
	jbne 6f
	move.l %d4,%d6
	moveq #0,%d4
6:	dbra %d3,2b
	move.w %d5,(%a1)+
	or.l %d6,NS_OR
	or.l %d4,NS_OR
	movep.l %d6,0(%a1)
	movep.l %d4,1(%a1)
	addq.l #8,%a1
	tst.w %d7
	jbgt NCW
	move.w #-1,(%a1)+		| blank word
	clr.l (%a1)+
	clr.l (%a1)+
	movea.l (%sp)+,%a1
	suba.w NCRB,%a1
	adda.w NS_W,%a2
	subq.w #1,NS_TC			| tiled: from the start again
	bne.s 1f
	movea.l NS_TS,%a2
	move.w NS_T,NS_TC
1:	subq.w #1,NCNT
	jbne NCR
	lea ST,%a6
	movea.l (%sp)+,%a0
	lea NS_OR,%a1			| which planes have any colour: bit 3 = plane 0
	moveq #0,%d4
	moveq #3,%d5
1:	tst.b (%a1)+
	beq.s 2f
	bset %d5,%d4
2:	dbra %d5,1b
	move.b %d4,6(%a0)
	rts
| ---- the 8 passes: for each plane, cut the shape out, then put the colour in
NBLIT:	move.w NS_STR,%d6		| bytes per row; NS_PW is the width in pixels
	| lines
	move.w NS_B,%d0			| line of the lowest row
	move.w %d0,%d1
	sub.w NS_H,%d1
	addq.w #1,%d1			| top line
	move.w NS_C,%d2
	cmp.w %d2,%d0
	jble 1f
	move.w %d2,%d0
1:	moveq #0,%d3			| rows skipped at the top
	tst.w %d1
	jbpl 1f
	move.w %d1,%d3
	neg.w %d3
	moveq #0,%d1
1:	move.w %d0,%d4
	sub.w %d1,%d4
	addq.w #1,%d4			| lines
	jble 9f
	movea.l NS_P,%a0
	move.w %d6,%d5
	tst.b NS_M
	jbpl 1f
	neg.w %d5			| upside down: start at the other end
	move.w NS_H,%d2
	subq.w #1,%d2
	sub.w %d3,%d2
	move.w %d2,%d3
1:	mulu %d6,%d3
	adda.l %d3,%a0
	move.w %d5,NCRB			| signed row step
	| columns
	move.w NS_X,%d0
	move.w %d0,%d2
	and.w #15,%d2			| shift
	asr.w #4,%d0			| c0
	move.w NS_PW,%d3
	add.w NS_X,%d3
	subq.w #1,%d3			| last pixel
	moveq #15,%d5
	and.w %d3,%d5
	add.w %d5,%d5
	lea NRM,%a1
	move.w (%a1,%d5.w),NEM3
	asr.w #4,%d3			| c1
	cmp.w #20,%d0
	jbge 9f
	tst.w %d3
	jbmi 9f
	moveq #-1,%d5			| masks
	lsr.w %d2,%d5
	move.w %d5,NEM1
	move.b %d2,NSKW
	tst.w %d0
	jbpl 2f
	| cut off on the left
	move.w #-1,NEM1
	neg.w %d0
	tst.w %d2
	jbeq 1f
	subq.w #1,%d0
	bset #7,NSKW
1:	mulu #10,%d0
	adda.w %d0,%a0
	moveq #0,%d0
2:	cmp.w #19,%d3
	jble 2f
	move.w #-1,NEM3
	moveq #19,%d3
2:	sub.w %d0,%d3
	addq.w #1,%d3			| destination words
	cmp.w #1,%d3
	jbne 2f
	move.w NEM3,%d5
	and.w %d5,NEM1
2:	| touched rectangle: column d0, words d3, line d1, lines d4
	movem.l %d1/%d3-%d4,-(%sp)
	move.w %d1,%d2
	move.w %d3,%d1
	move.w %d4,%d3
	jbsr NRECT
	movem.l (%sp)+,%d1/%d3-%d4
	movea.l NSCR,%a1
	mulu #160,%d1
	adda.l %d1,%a1
	lsl.w #3,%d0
	adda.w %d0,%a1
	move.w NEM1,B_EM1.w
	move.w #-1,B_EM2.w
	move.w NEM3,B_EM3.w
	move.w #10,B_SXI.w
	move.w #8,B_DXI.w
	move.w %d3,%d0
	subq.w #1,%d0
	move.w %d0,%d2
	lsl.w #3,%d2
	neg.w %d2
	add.w #160,%d2
	move.w %d2,B_DYI.w
	btst #7,NSKW			| source words read per line
	jbeq 1f
	addq.w #1,%d0
1:	mulu #10,%d0
	move.w NCRB,%d2
	sub.w %d0,%d2
	move.w %d2,B_SYI.w
	move.b NSKW,B_SKW.w
	move.w %d3,%d0
	SLICE 0,4
	lea 2(%a0),%a2			| colour planes
	moveq #3,%d7
	move.l %a0,NS_MA
3:	move.l NS_MA,B_SRC.w
	move.l %a1,B_DST.w
	move.w %d3,B_XC.w
	move.w %d4,B_YC.w
	move.w #0x0201,B_HOP.w		| screen AND mask
	BGOX
	btst %d7,NS_PL
	beq.s 4f
	move.l %a2,B_SRC.w
	move.l %a1,B_DST.w
	move.w %d3,B_XC.w
	move.w %d4,B_YC.w
	move.w #0x0207,B_HOP.w		| screen OR colour
	BGOX
4:	addq.l #2,%a2
	addq.l #2,%a1
	dbra %d7,3b
9:	rts
| ---- the same in rectangles (bands.py): solid ones are copied, one pass a plane; only the rest needs cutting out.
| NS_BL -> how many; first line, lines, first pixel, pixels, solid, kinds of plane (0 mixed, 1 all clear, 2 all set). Never upside down
NBANDS:	movem.l %d0-%d7/%a0-%a5,-(%sp)
	move.w NS_B,%d6
	move.w %d6,%d7
	sub.w NS_H,%d7
	addq.w #1,%d7			| top line
	move.w NS_C,%d5
	cmp.w %d5,%d6
	bge.s 1f
	move.w %d6,%d5
1:	addq.w #1,%d5			| line below the last one that may be drawn
	| what has to be wiped next time: the lot
	move.w NS_X,%d0
	move.w %d0,%d1
	add.w NS_PW,%d1
	tst.w %d0
	bpl.s 1f
	moveq #0,%d0
1:	cmp.w #320,%d1
	ble.s 1f
	move.w #320,%d1
1:	cmp.w %d0,%d1
	jble 99f
	subq.w #1,%d1
	lsr.w #4,%d0
	lsr.w #4,%d1
	sub.w %d0,%d1
	addq.w #1,%d1
	move.w %d7,%d2
	bpl.s 1f
	moveq #0,%d2
1:	move.w %d5,%d3
	sub.w %d2,%d3
	jble 99f
	jbsr NRECT
	move.w NS_X,%d4
	moveq #15,%d6
	and.w %d4,%d6			| shift
	movea.l NS_BL,%a3
	lea B_SRC.w,%a4			| (first of the registers used for every pass)
	move.w #-1,B_EM2.w
	move.w #10,B_SXI.w
	move.w #8,B_DXI.w
	move.w (%a3)+,NCNT
	jbra 90f
10:	move.w (%a3)+,%d0		| lines d1 to d1+d2-1, starting with row d0
	move.w (%a3)+,%d2
	move.w %d0,%d1
	add.w %d7,%d1
	bpl.s 1f
	add.w %d1,%d2
	sub.w %d1,%d0
	moveq #0,%d1
1:	move.w %d5,%d3
	sub.w %d1,%d3
	cmp.w %d3,%d2
	ble.s 1f
	move.w %d3,%d2
1:	tst.w %d2
	jble 88f
	movea.l NS_P,%a0
	mulu NS_STR,%d0
	adda.l %d0,%a0
	movea.l NSCR,%a1
	mulu #160,%d1
	adda.l %d1,%a1
	move.w (%a3)+,%d0		| pixels d0 to d0+d3-1, on the screen from d1
	move.w (%a3)+,%d3
	move.w %d0,%d1
	add.w %d4,%d1
	bpl.s 1f
	add.w %d1,%d3
	sub.w %d1,%d0
	moveq #0,%d1
1:	add.w %d1,%d3
	cmp.w #320,%d3
	ble.s 1f
	move.w #320,%d3
1:	subq.w #1,%d3			| last one on the screen
	cmp.w %d1,%d3
	jblt 87f
	move.w %d0,-(%sp)
	and.w #15,%d0
	add.w %d6,%d0
	lsr.w #4,%d0			| 1: starts in the middle of a source word
	move.w %d0,%a2
	move.w (%sp)+,%d0
	lsr.w #4,%d0
	mulu #10,%d0
	adda.w %d0,%a0
	moveq #15,%d0			| masks
	and.w %d1,%d0
	add.w %d0,%d0
	lea NLM,%a5
	move.w (%a5,%d0.w),%d0
	swap %d2			| (lines kept in the upper half)
	move.w #15,%d2
	and.w %d3,%d2
	add.w %d2,%d2
	lea NRM,%a5
	move.w (%a5,%d2.w),%d2
	move.w %d2,B_EM3.w
	lsr.w #4,%d1
	lsr.w #4,%d3
	sub.w %d1,%d3			| words - 1
	bne.s 1f
	and.w %d2,%d0
1:	move.w %d0,B_EM1.w
	lsl.w #3,%d1
	adda.w %d1,%a1
	move.w %d3,%d1
	lsl.w #3,%d1
	neg.w %d1
	add.w #160,%d1
	move.w %d1,B_DYI.w
	move.w %d3,%d1
	add.w %a2,%d1
	mulu #10,%d1
	neg.w %d1
	add.w NS_STR,%d1
	move.w %d1,B_SYI.w
	move.w %a2,%d0
	ror.b #1,%d0
	or.b %d6,%d0
	move.b %d0,B_SKW.w
	addq.w #1,%d3
	move.w %d3,%d0
	swap %d3
	swap %d2
	move.w %d2,%d3			| words, lines
	SLICE 0,3
	move.w (%a3)+,%d0
	jbeq 50f
	| ---- solid
	move.w (%a3)+,%d1
	addq.l #2,%a0
	moveq #3,%d2
20:	moveq #3,%d0
	and.w %d1,%d0
	lsr.w #2,%d1
	add.w %d0,%d0
	move.l %a0,(%a4)
	move.l %a1,B_DST.w
	move.l %d3,B_XC.w
	move.w 30f(%pc,%d0.w),B_HOP.w
	BGOX
	addq.l #2,%a0
	addq.l #2,%a1
	dbra %d2,20b
	jbra 90f
30:	.dc.w 0x0203,0x0000,0x000f
	| ---- to be cut out
50:	move.w (%a3)+,%d1
	lea 2(%a0),%a2
	moveq #3,%d2
51:	moveq #3,%d0
	and.w %d1,%d0
	lsr.w #2,%d1
	move.l %a0,(%a4)
	move.l %a1,B_DST.w
	move.l %d3,B_XC.w
	cmp.w #2,%d0
	bne.s 52f
	move.w #0x020d,B_HOP.w		| screen OR shape
	BGOX
	bra.s 53f
52:	move.w #0x0201,B_HOP.w		| screen AND mask
	BGOX
	tst.w %d0
	bne.s 53f
	btst %d2,NS_PL
	beq.s 53f
	move.l %a2,(%a4)
	move.l %a1,B_DST.w
	move.l %d3,B_XC.w
	move.w #0x0207,B_HOP.w		| screen OR colour
	BGOX
53:	addq.l #2,%a2
	addq.l #2,%a1
	dbra %d2,51b
	jbra 90f
88:	addq.l #4,%a3
87:	addq.l #4,%a3
90:	subq.w #1,NCNT
	jbpl 10b
99:	movem.l (%sp)+,%d0-%d7/%a0-%a5
	rts
| hook 276c. HL -> height, B column, C bytes skipped, E bytes per row, A' visible bytes, IY segment
NOBJ:	movem.l %d0-%d7/%a0-%a5,-(%sp)
	movea.l %d3,%a0
	moveq #0,%d5
	move.b (%a0),%d5
	jbeq 9f
	move.w %d5,NS_H
	move.b -1(%a0),%d7
	and.b #1,%d7
	moveq #0,%d6
	move.b %d2,%d6
	move.w %d6,NS_W
	| left edge
	move.w %d1,(%a6)
	moveq #0,%d0
	move.b (%a6),%d0		| B
	moveq #0,%d4
	move.b %d1,%d4			| C
	tst.b %d7
	jbeq 1f
	| mirrored: C counts what is hidden on the right; anything else missing is on the left
	move.w %d6,%d4
	moveq #0,%d3
	move.b 8(%a6),%d3
	sub.w %d3,%d4
	tst.w %d0
	jbne 2f
1:	sub.w %d4,%d0
2:	lsl.w #2,%d0
	moveq #3,%d3
	and.b NFRAC,%d3
	add.w %d3,%d0
	moveq #32,%d3
	tst.b SMODE
	jbeq 3f
	moveq #0,%d3
	cmp.b #1,SMODE
	jbeq 3f
	moveq #64,%d3
3:	add.w %d3,%d0
	move.w %d0,NS_X
	st DRAWN
	tst.b SMODE			| the extra passes are for what the first one could not show
	jbeq 4f
	cmp.b #1,SMODE
	jbne 3f
	cmp.w #32,%d0
	jbge 9f
	jbra 4f
3:	move.w NS_W,%d3
	lsl.w #2,%d3
	add.w %d0,%d3
	cmp.w #288,%d3
	jble 9f
4:
	move.b 1(%a0),1(%a6)
	move.b 2(%a0),(%a6)
	move.w (%a6),NS_SRC
	| height above the ground
	move.b 0x276d-0x8000(%a5),%d4
	ext.w %d4
	jbmi 1f
	cmp.w #32,%d4
	jblt 1f
	sub.w #256,%d4
1:	moveq #0,%d3
	move.b (%a3),%d3
	add.w #SKYL,%d3
	move.w %d4,%d6
	jbsr NGRND
	move.b 0x27f5-0x8000(%a5),%d4
	jbeq 7f
	cmp.b #1,%d4
	jbeq 6f
	| repeated piece up to the full height
	tst.b TDONE
	jbne 9f
	st TDONE
	move.b %d7,NS_M
	sub.w TEXTN,%d3			| last line above it
	| from a tall sprite made of as many of them as go into TALL lines; cut off at the top
	move.w NS_H,%d1
	move.w %d1,NS_T
	moveq #TALL,%d0
	divu %d1,%d0
	bne.s 4f
	moveq #1,%d0
4:	mulu %d0,%d1			| its height
5:	move.w NS_B,%d0
	sub.w %d3,%d0			| rows still to do
	jble 5f
	move.w %d1,NS_H
	cmp.w %d1,%d0
	ble.s 55f
	move.w %d1,%d0
55:	move.w %d0,NS_R
	movem.w %d0-%d1/%d3,-(%sp)
	jbsr NSPR
	movem.w (%sp)+,%d0-%d1/%d3
	sub.w %d0,NS_B
	jbra 5b
5:	clr.w NS_T
	clr.w NS_R
	jbra 9f
6:	or.b #0x80,%d7
7:	move.b %d7,NS_M
	jbsr NSPR
9:	movem.l (%sp)+,%d0-%d7/%a0-%a5
	rts
| hook 2860: fixed sprite. NS_* already set by the hook except position: d0 = x (game), d1 = playfield line of the lowest row
NFIX:	movem.l %d0-%d7/%a0-%a5,-(%sp)
	and.w #255,%d0
	add.w #32,%d0
	move.w %d0,NS_X
	and.w #255,%d1
	add.w #SKYL,%d1
	move.w %d1,NS_B
	move.w #199,NS_C
	lea CARTAB,%a0			| part of the player's car?
	move.w NS_SRC,%d0
1:	move.w (%a0)+,%d1
	jbeq 3f
	cmp.w %d0,%d1
	jbeq 2f
	lea 12(%a0),%a0
	jbra 1b
2:	tst.b NS_M
	jbeq 2f
	addq.l #6,%a0			| facing the other way
2:	move.w (%a0)+,%d1
	add.w %d1,NS_X
	move.w (%a0)+,%d1
	add.w %d1,NS_B
	move.w (%a0)+,%d1
	jbmi 3f				| only moved
	lsl.w #2,%d1
	lea CARBL,%a0
	move.l (%a0,%d1.w),NS_BL
	lea CARP,%a0
	movea.l (%a0,%d1.w),%a0
	jbsr NCSPR
	jbne 4f
	move.w (%a0)+,%d0
	move.w %d0,NS_PW
	add.w #15,%d0
	lsr.w #4,%d0
	mulu #10,%d0
	move.w %d0,NS_STR
	move.w (%a0)+,NS_H
	move.w (%a0)+,%d0
	move.b %d0,NS_PL
	move.l %a0,NS_P
	clr.b NS_M
	jbsr NBANDS
	jbra 4f
3:	jbsr NSPR
4:	movem.l (%sp)+,%d0-%d7/%a0-%a5
	rts
| ---------------------------------------------------------------- flat pieces
| line d2 (screen), pixels d0..d1-1, CPC colour byte d3. all kept but d4
NHF:	movem.l %d0-%d3/%d5-%d7/%a0-%a1,-(%sp)
	cmp.w #200,%d2
	jbcc 9f
	tst.w %d0
	jbpl 1f
	moveq #0,%d0
1:	cmp.w #320,%d1
	jble 1f
	move.w #320,%d1
1:	cmp.w %d0,%d1
	jble 9f
	and.w #255,%d3
	lsl.w #2,%d3
	lea NTB,%a0
	move.l (%a0,%d3.w),%d6
	move.l %d6,%d7
	lsl.l #4,%d7
	or.l %d6,%d7			| a byte per plane
	lea NPAT,%a0
	movep.l %d7,0(%a0)
	movep.l %d7,1(%a0)
	movem.l (%a0),%d6-%d7
	movea.l NSCR,%a1
	mulu #160,%d2
	adda.l %d2,%a1
	subq.w #1,%d1
	move.w %d0,%d2
	lsr.w #4,%d2
	move.w %d1,%d3
	lsr.w #4,%d3
	sub.w %d2,%d3
	lsl.w #3,%d2
	adda.w %d2,%a1
	and.w #15,%d0
	and.w #15,%d1
	add.w %d0,%d0
	add.w %d1,%d1
	lea NLM(%pc),%a0
	move.w (%a0,%d0.w),%d0
	move.w 32(%a0,%d1.w),%d1
	tst.w %d3
	jbne 2f
	and.w %d1,%d0
	jbsr 6f
	jbra 9f
2:	jbsr 6f
	jbra 4f
3:	move.l %d6,(%a1)+
	move.l %d7,(%a1)+
4:	subq.w #1,%d3
	jbne 3b
	move.w %d1,%d0
	jbsr 6f
9:	movem.l (%sp)+,%d0-%d3/%d5-%d7/%a0-%a1
	rts
6:	move.w %d0,%d2			| one word group through mask d0
	swap %d0
	move.w %d2,%d0
	move.l %d6,%d2
	and.l %d0,%d2
	move.l %d7,%d4
	and.l %d0,%d4
	not.l %d0
	and.l %d0,(%a1)
	or.l %d2,(%a1)+
	and.l %d0,(%a1)
	or.l %d4,(%a1)+
	rts
| d4 lines of it, d2 the lowest: by the blitter if there is more than one. all kept
NHR:	cmp.w #1,%d4
	bgt.s 1f
	jbeq NHF1
	rts
1:	movem.l %d0-%d7/%a0-%a2,-(%sp)
	tst.w %d2			| nothing off the screen
	jbmi 9f
	move.w %d2,%d5
	sub.w %d4,%d5
	addq.w #1,%d5			| topmost
	bpl.s 1f
	moveq #0,%d5
1:	move.w #199,%d6
	cmp.w %d6,%d2
	bgt.s 1f
	move.w %d2,%d6
1:	sub.w %d5,%d6
	addq.w #1,%d6			| lines
	jble 9f
	tst.w %d0
	bpl.s 1f
	moveq #0,%d0
1:	cmp.w #320,%d1
	ble.s 1f
	move.w #320,%d1
1:	subq.w #1,%d1
	cmp.w %d0,%d1
	jblt 9f
	and.w #255,%d3
	lsl.w #2,%d3
	lea NTB,%a0
	move.l (%a0,%d3.w),%d3		| a nibble for each half of each plane: 4 pixels
	movea.l NSCR,%a1
	mulu #160,%d5
	adda.l %d5,%a1
	moveq #15,%d2
	and.w %d0,%d2
	add.w %d2,%d2
	lea NLM(%pc),%a0
	move.w (%a0,%d2.w),%d2
	moveq #15,%d5
	and.w %d1,%d5
	add.w %d5,%d5
	move.w 32(%a0,%d5.w),%d5
	move.w #-1,B_EM2.w
	move.w %d5,B_EM3.w
	lsr.w #4,%d0
	lsr.w #4,%d1
	sub.w %d0,%d1
	bne.s 1f
	and.w %d5,%d2
1:	move.w %d2,B_EM1.w
	lsl.w #3,%d0
	adda.w %d0,%a1
	move.w %d1,%d0
	lsl.w #3,%d0
	neg.w %d0
	add.w #160,%d0
	move.w %d0,B_DYI.w
	move.w #8,B_DXI.w
	clr.b B_SKW.w
	addq.w #1,%d1
	swap %d1
	move.w %d6,%d1			| words, lines
	moveq #3,%d7
2:	rol.l #8,%d3			| this plane
	moveq #15,%d0
	and.b %d3,%d0
	bne.s 3f
	clr.w B_HOP.w
	bra.s 5f
3:	cmp.b #15,%d0
	bne.s 4f
	move.w %d0,B_HOP.w
	bra.s 5f
4:	move.b %d0,%d2			| a pattern
	lsl.b #4,%d2
	or.b %d2,%d0
	move.b %d0,(%a6)
	move.b %d0,1(%a6)
	move.w (%a6),%d0
	swap %d0
	move.w (%a6),%d0
	lea 0xffff8a00.w,%a2
	.rept 8
	move.l %d0,(%a2)+
	.endr
	move.w #0x0103,B_HOP.w
5:	move.l %a1,B_DST.w
	move.l %d1,B_XC.w
	BGO
	addq.l #2,%a1
	dbra %d7,2b
9:	movem.l (%sp)+,%d0-%d7/%a0-%a2
	rts
NHF1:	move.w %d4,-(%sp)
	jbsr NHF
	move.w (%sp)+,%d4
	rts
| gantry bar (hook 2508)
NBAR:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	movea.l %d3,%a0
	moveq #0,%d5
	move.b (%a0)+,%d5
	jbeq 9f
	moveq #0,%d2
	move.b 0x35(%a3),%d2
	move.b 0x250c-0x8000(%a5),%d0
	ext.w %d0
	sub.w %d0,%d2
	add.w #SKYL,%d2
	move.b (%a0)+,1(%a6)
	move.b (%a0),(%a6)
	move.l %a5,%d0
	move.w (%a6),%d0
	movea.l %d0,%a4
	moveq #0,%d6
	move.b %d1,%d6
	moveq #0,%d0
	move.b 0x253c-0x8000(%a5),%d0
	lsr.w #1,%d0
	moveq #64,%d1
	sub.w %d0,%d1
	jble 9f
	move.w %d6,%d0
	add.w %d0,%d1
	moveq #8,%d3
	tst.b SMODE
	jbeq 1f
	moveq #0,%d3
	cmp.b #1,SMODE
	jbeq 1f
	moveq #16,%d3
1:	add.w %d3,%d0
	add.w %d3,%d1
	lsl.w #2,%d0
	lsl.w #2,%d1
	movem.l %d0-%d3,-(%sp)
	sub.w %d5,%d2
	addq.w #1,%d2
	move.w %d5,%d3
	jbsr NRPX
	movem.l (%sp)+,%d0-%d3
2:	move.b (%a4)+,%d3
	moveq #0,%d4			| how many lines of this colour
3:	addq.w #1,%d4
	subq.w #1,%d5
	beq.s 4f
	cmp.b (%a4)+,%d3
	beq.s 3b
	subq.l #1,%a4
4:	tst.w %d2
	jbmi 9f
	jbsr NHR
	sub.w %d4,%d2
	tst.w %d5
	jbne 2b
9:	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
| remember a rectangle given in pixels: d0..d1, line d2, d3 lines. changed
NRPX:	tst.w %d2
	jbpl 1f
	add.w %d2,%d3
	moveq #0,%d2
1:	tst.w %d3
	jble 9f
	tst.w %d0
	jbpl 1f
	moveq #0,%d0
1:	cmp.w #320,%d1
	jble 1f
	move.w #320,%d1
1:	cmp.w %d0,%d1
	jble 9f
	subq.w #1,%d1
	lsr.w #4,%d0
	lsr.w #4,%d1
	sub.w %d0,%d1
	addq.w #1,%d1
	jbra NRECT
9:	rts
| tunnel mouth (hook 4608): d0.b = lines of wall above the crest, B = hidden lines
NTUN:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	move.b %d0,%d7
	ext.w %d7			| H: side walls
	move.w %d1,(%a6)
	move.b (%a6),%d6
	add.b %d0,%d6
	lsr.b #1,%d6
	move.b %d6,%d4
	lsr.b #2,%d4
	sub.b %d4,%d6
	and.w #255,%d6
	add.w %d7,%d6			| top of the lintel
	moveq #0,%d2
	move.b 0x35(%a3),%d2
	add.w #SKYL,%d2
	moveq #0,%d0
	move.b 0x4b(%a3),%d0
	subq.b #2,%d0
	add.b %d0,%d0
	not.b %d0
	subq.b #1,%d0
	lea 0x7a00-0x8000(%a5),%a0
	adda.w %d0,%a0
	move.w (%a0),%d4
	rol.w #8,%d4
	add.w #32,%d4
	move.w %d4,a_L
	move.w 0x300(%a0),%d4
	rol.w #8,%d4
	add.w #36,%d4
	move.w %d4,a_R
	move.w #0xf0,a_S
	move.b 0x46e1-0x8000(%a5),%d0
	jbeq 1f
	move.w #0xc0,a_S
	subq.b #1,%d0
	jbeq 1f
	move.w #-1,a_S
1:	movem.l %d2,-(%sp)
	move.w %d2,%d3
	addq.w #1,%d3
	moveq #0,%d0
	move.w #320,%d1
	moveq #0,%d2
	jbsr NRPX
	movem.l (%sp)+,%d2
	moveq #0,%d5
	move.b 0x4619-0x8000(%a5),%d3
	move.w %d7,%d4			| side walls: up to line d7, but not off the screen
	jbsr 7f
	jble 3f
	moveq #0,%d0
	move.w a_L,%d1
	jbsr NHR
	move.w a_R,%d0
	move.w #320,%d1
	jbsr NHR
	add.w %d4,%d5
	sub.w %d4,%d2
	jbmi 9f
3:	move.w %d6,%d4			| lintel: up to d6
	sub.w %d5,%d4
	jbsr 7f
	jble 3f
	moveq #0,%d0
	move.w #320,%d1
	jbsr NHR
	sub.w %d4,%d2
	jbmi 9f
3:	moveq #0,%d0
	move.w #320,%d1
	move.w a_S,%d3
	jbmi 9f
	| the rest in one go
	moveq #5,%d4
	st NSKV				| there is sky above the wall
	cmp.b #0xc0,%d3
	jbne 6f
	sf NSKV
	moveq #0,%d4
6:	move.w %d2,%d3
	addq.w #1,%d3
	moveq #0,%d0
	moveq #20,%d1
	moveq #0,%d2
	moveq #15,%d5
	jbsr NFILL
	jbra 9f
9:	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
7:	cmp.w %d2,%d4			| d4 = min(d4, d2 + 1)
	ble.s 71f
	move.w %d2,%d4
	addq.w #1,%d4
71:	tst.w %d4
	rts
| damage meter (hook 14f9): 16 x 85 pixels, 20 cells, one for each hit it takes, filling from the bottom. The cells are
| all in colour 11, which NDIM's part of the list builder sets to green, orange or red
DMX = 8					| left edge: a multiple of 8, but not of 16
DMY = 70				| top line
NDMG:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	moveq #DMX,%d0
	moveq #DMX+16,%d1
	moveq #DMY,%d2
	moveq #85,%d3
	jbsr NRPX
	moveq #20,%d6
	moveq #0,%d0
	move.b 0x1768-0x8000(%a5),%d0	| hits
	sub.w %d0,%d6			| cells still empty
	movea.l NSCR,%a1
	lea DMY*160+DMX/16*8(%a1),%a1
	lea 160,%a2
	| a row is two times four bytes, one for each plane: colour 2 = white, 11 = cell
	move.l #0x00003ffc,%d0		| top edge, with see-through corners
	jbsr NDMGE
	move.l #0x3ffc7ffe,%d0
	jbsr NDMGE
	move.l #0x00400000,%d0		| the two sides
	move.l #0x00020000,%d1
	move.l #0x175f0017,%d2		| first row of a cell, with a highlight
	move.l #0xf8fa00f8,%d3
	move.l #0x1f5f001f,%d4		| the other two
	move.l #0xf8fa00f8,%d5
	movep.l %d0,1(%a1)
	movep.l %d1,8(%a1)
	adda.l %a2,%a1
	moveq #19,%d7
1:	subq.w #1,%d6
	jbmi 2f
	movep.l %d0,1(%a1)
	movep.l %d1,8(%a1)
	adda.l %a2,%a1
	movep.l %d0,1(%a1)
	movep.l %d1,8(%a1)
	adda.l %a2,%a1
	movep.l %d0,1(%a1)
	movep.l %d1,8(%a1)
	jbra 3f
2:	movep.l %d2,1(%a1)
	movep.l %d3,8(%a1)
	adda.l %a2,%a1
	movep.l %d4,1(%a1)
	movep.l %d5,8(%a1)
	adda.l %a2,%a1
	movep.l %d4,1(%a1)
	movep.l %d5,8(%a1)
3:	adda.l %a2,%a1
	movep.l %d0,1(%a1)
	movep.l %d1,8(%a1)
	adda.l %a2,%a1
	dbra %d7,1b
	move.l #0x3ffc7ffe,%d0
	jbsr NDMGE
	move.l #0x00003ffc,%d0
	jbsr NDMGE
	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
| a row of black and white with see-through ends: d0 = white, shape
NDMGE:	move.w %d0,%d1
	not.w %d1
	swap %d0
	moveq #3,%d2
	movea.l %a1,%a0
1:	move.w %d1,%d3			| the 16 pixels lie across two groups
	lsr.w #8,%d3
	and.b %d3,1(%a0)
	and.b %d1,8(%a0)
	cmp.w #2,%d2
	jbne 2f
	move.w %d0,%d3
	lsr.w #8,%d3
	or.b %d3,1(%a0)
	or.b %d0,8(%a0)
2:	addq.l #2,%a0
	dbra %d2,1b
	adda.l %a2,%a1
	rts
| ---------------------------------------------------------------- end of a frame
NEND:	| read-outs over anything that was touched
	movem.l %d0-%d7/%a0-%a5,-(%sp)
	movea.l NSCR,%a0
	lea TSD,%a1
	lea NHG,%a2
	lea NHM,%a3
	lea NHC,%a4
	moveq #0,%d4			| line * 160
	moveq #SKL-1,%d6
1:	move.l (%a1)+,%d7
	beq.s 4f
	clr.l -4(%a1)
	and.l (%a2),%d7
	jbne 5f
4:	addq.l #4,%a2
	add.w #160,%d4
	dbra %d6,1b
	jbra 8f
5:	lea (%a0,%d4.w),%a5
	move.w %d4,%d5
	lsr.w #2,%d5
	lea (%a3,%d5.w),%a6
	move.l %a4,-(%sp)
	adda.w %d4,%a4
2:	add.l %d7,%d7
	bcs.s 3f
	addq.l #8,%a5
	addq.l #8,%a4
	addq.l #2,%a6
	bra.s 2b
3:	move.w (%a6),%d0
	swap %d0
	move.w (%a6)+,%d0
	move.l (%a4)+,%d2		| the picture where the mask is set, the layer elsewhere
	move.l (%a5),%d1
	eor.l %d2,%d1
	and.l %d0,%d1
	eor.l %d2,%d1
	move.l %d1,(%a5)+
	move.l (%a4)+,%d2
	move.l (%a5),%d1
	eor.l %d2,%d1
	and.l %d0,%d1
	eor.l %d2,%d1
	move.l %d1,(%a5)+
	tst.l %d7
	bne.s 2b
	movea.l (%sp)+,%a4
	jbra 4b
8:	lea ST,%a6
	| Timer B's list: two empty entries, then one for each line where anything changes, with ALL the colours that ever
	| change on the way down: a word for the timer, then 12, 13, 14, 15, 5, 11. That way the interrupt has nothing to
	| decide. The timer wants to know a count one interrupt before it starts, so an entry's count is the distance between
	| the next two; the first two distances are in the empty entries
	movea.l 0x34(%sp),%a5
	jbsr LTICK
	movea.l NPALC,%a0
	move.w 10(%a0),NLBLU		| colour 5 below the horizon
	lea ADMG,%a0			| damage meter: green, orange from 7 hits, red from 14
	cmp.b #7,0x1768-0x8000(%a5)
	jbcs 1f
	addq.l #2,%a0
	cmp.b #14,0x1768-0x8000(%a5)
	jbcs 1f
	addq.l #2,%a0
1:	move.w (%a0),NLMET
	move.w (%a0),NLMT0
	move.l NHUDC(%pc),NLTOP		| 12 to 15: the read-outs' at first
	move.l NHUDC+4(%pc),NLTOP+4
	move.w CUR,%d0
	mulu #NBND1-NBND0,%d0
	lea NBND0,%a0
	adda.w %d0,%a0
	move.l %a0,NBNEW
	lea 28(%a0),%a0
	moveq #0,%d6			| line of the last change
	move.w NYMIN,%d0
	add.w #SKYL,%d0			| first line of the ground
	clr.b NBGS
	movea.l NBUF,%a4
	cmp.b #5,1(%a4)
	jbne 1f
	st NSKV
1:	tst.b NSKV
	jbeq 5f				| no sky: in a tunnel
	lea LSTE,%a1
	move.w (%a1)+,%d3		| colour so far
	move.w NHZN,%d1
	jbne 1f
	move.w %d0,%d1
1:	sub.w #64,%d1
	moveq #15,%d2
2:	move.w (%a1)+,%d4
	cmp.w %d4,%d3
	jbeq 3f
	cmp.w %d0,%d1
	jbge 4f
	cmp.w #2,%d1
	jblt 3f
	cmp.w #HSPLY,%d1
	jble 21f
	jbsr NBGSP			| the backdrop's own colours come first
21:	move.w %d4,%d3
	move.w %d1,%d5
	jbsr NLSKY
3:	addq.w #4,%d1
	dbra %d2,2b
4:	jbsr NBGSP
5:	| the ground: three bytes a line, by the CPC's patterns
	lea NKEY,%a1
	move.w NYMIN,%d1
	lsl.w #2,%d1
	adda.w %d1,%a1
	lea NMIX,%a2
	movea.l LGGC,%a3
	movea.l LGRC,%a4
	lea LSTE+34,%a5
	suba.l %a6,%a6			| a6 and d4: two patterns known to mean the colours so far (they mostly take turns)
	subq.l #1,%a6			| none: something changes in any case
	move.l %a6,%d4
	move.w #HREDY-1,%d7
	sub.w %d0,%d7
	jbpl 2f
11:	move.w NHUDC+2(%pc),NLMET	| below the damage meter colour 11 is red
	move.w #199,%d7
	sub.w %d0,%d7
	jbmi 6f
2:	move.l (%a1)+,%d1
	cmp.l %a6,%d1
	beq.s 3f
	cmp.l %d4,%d1
	bne.s 7f
3:	addq.w #1,%d0
	dbra %d7,2b
	cmp.w #HREDY,%d0
	jbne 6f
	suba.l %a6,%a6
	subq.l #1,%a6
	move.l %a6,%d4
	jbra 11b
7:	move.l %a6,%d4
	movea.l %d1,%a6
	moveq #0,%d1
	move.b -4(%a1),%d1
	moveq #0,%d3
	move.b -3(%a1),%d3
	moveq #0,%d5
	move.b (%a3,%d1.w),%d5		| which ground colour
	jbmi 21f
	move.b (%a4,%d3.w),%d3
	jbmi 22f
	cmp.w #16,%d5
	jbne 23f
	add.w %d3,%d5			| tunnel: the road's stripe decides
23:	move.w (%a5,%d5.w),%d2
	swap %d2
	and.w #0xf8,%d5
	add.w %d3,%d5
	move.w 4(%a5,%d5.w),%d2
	jbra 24f
22:	move.b -3(%a1),%d3		| something else: as on the CPC
21:	moveq #0,%d5
	add.w %d1,%d1
	move.w (%a2,%d1.w),%d2
	swap %d2
	add.w %d3,%d3
	move.w (%a2,%d3.w),%d2
24:	moveq #0,%d1
	move.b -2(%a1),%d1
	add.w %d1,%d1
	move.w (%a2,%d1.w),%d3		| kerb: white, or red
	lsr.w #1,%d5			| from 8 to 4 bytes a set (d5 = 8 x set, perhaps + 2)
	and.w #0xc,%d5
	cmp.w #0x400,%d3
	jbeq 25f
	cmp.w #0xfff,%d3
	jbne 26f
	addq.w #2,%d5
25:	move.w 24(%a5,%d5.w),%d3
26:	tst.b %d4			| (the fourth byte of a pattern is always 0)
	bne.s 27f
	cmp.l -12(%a0),%d2		| other pattern, same colours
	bne.s 27f
	cmp.w -8(%a0),%d3
	jbeq 3b
27:	move.l %a6,%d4
	move.w %d0,%d1
	sub.w %d6,%d1
	move.w %d0,%d6
	move.b %d1,-27(%a0)
	addq.l #2,%a0
	move.l %d2,(%a0)+
	move.w %d3,(%a0)+
	move.w #0xfff,(%a0)+
	move.w NLBLU,(%a0)+
	move.w NLMET,(%a0)+
	jbra 3b
6:	st -27(%a0)			| 255: no more of them
	st -13(%a0)
	move.l %a0,NLEND
	lea ST,%a6
	move.l 0x34(%sp),%a5
	| ask the VBL to flip
1:	tst.l PEND			| with three screens the last picture may still be in the queue
	bne.s 1b
	move.l NBNEW,NBPEND
	jbsr NFADE
	clr.b NDRV
	clr.b LAZY
	clr.b RLCV
	clr.w RLNEXT
	clr.b SKYF
	clr.w CSTKN
	clr.b WDRAW
	NXCUR
	addq.l #1,FLIPS
	move.l NSCR,%d0
	move.l %d0,PEND
	jbsr FLIPNOW
	movem.l (%sp)+,%d0-%d7/%a0-%a5
	rts
| fades: the original blacks out more and more pixels; here the colours are dimmed
NFADE:	move.w #8,%d7
	cmp.b #2,0x1766-0x8000(%a5)
	jbne 3f
	move.l %a5,%d0
	move.b 0x12fa-0x8000(%a5),1(%a6)
	move.b 0x12fb-0x8000(%a5),(%a6)
	move.w (%a6),%d0
	movea.l %d0,%a0
	moveq #15,%d1
	moveq #0,%d7
1:	move.b (%a0)+,%d0
	btst #7,%d0
	jbeq 2f
	addq.w #1,%d7
2:	btst #6,%d0
	jbeq 2f
	addq.w #1,%d7
2:	dbra %d1,1b
	lsr.w #2,%d7
3:	move.w %d7,NDIM
	movea.l NPALC,%a0
	lea NPALP,%a1
	moveq #11,%d1
4:	move.w (%a0)+,%d0
	jbsr NDIMC
	move.w %d0,(%a1)+
	dbra %d1,4b
	move.w NPALP+10,(%a1)		| colour 5 on the ground
	move.w NLMT0,%d0		| damage meter
	jbsr NDIMC
	move.w %d0,NPALP+22
	lea NHUDC(%pc),%a0		| read-outs: yellow, red, orange; and red again for the bottom line
	lea NHPAL,%a1
	moveq #4,%d1
42:	move.w (%a0)+,%d0
	jbsr NDIMC
	move.w %d0,(%a1)+
	dbra %d1,42b
	tst.b NSKV
	jbeq 4f
	move.w LSTE,%d0			| and at the top of the sky
	jbsr NDIMC
	move.w %d0,NPALP+10
4:	cmp.w #8,%d7
	jbeq 9f
	movea.l NBNEW,%a0
	lea 28(%a0),%a0
5:	cmpa.l NLEND,%a0
	jbcc 9f
	addq.l #2,%a0
	moveq #5,%d1
6:	move.w (%a0),%d0
	jbsr NDIMC
	move.w %d0,(%a0)+
	dbra %d1,6b
	jbra 5b
9:	rts
| the backdrop's own colours, once, if it has any: a0 = list, d3 = colour 5 so far, d6 = line of the last entry
HREDY = 160				| from this line on colour 11 is red
HSPLY = 48				| and from this one 12 to 14 are the backdrop's
NBGSP:	tst.w NBGH
	jbeq 9f
	tst.b NBGS
	jbne 9f
	st NBGS
	move.l NBGX,NLTOP
	move.w NBGX+4,NLTOP+4
	moveq #HSPLY,%d5
	cmp.w %d5,%d6
	jbne NLSKY
	move.l NBGX,-12(%a0)		| together with the band that begins there
	move.w NBGX+4,-8(%a0)
9:	rts
| list entry above the horizon: line d5, colour 5 = d3
NLSKY:	move.w %d5,-(%sp)
	sub.w %d6,%d5
	move.w (%sp)+,%d6
	move.b %d5,-27(%a0)
	addq.l #2,%a0
	move.l NLTOP,(%a0)+
	move.l NLTOP+4,(%a0)+
	move.w %d3,(%a0)+
	move.w NLMET,(%a0)+
	rts
NHUDC:	.dc.w 0xff0,0xf00,0xfc3,0xfff,0xf00
NDIMC:	cmp.w #8,%d7			| d0 = STE colour times d7/8
	jbeq 9f
	movem.l %d1-%d5,-(%sp)
	moveq #2,%d5
	moveq #0,%d4
1:	move.w %d0,%d2
	and.w #15,%d2
	move.w %d2,%d3
	lsr.w #3,%d3
	and.w #7,%d2
	add.w %d2,%d2
	or.w %d3,%d2
	mulu %d7,%d2
	lsr.w #3,%d2
	move.w %d2,%d3
	lsr.w #1,%d3
	and.w #1,%d2
	lsl.w #3,%d2
	or.w %d3,%d2
	or.w %d2,%d4
	ror.w #4,%d4
	lsr.w #4,%d0
	dbra %d5,1b
	ror.w #4,%d4
	move.w %d4,%d0
	movem.l (%sp)+,%d1-%d5
9:	rts
| ---- colours for the CPC-format pictures (title menu, briefing): pens 12, 13, 14 move to 11, 10, 1, so that the
| read-outs can have 12 to 14 as usual
OTAB:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	lea OPEN(%pc),%a2
	lea NTB,%a0
	jbsr NMKT
	lea NTB,%a0
	lea SBT+1024,%a1
	jbsr NMKH
	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
OPEN:	.byte 0,0,2,3,4,5,6,7,8,9,15,11,11,10,1,15
	.balign 2
| ---------------------------------------------------------------- interrupts
| from the VBL, when a new picture goes on display (a0,a1,d0 free)
NVBL:	clr.b 0xfffffa1b.w		| timer B off
	move.l NBPEND,%d0
	jbne 1f
	clr.l NBCUR
	lea NPALO,%a0
	jbra 2f
1:	move.l %d0,NBCUR
	clr.l NBPEND
	lea NPALP,%a0
	move.w 10(%a0),NTOP
2:	lea 0xffff8240.w,%a1
	moveq #5,%d0
3:	move.l (%a0)+,(%a1)+
	dbra %d0,3b
	tst.l NBCUR			| 12 to 15: the read-outs' until the ground begins
	jbeq 4f
	move.w NPALP+22,NTPM
	lea NHPAL,%a0
	move.l (%a0),NTPH
	move.l 4(%a0),NTPH+4
4:	move.l (%a0)+,(%a1)+
	move.l (%a0)+,(%a1)+
	rts
| The interrupt comes at the end of the line before a change. If the blitter or a long instruction holds the CPU up, the
| change arrives part of the way along the line; that is accepted, waiting for the line's end cost 4% of all time
| every VBL: restart the list
NVBT:	clr.b 0xfffffa1b.w
	move.l NBCUR,%d0
	jbeq 9f
	move.w NTOP,0xffff824a.w	| the top of the sky: the ground has put colour 5 back to blue
	move.w NTPM,0xffff8256.w	| and has taken the damage meter's and the read-outs' colours
	move.l NTPH,0xffff8258.w
	move.l NTPH+4,0xffff825c.w
	movea.l %d0,%a0
	move.b 1(%a0),0xfffffa21.w	| lines to the first change
	move.b #8,0xfffffa1b.w
	move.b 15(%a0),0xfffffa21.w	| and from there to the second: loaded when the first count runs out
	lea 28(%a0),%a0
	move.l %a0,TIMB+4
9:	rts
TIMB:	move.l %a0,-(%sp)
	.dc.w 0x207c,0,0		| movea.l #n,%a0 (where the list has got to is kept in this instruction)
	move.w (%a0)+,0xfffffa20.w	| the timer's register is the low byte. It has to be in time for the next line's end
	move.l (%a0)+,0xffff8258.w	| the ground's before the others: they matter most
	move.l (%a0)+,0xffff825c.w
	move.w (%a0)+,0xffff824a.w
	move.w (%a0)+,0xffff8256.w
	move.l %a0,TIMB+4
	movea.l (%sp)+,%a0
	rte

| ---- before the CPC-format converter draws into a buffer that held a native picture
NOLD:	jbsr LRESET			| a briefing: the next picture of the road starts a stage
	movem.l %d0-%d1/%a0-%a1,-(%sp)
	move.w CUR,%d0
	move.w %d0,%d1
	mulu #NBUF1-NBUF0,%d0
	lea NBUF0,%a0
	adda.w %d0,%a0
	mulu #LINE1-LINE0,%d1
	lea LINE0,%a1
	adda.w %d1,%a1
	tst.b 6(%a0)
	beq.s 9f
	clr.b 6(%a0)
	clr.b (%a0)
	move.w #255,%d0
2:	clr.l (%a1)+
	dbra %d0,2b
	st HALL0
	st HALL0+2
	st HALL0+4
9:	movem.l (%sp)+,%d0-%d1/%a0-%a1
	rts

| ---------------------------------------------------------------- new artwork: one picture per item
| find it: d4.w = address of the game's data, d5 = 1 for the second (left-hand) entry -> a0 = its table or 0
NFIND:	lea NFMEM,%a0			| the same as last time, on this side of the road? (it is, mostly)
	tst.w %d4
	bpl.s 1f
	addq.l #8,%a0
1:	cmp.w (%a0)+,%d4
	bne.s 4f
	move.l NLSTC,%d0
	cmp.w (%a0)+,%d0
	bne.s 4f
	movea.l (%a0),%a0
	rts
4:	movea.l NLSTC,%a0
1:	move.w (%a0)+,%d0
	beq.s 3f
	cmp.w %d4,%d0
	beq.s 2f
	addq.l #4,%a0
	bra.s 1b
2:	move.l (%a0)+,%d0
	lea NFMEM,%a0
	tst.w %d4
	bpl.s 1f
	addq.l #8,%a0
1:	move.w %d4,(%a0)+
	move.w NLSTC+2,(%a0)+		| (and stage)
	move.l %d0,(%a0)
	movea.l %d0,%a0
	rts
3:	suba.l %a0,%a0
	rts
| hooks on the item handlers: DE = data, B = distance, IX -> x, d0.b = 1: placed from the left edge, 0: from the right.
| NFND is set if it has been dealt with
NITEM:	movem.l %d0-%d7/%a0-%a5,-(%sp)
	clr.b NFND
	move.w %d2,%d4
	and.w #255,%d0
	bset #15,%d4			| the two sides of the road have entries of their own
	tst.b %d0
	bne.s 1f
	bclr #15,%d4
1:	jbsr NFIND
	move.l %a0,%d0
	jbeq 9f
	st NFND
	tst.b SMODE			| drawn whole the first time round
	jbne 9f
	move.w (%a2),%d5
	rol.w #8,%d5			| x
	jbsr NBIG
9:	movem.l (%sp)+,%d0-%d7/%a0-%a5
	rts
| a0 = table, d5 = x (game), d1 = BC (B = distance), a3 = segment, d6 = lines above the ground
NBIG:	moveq #0,%d6
NBIG2:	moveq #0,%d0			| perspective size, as the game works it out
	move.b 0x1774-0x8000(%a5),%d0
	and.w #0xe0,%d0
	lsr.w #5,%d0
	mulu #22,%d0
	move.w %d1,(%a6)
	moveq #0,%d2
	move.b (%a6),%d2
	add.w %d2,%d0
	lea 0x7e00(%a5),%a1
	moveq #0,%d2
	move.b (%a1,%d0.w),%d2
	lea ALEV,%a1
1:	cmp.b (%a1)+,%d2
	bcc.s 2f
	addq.l #6,%a0
	bra.s 1b
2:	add.w (%a0)+,%d5
	add.w #32,%d5
	move.w %d5,NS_X
	movea.l (%a0),%a0
	neg.w %d6
	jbsr NGRND
	jbsr NCSPR			| ready-made code for it?
	beq.s 1f
	rts
1:	move.w (%a0)+,%d0
	move.w %d0,NS_PW
	add.w #15,%d0
	lsr.w #4,%d0
	mulu #10,%d0
	move.w %d0,NS_STR
	move.w (%a0)+,NS_H
	move.w (%a0)+,%d0
	move.b %d0,NS_PL
	move.l %a0,NS_P
	clr.b NS_M
	move.w NS_STR,%d0		| the rectangles come after the pixels
	mulu NS_H,%d0
	adda.l %d0,%a0
	move.l %a0,NS_BL
	jbra NBANDS
| where something stands: a3 = segment, d6 = lines below the segment's own (nearer to us), or above it if negative.
| -> NS_B = line of its lowest row, NS_C = last line that may be drawn. Only a crest (0x35(a3) above (a3)) hides anything
NGRND:	movem.l %d0-%d1,-(%sp)
	moveq #0,%d1
	move.b (%a3),%d1
	moveq #0,%d0
	move.b 0x35(%a3),%d0
	add.w #SKYL,%d0
	add.w #SKYL,%d1
	sub.w %d0,%d1			| lines hidden, at the segment itself
	jbgt 1f
	add.w %d6,%d0			| none
	move.w %d0,NS_B
	jbra 3f
1:	move.w %d0,NS_C			| behind a crest: coming nearer, it rises from behind it
	tst.w %d6
	jbmi 2f
	sub.w %d6,%d1
	jbpl 4f
	moveq #0,%d1
	jbra 4f
2:	add.w %d6,%d1
4:	add.w %d1,%d0
	move.w %d0,NS_B
	jbra 9f
3:	cmp.w #199,%d0
	jble 5f
	move.w #199,%d0
5:	move.w %d0,NS_C
9:	movem.l (%sp)+,%d0-%d1
	rts
| things in the road (hook 3660): IX = record, B = distance
NROAD:	movem.l %d0-%d7/%a0-%a5,-(%sp)
	clr.b NFND
	clr.b NFTG
	move.b 9(%a2),1(%a6)
	move.b 10(%a2),(%a6)
	move.w (%a6),%d4
	jbsr NFIND
	move.l %a0,%d0
	jbeq 9f
	cmp.b #0xff,15(%a2)		| the car being chased: the game goes on to its smoke, flames and arrow
	seq NFTG
	jbeq 1f
	st NFND
1:	tst.b SMODE
	jbne 9f
	move.b 2(%a2),1(%a6)
	move.b 3(%a2),(%a6)
	move.w (%a6),%d5
	move.b 16(%a2),%d6		| height off the ground
	sub.b 6(%a2),%d6
	ext.w %d6
	jbsr NBIG2
9:	movem.l (%sp)+,%d0-%d7/%a0-%a5
	rts
	.include "art.s"

| ---------------------------------------------------------------- light: sky, ground and road colours change with time
| LCUR = colours now, plain $RGB: 17 of the sky (top, then its bands from the top down), then dark ground, light ground,
| road beside dark, road beside light: normal, alternative, tunnel; then red and white kerb for each. LSTE = the same in the STE's bit order.
LSPD = 10				| VBLs between two steps towards the next colours
| start of a stage: straight to its first colours
LRESET:	movem.l %d0-%d2/%a0-%a2,-(%sp)
	clr.w LCLK
	clr.w LSTP
	move.w VBLC,LVBL
	movea.l LGTC,%a0
	lea LCUR,%a1
1:	move.w (%a0)+,%d0
	beq.s 9f
	moveq #0,%d1
2:	addq.w #1,%d1			| number of entries
	cmp.w #32767,(%a0)+
	bne.s 2b
	subq.w #1,%d1
	mulu %d0,%d1
	add.w %d1,%d1
	lea (%a0,%d1.w),%a2
	subq.w #1,%d0
3:	move.w (%a0)+,(%a1)+
	dbra %d0,3b
	movea.l %a2,%a0
	bra.s 1b
9:	bsr.s LCONV
	movem.l (%sp)+,%d0-%d2/%a0-%a2
	rts
LCONV:	lea LCUR,%a0
	lea LSTE,%a1
	moveq #34,%d2
1:	move.w (%a0)+,%d0
	move.w %d0,%d1
	lsr.w #1,%d0
	and.w #0x777,%d0
	and.w #0x111,%d1
	lsl.w #3,%d1
	or.w %d1,%d0
	move.w %d0,(%a1)+
	dbra %d2,1b
	rts
| once a picture (a5 = game memory): d0-d7,a0-a3 used
LTICK:	move.w VBLC,%d0
	move.w %d0,%d1
	sub.w LVBL,%d0			| time since the last picture
	move.w %d1,LVBL
	tst.b LTTL			| the clock stands still on the title screen
	jbne LTT
	cmp.w #25,%d0			| or in a pause
	bls.s 1f
	moveq #25,%d0
1:	add.w %d0,LSTP
	add.w LCLK,%d0
	cmp.w #30000,%d0
	bcc.s 1f
	move.w %d0,LCLK
1:	cmp.w #LSPD,LSTP
	jbcs 9f
	sub.w #LSPD,LSTP
	movea.l LGTC,%a0
	lea LCUR,%a1
	moveq #0,%d7			| anything changed?
2:	move.w (%a0)+,%d6		| colours in this list
	jbeq 8f
	moveq #-1,%d0			| which entry the clock is in
	moveq #0,%d1
	move.w LCLK,%d2
3:	addq.w #1,%d1
	move.w (%a0)+,%d3
	cmp.w #32767,%d3
	beq.s 4f
	cmp.w %d3,%d2
	bcs.s 3b
	addq.w #1,%d0
	bra.s 3b
4:	subq.w #1,%d1
	mulu %d6,%d1
	add.w %d1,%d1
	lea (%a0,%d1.w),%a3		| next list
	mulu %d6,%d0
	add.w %d0,%d0
	adda.w %d0,%a0
	subq.w #1,%d6
5:	move.w (%a1)+,%d0
	move.w (%a0)+,%d1
	cmp.w %d0,%d1
	beq.s 7f
	st %d7
	move.w #0x100,%d2		| red, green, blue: one step each
	move.w #0xf00,%d3
6:	move.w %d0,%d4
	and.w %d3,%d4
	move.w %d1,%d5
	and.w %d3,%d5
	cmp.w %d4,%d5
	beq.s 62f
	bcs.s 61f
	add.w %d2,%d0
	bra.s 62f
61:	sub.w %d2,%d0
62:	lsr.w #4,%d3
	lsr.w #4,%d2
	bne.s 6b
	move.w %d0,-2(%a1)
7:	dbra %d6,5b
	movea.l %a3,%a0
	jbra 2b
8:	tst.b %d7
	jbne LCONV
9:	rts
LTT:	clr.b LTTL
	rts
	.include "light.s"
| ---------------------------------------------------------------- the player's car: from its own 15 colours to this stage's
| palette, both ways round. d0 = 4 x (stage - 1)
NCARM:	movem.l %d0-%d7/%a0-%a6,-(%sp)
	lea ACAR,%a0
	movea.l (%a0,%d0.w),%a5		| colour for each of its colours; 255 = see-through
	lea CARIMG,%a0
	lea CARBUF,%a1
	lea CARP,%a2
1:	move.w (%a0)+,%d7		| width
	jbeq 9f
	move.w (%a0)+,NCMH
	move.w (%a0)+,NCMM
	movea.l (%a0)+,%a3
	clr.l (%a1)+			| (for cspr.s)
	clr.l (%a1)+
	move.l %a1,(%a2)+
	move.w %d7,(%a1)+
	move.w NCMH,(%a1)+
	move.l %a1,-(%sp)
	addq.l #2,%a1
	clr.l NCMO
	clr.l NCMO+4
2:	lea NCMR,%a4			| one row, a byte a pixel
	move.w %d7,%d6
	addq.w #1,%d6
	lsr.w #1,%d6
	subq.w #1,%d6
3:	moveq #0,%d0
	move.b (%a3)+,%d0
	move.w %d0,%d1
	lsr.w #4,%d0
	and.w #15,%d1
	move.b (%a5,%d0.w),(%a4)+
	move.b (%a5,%d1.w),(%a4)+
	dbra %d6,3b
	lea NCMR,%a4
	tst.w NCMM
	jbeq 3f
	adda.w %d7,%a4
3:	move.w %d7,%d6			| pixels left
4:	swap %d7
	move.w #15,%d7
5:	subq.w #1,%d6
	jbmi 7f
	tst.w NCMM
	jbne 6f
	move.b (%a4)+,%d0
	jbra 61f
6:	move.b -(%a4),%d0
61:	jbmi 7f
	add.w %d1,%d1			| solid
	lsr.b #1,%d0
	addx.w %d2,%d2
	lsr.b #1,%d0
	addx.w %d3,%d3
	lsr.b #1,%d0
	addx.w %d4,%d4
	lsr.b #1,%d0
	addx.w %d5,%d5
	jbra 8f
7:	add.w %d1,%d1			| see-through
	addq.w #1,%d1
	add.w %d2,%d2
	add.w %d3,%d3
	add.w %d4,%d4
	add.w %d5,%d5
8:	dbra %d7,5b
	swap %d7
	move.w %d1,(%a1)+
	move.w %d2,(%a1)+
	move.w %d3,(%a1)+
	move.w %d4,(%a1)+
	move.w %d5,(%a1)+
	or.w %d2,NCMO
	or.w %d3,NCMO+2
	or.w %d4,NCMO+4
	or.w %d5,NCMO+6
	tst.w %d6
	jbgt 4b
	subq.w #1,NCMH
	jbne 2b
	moveq #0,%d0			| which planes have anything in them: bit 3 = plane 0
	lea NCMO,%a4
	moveq #3,%d1
8:	tst.w (%a4)+
	beq.s 81f
	bset %d1,%d0
81:	dbra %d1,8b
	movea.l (%sp)+,%a4
	move.w %d0,(%a4)
	jbra 1b
9:	jbsr CSCARS
	movem.l (%sp)+,%d0-%d7/%a0-%a6
	rts
