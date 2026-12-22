| ---------------------------------------------------------------------------
| the sky above the playfield (72 lines x 80 CPC bytes: 8 left, 64 centre, 8 right)
| and the read-outs laid over it. The game's own dashboard is never shown; its
| digits and messages are lifted out of the emulated screen.
| TS sky+objects, HM/HC mask and colour of the text layer, HF text pixels, HS their colours
| ---------------------------------------------------------------------------
SKL = 72
TSZ = SKL*80
HM = TS+TSZ
HC = TS+2*TSZ
HF = TS+3*TSZ
HS = TS+4*TSZ
ALLG = 0xfffff000
HINIT:	lea HVARS,%a0
	move.w #(HVEND-HVARS)/4-1,%d0
1:	clr.l (%a0)+
	dbra %d0,1b
	lea TS,%a0
	move.w #TSZ*5/4-1,%d0
1:	clr.l (%a0)+
	dbra %d0,1b
	lea HM,%a0
	move.w #TSZ/4-1,%d0
	moveq #-1,%d1
1:	move.l %d1,(%a0)+
	dbra %d0,1b
	lea HSRC,%a0
	move.w #HSRCN-1,%d0
1:	move.w #0xc0c0,(%a0)+
	dbra %d0,1b
	move.b #15,HTICK
	move.w #0xc0c0,%d0
	jbra TSETC
| ---- start of a drawn frame: d0.w = sky colour
TSKY:	st SKYF
	cmp.w TSCOL,%d0
	jbne TSETC
	rts
TSETC:	movem.l %d0-%d2/%a0-%a1,-(%sp)
	move.w %d0,TSCOL
	move.w %d0,%d1
	swap %d1
	move.w %d0,%d1
	lea TS,%a0
	move.w #TSZ/16-1,%d0
1:	move.l %d1,(%a0)+
	move.l %d1,(%a0)+
	move.l %d1,(%a0)+
	move.l %d1,(%a0)+
	dbra %d0,1b
	lea TSD,%a0
	lea TPM,%a1
	move.l #ALLG,%d1
	moveq #SKL-1,%d0
1:	clr.l (%a0)+
	move.l %d1,(%a1)+
	move.l %d1,(%a1)+
	dbra %d0,1b
	movem.l (%sp)+,%d0-%d2/%a0-%a1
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
| ---- d6 = game column, d3 = width -> d6 = first visible sky column, d3 = last+1, d2 = cut off on the left, d1 = on the right. carry set if nothing visible
TCLIP:	movem.l %d4-%d5,-(%sp)
	moveq #8,%d4			| limits: d4 <= column < d5
	moveq #72,%d5
	tst.b SMODE
	jbeq 3f
	cmp.b #1,SMODE
	jbne 1f
	moveq #0,%d4
	tst.b PLOTC
	jbne 4f
	moveq #8,%d5
	jbra 4f
1:	add.w #16,%d6
	moveq #80,%d5
	tst.b PLOTC
	jbne 4f
	moveq #72,%d4
	jbra 4f
3:	addq.w #8,%d6
4:	add.w %d6,%d3
	moveq #0,%d1
	moveq #0,%d2
	cmp.w %d5,%d3
	jble 1f
	move.w %d3,%d1
	sub.w %d5,%d1
	move.w %d5,%d3
1:	cmp.w %d4,%d6
	jbge 1f
	move.w %d4,%d2
	sub.w %d6,%d2
	move.w %d4,%d6
1:	cmp.w %d6,%d3
	sle %d4
	add.b %d4,%d4
	movem.l (%sp)+,%d4-%d5
	rts
| ---- tiled column: d0.b = its height, d1.b = lines already below it
TTILE:	movem.l %d0-%d1,-(%sp)
	and.w #255,%d0
	and.w #255,%d1
	add.w %d1,%d0
	move.w %d0,TEXTN
	clr.b TDONE
	movem.l (%sp)+,%d0-%d1
	rts
| ---- the part of a sprite that is higher than the playfield (hook at 276c)
| HL -> height byte, C = bytes skipped per row, B = column, E = bytes per row, A' = visible bytes
TSPR:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	cmp.b #1,0x27f5-0x8000(%a5)
	jbeq 9f
	movea.l %d3,%a0
	moveq #0,%d5
	move.b (%a0),%d5		| height
	jbeq 9f
	move.b 0x276d-0x8000(%a5),%d4	| height above the ground, negated
	ext.w %d4
	jbmi 1f
	cmp.w #32,%d4
	jblt 1f
	sub.w #256,%d4
