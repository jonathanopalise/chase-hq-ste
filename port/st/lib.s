| LDIR: a0 src, a1 dst, d4.w count (0=65536). preserves all but a0,a1,d4
LDIR:	movem.l %d0-%d1,-(%sp)
	move.w %d4,%d0
	subq.w #1,%d0
	move.l %a1,%d1
	sub.l %a0,%d1
	subq.l #1,%d1
	beq.s LDFILL
	cmp.w #24,%d0
	bcs.s 5f
	cmp.l #3,%d1		| dst-src-1 <3 unsigned -> replicate slowly
	bcs.s 5f
	btst #0,%d1		| odd diff-1 => same parity
	beq.s 5f
	move.w %a0,%d1
	btst #0,%d1
	beq.s 1f
	move.b (%a0)+,(%a1)+
	subq.w #1,%d0
1:	addq.w #1,%d0
	move.w %d0,%d4
	lsr.w #4,%d4
	bra.s 3f
2:	move.l (%a0)+,(%a1)+
	move.l (%a0)+,(%a1)+
	move.l (%a0)+,(%a1)+
	move.l (%a0)+,(%a1)+
3:	dbra %d4,2b
	and.w #15,%d0
	bra.s 6f
4:	move.b (%a0)+,(%a1)+
6:	dbra %d0,4b
	movem.l (%sp)+,%d0-%d1
	rts
5:	move.b (%a0)+,(%a1)+
	dbra %d0,5b
	movem.l (%sp)+,%d0-%d1
	rts
LDFILL:	move.b (%a0),%d1	| replicate one byte
	move.w %a1,%d4
	btst #0,%d4
	beq.s 1f
	move.b %d1,(%a1)+
	subq.w #1,%d0
	bcs.s 9f
1:	addq.w #1,%d0
	move.b %d1,-(%sp)
	move.w (%sp)+,%d4
	move.b %d1,%d4
	move.w %d4,%d1
	swap %d1
	move.w %d4,%d1
	move.w %d0,%d4
	lsr.w #4,%d4
	bra.s 3f
2:	move.l %d1,(%a1)+
	move.l %d1,(%a1)+
	move.l %d1,(%a1)+
	move.l %d1,(%a1)+
3:	dbra %d4,2b
	and.w #15,%d0
	bra.s 5f
4:	move.b %d1,(%a1)+
5:	dbra %d0,4b
9:	movem.l (%sp)+,%d0-%d1
	rts
LDDR:	movem.l %d0-%d1,-(%sp)
	move.w %d4,%d0
	subq.w #1,%d0
	addq.l #1,%a0
	addq.l #1,%a1
1:	move.b -(%a0),-(%a1)
	dbra %d0,1b
	movem.l (%sp)+,%d0-%d1
	rts
| ---------------------------------------------------------------- places of the lane markings (from 3ffb, but only for the lines that need them)
| 7a00.. and 7e00.. have the road's edges, a word a line from the bottom of the picture (fe) up to 30. The original works out the points
| at 1/4, 1/2 and 3/4 (7b, 7c, 7d) of all of them. They are only looked at where the road is narrower, changes its width or forks
| (bits 0 to 3 and 6 of the segment) and one line further, where the next segment begins. d4.b = -1: carry on entry
LANES:	movem.l %d0-%d7/%a0-%a4,-(%sp)
.ifdef POISON				| test: anything else that reads them should get into trouble
	lea 0x7b30-0x8000(%a5),%a0
	move.w #0xd0/2-1,%d0
1:	move.w #0x5555,(%a0)
	move.w #0x5555,0x100(%a0)
	move.w #0x5555,0x200(%a0)
	addq.l #2,%a0
	dbra %d0,1b
.endif
.ifdef NAT
.ifndef NATS
	st LAZY
	clr.b RLCV
.endif
.endif
	moveq #0,%d5
	move.b 0x1775-0x8000(%a5),%d5
	add.b #0x40,%d5
	lea 0x7700(%a5),%a3		| f700: kinds of segment
	move.w %d5,%d0			| segments -2 to 29: a bit for those that need them, the nearest one the lowest
	subq.b #2,%d0
	moveq #31,%d1
	moveq #0,%d3
	moveq #0,%d6
1:	move.b (%a3,%d0.w),%d2
	beq.s 2f
	and.b #0x4f,%d2
	beq.s 2f
	bset #0,%d3
	or.b %d2,%d6
2:	ror.l #1,%d3
	addq.b #1,%d0
	dbra %d1,1b
	tst.l %d3
	jbeq 4f				| (nearly always)
	move.w %d5,%d0			| a fork about to come into view: all lines. Its first pictures use what is left over up there
	add.b #22,%d0
	moveq #5,%d1
1:	move.b (%a3,%d0.w),%d2
	not.b %d2
	and.b #0xe1,%d2
	beq.w 5f
	addq.b #1,%d0
	dbra %d1,1b
	| the lines between the first and the last of them, in one piece. Where the width changes, up to two segments more
	| either way, and counted by height too: over a crest that is not the same
	and.b #0x0c,%d6
	beq.s 2f
	move.l %d3,%d5
	move.l %d3,%d0
	add.l %d0,%d0
	or.l %d0,%d5
	add.l %d0,%d0
	or.l %d0,%d5
	lsr.l #1,%d3
	or.l %d3,%d5
	lsr.l #1,%d3
	or.l %d5,%d3
2:	lsr.l #2,%d3			| from segment 0
	lea 0xe01(%a5),%a4		| 8e01: heights; 4b further on, lines of each
	moveq #0,%d5			| line, counted
	moveq #127,%d0			| first
	moveq #-1,%d1			| last
	moveq #20,%d7
1:	move.w %d5,%a0
	moveq #0,%d2
	move.b 0x4b(%a4),%d2
	add.w %d2,%d5			| next segment's first
	lsr.l #1,%d3
	bcc.s 3f
	cmp.w %a0,%d0
	ble.s 11f
	move.w %a0,%d0
11:	cmp.w %d5,%d1
	bge.s 12f
	move.w %d5,%d1
12:	tst.b %d6
	beq.s 3f
	moveq #0x60,%d2
	sub.b (%a4),%d2
	ext.w %d2
	bpl.s 13f
	moveq #0,%d2
13:	cmp.w %d2,%d0
	ble.s 14f
	move.w %d2,%d0
14:	cmp.w %d2,%d1
	bge.s 3f
	move.w %d2,%d1
3:	addq.l #1,%a4
	dbra %d7,1b
	addq.w #1,%d1			| (the line before the topmost makes the carry for it)
	moveq #0,%d3
	cmp.w #(0x100-0x30)/2-1,%d1
	blt.s 2f
	moveq #(0x100-0x30)/2-1,%d1
	move.b %d4,%d3
2:	move.w %d1,%d2
	add.w %d2,%d2
	lea 0x7afe-0x8000(%a5),%a0
	suba.w %d2,%a0
	sub.w %d0,%d1
	bmi.s 4f
	bsr.s LROWS
4:	movem.l (%sp)+,%d0-%d7/%a0-%a4
	rts
5:	move.b %d4,%d3
	moveq #(0x100-0x30)/2-1,%d1
	lea 0x7a30-0x8000(%a5),%a0
	bsr.s LROWS
	bra.s 4b
| d1+1 lines from a0 (in 7a00..) down the picture; d3.b = -1: carry. d0-d3,a0,a1 used
LROWS:	lea 0x300(%a0),%a1
	add.b %d3,%d3			| -> X
1:	move.w 0x400(%a0),%d3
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
	rts