1:	moveq #0,%d0
	move.b (%a3),%d0
	move.w %d0,%d7
	add.w %d4,%d7			| line of row 0
	tst.b 0x27f5-0x8000(%a5)
	jbeq 2f
	tst.b TDONE
	jbne 9f
	st TDONE
	sub.w TEXTN,%d0
	jbra 3f
2:	move.w %d7,%d0
	sub.w %d5,%d0
3:	addq.w #1,%d0			| top line
	jbpl 9f
	cmp.w #-SKL,%d0
	jbge 1f
	moveq #-SKL,%d0
1:	move.w %d0,TTOP
	moveq #-1,%d0
	cmp.w %d0,%d7
	jbge 1f
	move.w %d7,%d0
1:	move.w %d0,TBOT
	cmp.w TTOP,%d0
	jblt 9f
	sub.w %d0,%d7			| source row at the bottom line
	| source
	move.b -1(%a0),TMIR
	move.b 1(%a0),1(%a6)
	move.b 2(%a0),(%a6)
	moveq #0,%d0
	move.b %d1,%d0
	add.w (%a6),%d0
	move.l %a5,%d4
	move.w %d0,%d4
	movea.l %d4,%a4
	move.w %d2,%d4
	and.w #255,%d4
	move.w %d4,TSTR
	move.w %d1,(%a6)
	moveq #0,%d6
	move.b (%a6),%d6
	moveq #0,%d3
	move.b 8(%a6),%d3
	jbsr TCLIP
	jbcs 9f
	btst #0,TMIR
	jbeq 1f
	move.w %d1,%d2
1:	adda.w %d2,%a4
	move.w %d6,%d0
	move.w %d3,%d1
	subq.w #1,%d1
	jbsr GMASK
	move.l %d0,%d1			| d1 = groups
	move.l %a4,TBASE
	ext.l %d7
	divu %d5,%d7
	swap %d7			| row within the tile
	move.w TSTR,%d0
	mulu %d7,%d0
	adda.l %d0,%a4
	move.w TBOT,%d0
	move.w %d0,%d4
	sub.w TTOP,%d4
	move.w %d4,TCNT
	add.w #SKL,%d0
	lea TSD,%a2
	move.w %d0,%d4
	lsl.w #2,%d4
	adda.w %d4,%a2
	addq.l #4,%a2
	mulu #80,%d0
	lea TS,%a3
	adda.l %d0,%a3
	btst #0,TMIR
	jbeq 1f
	adda.w %d3,%a3
	jbra 2f
1:	adda.w %d6,%a3
2:	sub.w %d6,%d3
	subq.w #1,%d3			| bytes - 1
	moveq #0,%d0
	lea 0x8700-0x8000(%a5),%a5
	lea -256(%a5),%a6
TROW:	or.l %d1,-(%a2)
	movea.l %a4,%a0
	movea.l %a3,%a1
	move.w %d3,%d6
	btst #0,TMIR
	jbne 3f
2:	move.b (%a0)+,%d0
	jbeq 1f
	move.b (%a5,%d0.w),%d4
	and.b (%a1),%d4
	or.b %d0,%d4
	move.b %d4,(%a1)
1:	addq.l #1,%a1
	dbra %d6,2b
	jbra 5f
3:	move.b (%a0)+,%d0
	move.b (%a6,%d0.w),%d0
	move.b (%a5,%d0.w),%d4
	and.b -(%a1),%d4
	or.b %d0,%d4
	move.b %d4,(%a1)
	dbra %d6,3b
5:	lea -80(%a3),%a3
	adda.w TSTR,%a4
	addq.w #1,%d7
	cmp.w %d5,%d7
	jbne 1f
	moveq #0,%d7
	movea.l TBASE,%a4
1:	subq.w #1,TCNT
	jbpl TROW
	lea -0x700(%a5),%a5
	lea ST,%a6
9:	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
| ---- gantry bar above the playfield (hook at 2508): rows of one value
TBAR:	movem.l %d0-%d7/%a0-%a4,-(%sp)
	movea.l %d3,%a0
	moveq #0,%d5
	move.b (%a0)+,%d5
	moveq #0,%d7
	move.b 0x35(%a3),%d7
	move.b 0x250c-0x8000(%a5),%d0
	ext.w %d0
	sub.w %d0,%d7			| bottom line
	move.w %d7,%d0
	sub.w %d5,%d0
	addq.w #1,%d0			| top line
	jbpl 9f
	cmp.w #-SKL,%d0
	jbge 1f
	moveq #-SKL,%d0
1:	move.w %d0,TTOP
	moveq #-1,%d4
	cmp.w %d4,%d7
	jbge 1f
	move.w %d7,%d4
1:	cmp.w TTOP,%d4
	jblt 9f
	sub.w %d4,%d7
	move.b (%a0)+,1(%a6)
	move.b (%a0),(%a6)
	move.l %a5,%d0
	move.w (%a6),%d0
	movea.l %d0,%a4
	adda.w %d7,%a4
	moveq #0,%d6
	move.b %d1,%d6
	moveq #0,%d0
	move.b 0x253c-0x8000(%a5),%d0
	lsr.w #1,%d0
	moveq #64,%d3
	sub.w %d0,%d3
	jble 9f
	jbsr TCLIP
	jbcs 9f
	jbsr TROWS
9:	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
| lines d4 (bottom) up to TTOP, columns d6..d3-1, values from a4
TROWS:	move.w %d6,%d0
	move.w %d3,%d1
	subq.w #1,%d1
	jbsr GMASK
	move.w %d4,%d5
	sub.w TTOP,%d5
	add.w #SKL,%d4
	lea TSD,%a2
	move.w %d4,%d1
	lsl.w #2,%d1
	adda.w %d1,%a2
	addq.l #4,%a2
	mulu #80,%d4
	lea TS,%a3
	adda.l %d4,%a3
	adda.w %d6,%a3
	sub.w %d6,%d3
	subq.w #1,%d3
1:	or.l %d0,-(%a2)
	move.b (%a4)+,%d1
	movea.l %a3,%a1
	move.w %d3,%d2
2:	move.b %d1,(%a1)+
	dbra %d2,2b
	lea -80(%a3),%a3
	dbra %d5,1b
	rts
| ---- tunnel mouth (hook at 4608): d0.b = lines of side wall left above the crest, B = lines hidden by it
TTUN:	movem.l %d0-%d7/%a0-%a4,-(%sp)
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
	add.w %d7,%d6			| H+T: up to the top of the lintel
	moveq #0,%d5
	move.b 0x35(%a3),%d5		| y
	move.b 0x4619-0x8000(%a5),%d4
	move.b %d4,(%a6)
	move.b %d4,1(%a6)
	move.w (%a6),%d4		| wall colour
	swap %d4
	move.w (%a6),%d4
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
	addq.w #5,%d1
	move.w 0x300(%a0),%d2		| right edge
	rol.w #8,%d2
	asr.w #3,%d2
	addq.w #4,%d2
	move.l #0xf0f0f0f0,%d3		| colour above the lintel
	move.b 0x46e1-0x8000(%a5),%d0
	jbeq 1f
	subq.b #1,%d0
	jbne 7f
	move.l #0xc0c0c0c0,%d3
	jbra 1f
7:	moveq #0,%d3			| leave what is there
1:	addq.w #1,%d5			| row number of line -1
	lea TS+TSZ,%a0
	lea TSD+4*SKL,%a1
	moveq #SKL-1,%d0
2:	lea -80(%a0),%a0
	subq.l #4,%a1
	cmp.w %d6,%d5
	jbge 4f
	cmp.w %d7,%d5
	jblt 5f
	move.l %d4,-(%sp)		| lintel
3:	movea.l %a0,%a2
	moveq #4,%d4
	move.l %d0,-(%sp)
	move.l 4(%sp),%d0
33:	move.l %d0,(%a2)+
	move.l %d0,(%a2)+
	move.l %d0,(%a2)+
	move.l %d0,(%a2)+
	dbra %d4,33b
	move.l #ALLG,(%a1)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d4
	jbra 8f
4:	tst.l %d3
	jbeq 8f
	move.l %d3,%d4
	cmp.w TSCOL,%d3
	jbne 44f
	tst.l (%a1)
	jbeq 8f
44:	move.l %d4,-(%sp)
	jbra 3b
5:	movea.l %a0,%a2			| side walls
	move.l #ALLG,(%a1)
	move.l %d3,-(%sp)
	moveq #0,%d3
6:	cmp.w %d1,%d3
	jblt 66f
	cmp.w %d2,%d3
	jblt 67f
66:	move.w %d4,(%a2)
67:	addq.l #2,%a2
	addq.w #1,%d3
	cmp.w #40,%d3
	jbne 6b
	move.l (%sp)+,%d3
8:	addq.w #1,%d5
	dbra %d0,2b
	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
| ---- fade (called from WFADE): a0 = 8 pairs of mask bytes
TFADE:	movem.l %d0-%d3/%a0-%a1,-(%sp)
	lea TS,%a1
	moveq #7,%d2
1:	move.b (%a0)+,(%a6)
	move.b (%a0)+,1(%a6)
	move.w (%a6),%d0
	swap %d0
	move.w (%a6),%d0
	move.l %a1,-(%sp)
	moveq #SKL/8-1,%d3
2:	moveq #4,%d1
3:	and.l %d0,(%a1)+
	and.l %d0,(%a1)+
	and.l %d0,(%a1)+
	and.l %d0,(%a1)+
	dbra %d1,3b
	lea 560(%a1),%a1
	dbra %d3,2b
	movea.l (%sp)+,%a1
	lea 80(%a1),%a1
	dbra %d2,1b
	lea TSD,%a1
	moveq #SKL-1,%d0
	move.l #ALLG,%d1
1:	move.l %d1,(%a1)+
	dbra %d0,1b
	movem.l (%sp)+,%d0-%d3/%a0-%a1
	rts
| ---------------------------------------------------------------- text layer
| bring the text layer up to date with the game's (hidden) dashboard. a5 = RAM+$8000
HUDUP:	addq.b #1,HTICK
	move.b HTICK,%d0
	and.b #15,%d0
	jbne 1f
	st PDIRTY
	st MDIRTY
1:	move.l %a5,%d0
	move.b 0x1645-0x8000(%a5),(%a6)
	clr.b 1(%a6)
	move.w (%a6),%d0
	movea.l %d0,%a3			| screen page
	lea HTAB,%a4
	lea HSRC,%a1
HBLK:	move.w (%a4),%d0
	bmi HBEND
	jbeq 3f
	cmp.w #3,%d0
	jbeq HDIG
	jbhi HPOP
	subq.w #1,%d0
	jbne 1f
	move.b HTICK,%d0		| labels: now and then
	and.b #15,%d0
	jbeq 3f
	jbra 2f
1:	tst.b MDIRTY
	jbne 3f
2:	move.w 6(%a4),%d0		| skip the block
	mulu 8(%a4),%d0
	add.w %d0,%d0
	adda.w %d0,%a1
	lea 20(%a4),%a4
	jbra HBLK
3:	moveq #0,%d6			| cell
4:	lea HLAD,%a2
	adda.w 4(%a4),%a2
	move.w %d6,%d5
	add.w %d5,%d5
	add.w 2(%a4),%d5
	lea (%a3,%d5.w),%a0
	cmp.w #4,(%a4)
	bne.s 41f
	move.l %a5,%d0			| the pop-up exists in the page at c000 only
	move.w #0xc000,%d0
	add.w %d5,%d0
	movea.l %d0,%a0
41:	move.w 8(%a4),%d4
	subq.w #1,%d4
	move.w 10(%a4),%d2
	moveq #0,%d3
	tst.w 16(%a4)
	jbne 9f
5:	move.w (%a2),%d1
	adda.w %d2,%a2
	move.w (%a0,%d1.w),%d0
	cmp.w (%a1)+,%d0
	jbne 7f
6:	dbra %d4,5b
	tst.b %d3
	jbeq 8f
	jbsr HCELL
	jbra 8f
7:	move.w %d0,-2(%a1)
	moveq #1,%d3
	jbra 6b
8:	addq.w #1,%d6
	cmp.w 6(%a4),%d6
	jbne 4b
	lea 20(%a4),%a4
	jbra HBLK
9:	move.w (%a2),%d1		| message: odd addresses
	adda.w %d2,%a2
	move.b (%a0,%d1.w),(%a6)
	move.b 1(%a0,%d1.w),1(%a6)
	move.w (%a6),%d0
	cmp.w (%a1)+,%d0
	jbeq 1f
	move.w %d0,-2(%a1)
	moveq #1,%d3
1:	dbra %d4,9b
	tst.b %d3
	jbeq 8b
	jbsr HCELL
	jbra 8b
| bonus pop-up: only while its timer runs, once more after that, and now and then
HPOP:	move.b HTICK,%d0
	and.b #15,%d0
	jbeq 3b
	move.b 0x1762-0x8000(%a5),%d0
	move.b POPT,%d1
	move.b %d0,POPT
	or.b %d1,%d0
	jbne 3b
	jbra 2b
| the big digits: four rows are enough to tell them apart, and finished digits are cached
HDIG:	lea HLAD,%a2
	adda.w 4(%a4),%a2
	move.w (%a2),%d2
	move.w 8(%a2),%d3
	move.w 12(%a2),%d4
	move.w 20(%a2),%d5
	movea.l %a3,%a0
	adda.w 2(%a4),%a0
	moveq #0,%d6
1:	move.w (%a0,%d2.w),%d0
	cmp.w (%a1)+,%d0
	jbne 3f
	move.w (%a0,%d3.w),%d0
	cmp.w (%a1)+,%d0
	jbne 4f
	move.w (%a0,%d4.w),%d0
	cmp.w (%a1)+,%d0
	jbne 5f
	move.w (%a0,%d5.w),%d0
	cmp.w (%a1)+,%d0
	jbne 6f
2:	addq.l #2,%a0
	addq.w #1,%d6
	cmp.w 6(%a4),%d6
	jbne 1b
	lea 20(%a4),%a4
	jbra HBLK
3:	addq.l #2,%a1
4:	addq.l #2,%a1
5:	addq.l #2,%a1
6:	move.w (%a0,%d5.w),-(%a1)
	move.w (%a0,%d4.w),-(%a1)
	move.w (%a0,%d3.w),-(%a1)
	move.w (%a0,%d2.w),-(%a1)
	movem.l %d2-%d5/%a3-%a4,-(%sp)
	move.l (%a1)+,%d2
	move.l (%a1)+,%d3
	move.w 12(%a4),%d5
	add.w %d6,%d5
	add.w %d6,%d5			| destination
	lea HM,%a3
	adda.w %d5,%a3
	lea DGC,%a2
	move.w DGN,%d1
	jbra 8f
7:	cmp.l (%a2),%d2
	jbne 71f
	cmp.l 4(%a2),%d3
	jbeq 9f
71:	lea 76(%a2),%a2
8:	dbra %d1,7b
	jbsr HCELL			| first time: build it, then remember it
	cmp.w #12,DGN
	jbcc 10f
	addq.w #1,DGN
	move.l %d2,(%a2)+
	move.l %d3,(%a2)+
	moveq #16,%d1
81:	move.w (%a3),(%a2)+
	move.w TSZ(%a3),(%a2)+
	lea 80(%a3),%a3
	dbra %d1,81b
	jbra 10f
9:	addq.l #8,%a2
	moveq #0,%d1
	move.w %d5,%d1
	divu #80,%d1
	move.w %d1,%d4
	swap %d1
	lsr.w #2,%d1
	move.l #0x80000000,%d0
	lsr.l %d1,%d0
	lsl.w #3,%d4
	lea TPM,%a4
	adda.w %d4,%a4
	moveq #16,%d1			| only the lines that differ are redrawn
91:	move.l (%a2)+,%d2
	move.w (%a3),%d3
	swap %d3
	move.w TSZ(%a3),%d3
	cmp.l %d2,%d3
	bne.s 92f
	addq.l #8,%a4
	lea 80(%a3),%a3
	dbra %d1,91b
	bra.s 10f
92:	move.w %d2,TSZ(%a3)
	swap %d2
	move.w %d2,(%a3)
	or.l %d0,(%a4)+
	or.l %d0,(%a4)+
	lea 80(%a3),%a3
	dbra %d1,91b
10:	movem.l (%sp)+,%d2-%d5/%a3-%a4
	jbra 2b
HBEND:	clr.b MDIRTY
	tst.b PDIRTY
	jbeq HMSG
	clr.b PDIRTY
	| the face on the radio: 8 bytes x 40 lines, opaque while there is one
	lea HLAD+16,%a2
	moveq #39,%d4
	moveq #0,%d5
1:	move.w (%a2)+,%d1
	lea 43(%a3,%d1.w),%a0
	moveq #7,%d3
2:	move.b (%a0)+,%d0
	or.b %d0,%d5
	dbra %d3,2b
	dbra %d4,1b
	and.b #0x3f,%d5			| anything but black?
	sne %d5
	jbne 3f
	tst.b PSHOWN
	jbeq HMSG
3:	move.b %d5,PSHOWN
	lea HLAD+16,%a2
	lea HF+PDEST,%a1
	moveq #0,%d6
4:	move.w (%a2)+,%d1
	lea 43(%a3,%d1.w),%a0
	moveq #7,%d3
	lea TSZ(%a1),%a4
5:	move.b %d5,(%a1)+
.ifdef NAT
	moveq #0,%d0
	move.b (%a0)+,%d0
	move.l %a0,-(%sp)
	lea HCOP,%a0
	move.b (%a0,%d0.w),(%a4)+
	movea.l (%sp)+,%a0
.else
	move.b (%a0)+,(%a4)+
.endif
	dbra %d3,5b
	lea 72(%a1),%a1
	addq.w #1,%d6
	cmp.w #40,%d6
	jbne 4b
	move.w #PDEST,%d0
	moveq #8,%d1
	moveq #40,%d2
	jbsr HCOMP
HMSG:	rts
PDEST = 5*80+58
| one changed cell. a4 = block, d6 = cell, a0 = source column
HCELL:	movem.l %d2-%d6/%a0-%a4,-(%sp)
	lea HLAD,%a2
	adda.w 4(%a4),%a2
	add.w %d6,%d6
	add.w 12(%a4),%d6
	lea HF,%a1
	adda.w %d6,%a1
	lea TSZ(%a1),%a3
	move.w 14(%a4),%d4
	subq.w #1,%d4
	lea HFG0,%a5
	tst.w 16(%a4)
	jbeq 1f
	lea HFG1,%a5
1:	lea 256(%a5),%a6
	moveq #0,%d0
2:	move.w (%a2)+,%d1
	move.b (%a0,%d1.w),%d0
	move.b (%a5,%d0.w),(%a1)
	move.b (%a6,%d0.w),(%a3)
	move.b 1(%a0,%d1.w),%d0
	move.b (%a5,%d0.w),1(%a1)
	move.b (%a6,%d0.w),1(%a3)
	lea 80(%a1),%a1
	lea 80(%a3),%a3
	dbra %d4,2b
	lea ST,%a6
	move.w #0x8000,-2(%a6)
	movea.l -4(%a6),%a5
	move.w %d6,%d0
	moveq #2,%d1
	add.w 18(%a4),%d1
	move.w 14(%a4),%d2
	jbsr HCOMP
	movem.l (%sp)+,%d2-%d6/%a0-%a4
	rts
| recompose mask and colour: d0 = offset, d1 = bytes, d2 = lines (one more is done for the shadow)
HCOMP:	movem.l %d0-%d7/%a0-%a3,-(%sp)
	| groups touched -> both screens
	moveq #0,%d3
	move.w %d0,%d3
	divu #80,%d3
	move.w %d3,%d4			| line
	swap %d3			| column
	move.w %d1,%d5
	move.w %d3,%d0
	add.w %d3,%d1
	subq.w #1,%d1
	jbsr GMASK
	lea TPM,%a0
	lsl.w #3,%d4
	adda.w %d4,%a0
	move.w %d2,%d3
1:	or.l %d0,(%a0)+
	or.l %d0,(%a0)+
	dbra %d3,1b
	lea HF,%a0
	adda.w 2(%sp),%a0
	subq.w #1,%d5
2:	movea.l %a0,%a1
	move.w %d5,%d7
	move.b -81(%a1),%d6		| pixel to the left in the row above
3:	add.b %d6,%d6
	and.b #0xaa,%d6
	move.b -80(%a1),%d0
	move.b %d0,%d4
	lsr.b #1,%d0
	and.b #0x55,%d0
	or.b %d6,%d0			| shadow
	move.b %d4,%d6
	move.b (%a1),%d1		| text
	move.b %d1,%d3
	not.b %d3
	and.b %d3,%d0
	move.b %d0,%d4
	or.b %d1,%d4
	not.b %d4
	move.b %d4,-2*TSZ(%a1)		| mask
.ifdef NAT
	moveq #0,%d0
.else
	and.b #0xc0,%d0
.endif
	and.b TSZ(%a1),%d1
	or.b %d1,%d0
	move.b %d0,-TSZ(%a1)		| colour
	addq.l #1,%a1
	dbra %d7,3b
	lea 80(%a0),%a0
	dbra %d2,2b
	movem.l (%sp)+,%d0-%d7/%a0-%a3
	rts
| ---------------------------------------------------------------- captions
| (hook at 13b2) d0.b = 1 normal, 2 double height; DE = screen offset; HL -> text, bit 7 ends it. HL is moved past it
CAPT:	movem.l %d0-%d2/%d5-%d7/%a0-%a4,-(%sp)
	and.w #255,%d0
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
	tst.b SKYF
	jbeq 2f
	| over the picture: stack this frame's captions in the sky, one row per original line
	lea CSTK,%a0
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
	moveq #50,%d4
	tst.b PSHOWN
	beq.s 6f
	moveq #62,%d4
6:	move.w %d4,(%a0)
	move.w %d4,%d1
	add.w #10,%d1
	cmp.w #1,%d0
	beq.s 7f
	addq.w #6,%d1
7:	move.w %d1,CNEXT
	cmp.w #15,CSTKN
	bcc.s 2f
	addq.w #1,CSTKN
	jbra 2f
5:	move.w (%a0),%d4
2:	move.w %d4,CLINE
.ifdef NAT
	move.w %d4,CLINE0
.endif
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
	| where to
.ifdef NAT
.ifndef NATS
	tst.b SKYF
	jbeq 77f
	move.w CLINE,%d4
	movem.l %d1-%d3/%d6,-(%sp)
	cmp.w CLINE0,%d4
	bne.s 70f
	move.w CCOL,%d0			| first row: remember the rectangle
	addq.w #8,%d0
	move.w %d0,%d1
	add.w %d6,%d1
	addq.w #1,%d1
	lsl.w #2,%d0
	lsl.w #2,%d1
	move.w %d4,%d2
	moveq #10,%d3
	cmp.w #1,CKIND
	beq.s 71f
	moveq #16,%d3
71:	jbsr NRPX
70:	lea NCM,%a1
	lea NCC,%a2
	moveq #19,%d0
72:	move.l #-1,(%a1)+
	clr.l (%a2)+
	dbra %d0,72b
	move.w CCOL,%d0
	lea NCM+8,%a1
	adda.w %d0,%a1
	lea NCC+8,%a2
	adda.w %d0,%a2
	lea CCUR+2,%a0
	lea CPREV+2,%a3
	lea CCLR+2,%a4
	move.w %d6,%d5
73:	move.b -1(%a3),%d0
	add.b %d0,%d0
	and.b #0xaa,%d0
	move.b (%a3)+,%d1
	lsr.b #1,%d1
	and.b #0x55,%d1
	or.b %d1,%d0
	or.b (%a0)+,%d0
	not.b %d0
	move.b %d0,(%a1)+
	move.b (%a4)+,(%a2)+
	dbra %d5,73b
	jbsr NCAPR
	movem.l (%sp)+,%d1-%d3/%d6
	jbra 8f
77:
.endif
.endif
	move.w CLINE,%d4
	cmp.w #200,%d4
	jbcc 8f
	cmp.w #SKL,%d4
	jbcc 7f
	move.w CCOL,%d0
	addq.w #8,%d0
	move.w %d0,%d1
	add.w %d6,%d1
	move.w %d0,%d2
	jbsr GMASK
	lea TSD,%a0
	move.w %d4,%d1
	lsl.w #2,%d1
	or.l %d0,(%a0,%d1.w)
	mulu #80,%d4
	lea TS,%a2
	adda.w %d4,%a2
	adda.w %d2,%a2
	jbra 1f
7:	sub.w #SKL-64,%d4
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
	tst.b SKYF
	sne %d7				| 0: black behind the text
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
	.include "hudtab.s"
