| Unpacks "deflate" data (as made by zlib, without header): a0 = packed (even), a1 = where to, a5 = work space (INFWS bytes).
| All registers are used. Packed data may lie at the end of the space it unpacks into.
| d6 = bits not used yet, the next one lowest; d7 = how many there are, less 16
INFLC = 0				| lengths of the codes of the block (320 bytes)
INFT1 = 320				| literals and lengths: 512 x (bits, symbol), count per length, symbols in order
INFT2 = INFT1+2048+32+640
INFWS = INFT2+2048+32+640
.macro BITS16				| at least 16 bits in d6; needs d0
	tst.w %d7
	bpl.s 100f
	moveq #0,%d0
	move.w (%a0)+,%d0
	ror.w #8,%d0
	add.w #16,%d7
	lsl.l %d7,%d0
	or.l %d0,%d6
100:
.endm
.macro GETN n				| n bits (up to 9) to d0
	BITS16
	moveq #(1<<\n)-1,%d0
	and.w %d6,%d0
	lsr.l #\n,%d6
	subq.w #\n,%d7
.endm
INFLATE:
	moveq #0,%d6
	moveq #-16,%d7
IBLOCK:	GETN 1
	move.w %d0,-(%sp)		| last block?
	GETN 2
	cmp.w #1,%d0
	beq IFIXED
	cmp.w #2,%d0
	bne IBAD			| blocks that are not packed: the packer never makes them
	| code lengths of this block
	BITS16
	moveq #31,%d3
	and.w %d6,%d3
	lsr.l #5,%d6
	subq.w #5,%d7
	add.w #257,%d3			| literals and lengths
	BITS16
	moveq #31,%d4
	and.w %d6,%d4
	lsr.l #5,%d6
	subq.w #5,%d7
	addq.w #1,%d4			| distances
	GETN 4
	addq.w #3,%d0
	move.w %d0,%d2
	lea INFLC(%a5),%a2
	moveq #18,%d1
1:	clr.b (%a2)+
	dbra %d1,1b
	lea ICLO(%pc),%a3
2:	GETN 3
	moveq #0,%d1
	move.b (%a3)+,%d1
	move.b %d0,INFLC(%a5,%d1.w)
	dbra %d2,2b
	movem.w %d3-%d4,-(%sp)
	lea INFLC(%a5),%a2
	moveq #19,%d0
	lea INFT1(%a5),%a3
	bsr IBUILD
	movem.w (%sp),%d3-%d4
	add.w %d4,%d3			| so many lengths to come
	lea INFLC(%a5),%a4
3:	lea INFT1(%a5),%a3
	bsr ISYM
	cmp.w #16,%d1
	bcc.s 4f
	move.b %d1,(%a4)+
	subq.w #1,%d3
	bne.s 3b
	bra.s 8f
4:	bne.s 5f
	move.b -1(%a4),%d2		| the last one again
	GETN 2
	addq.w #3,%d0
	bra.s 7f
5:	moveq #0,%d2
	cmp.w #17,%d1
	bne.s 6f
	GETN 3
	addq.w #3,%d0
	bra.s 7f
6:	GETN 7
	add.w #11,%d0
7:	sub.w %d0,%d3
	subq.w #1,%d0
71:	move.b %d2,(%a4)+
	dbra %d0,71b
	tst.w %d3
	bgt 3b
8:	movem.w (%sp),%d3-%d4
	move.w %d3,%d0
	lea INFLC(%a5),%a2
	lea INFT1(%a5),%a3
	bsr IBUILD
	movem.w (%sp)+,%d3-%d4
	move.w %d4,%d0
	lea INFLC(%a5),%a2
	adda.w %d3,%a2
	lea INFT2(%a5),%a3
	bsr IBUILD
	bra.s ICODES
IFIXED:	lea INFLC(%a5),%a2
	move.w #143,%d1
1:	move.b #8,(%a2)+
	dbra %d1,1b
	moveq #111,%d1
1:	move.b #9,(%a2)+
	dbra %d1,1b
	moveq #23,%d1
1:	move.b #7,(%a2)+
	dbra %d1,1b
	moveq #7,%d1
1:	move.b #8,(%a2)+
	dbra %d1,1b
	moveq #29,%d1
1:	move.b #5,(%a2)+
	dbra %d1,1b
	lea INFLC(%a5),%a2
	move.w #288,%d0
	lea INFT1(%a5),%a3
	bsr IBUILD
	lea INFLC+288(%a5),%a2
	moveq #30,%d0
	lea INFT2(%a5),%a3
	bsr IBUILD
ICODES:	lea INFT1(%a5),%a2
	lea ILEN(%pc),%a6
	move.w #511,%d5
	bra.s ILOOP
ILIT:	move.b %d2,(%a1)+
ILOOP:	BITS16
	move.w %d6,%d0
	and.w %d5,%d0
	add.w %d0,%d0
	add.w %d0,%d0
	movem.w (%a2,%d0.w),%d1-%d2	| (movem extends the sign: fine)
	lsr.l %d1,%d6
	sub.w %d1,%d7
	tst.w %d2
	bgt.s ILIT
	bne.s 1f
	tst.w %d1			| 0: either the literal 0 or a code of more than 9 bits
	bne.s ILIT
	movea.l %a2,%a3
	bsr ISLOW
	move.w %d1,%d2
	cmp.w #256,%d2
	bcs.s ILIT
	bra.s 2f
1:	and.w #0x1ff,%d2
2:	sub.w #257,%d2
	bcs.s IEND
	lsl.w #2,%d2			| a match: length
	move.w (%a6,%d2.w),%d3
	move.w 2(%a6,%d2.w),%d1
	beq.s 3f
	bsr.s IEXTRA
	add.w %d0,%d3
3:	lea INFT2(%a5),%a3
	bsr.s ISYM
	lsl.w #2,%d1
	lea IDST(%pc),%a4
	moveq #0,%d2
	move.w (%a4,%d1.w),%d2
	move.w 2(%a4,%d1.w),%d1
	beq.s 4f
	bsr.s IEXTRA
	add.l %d0,%d2
4:	movea.l %a1,%a4
	suba.l %d2,%a4
	subq.w #1,%d3
5:	move.b (%a4)+,(%a1)+
	dbra %d3,5b
	bra ILOOP
IEND:	tst.w (%sp)+
	beq IBLOCK
	rts
IBAD:	addq.l #2,%sp
	rts
| d1 more bits to d0.l
IEXTRA:	BITS16
	moveq #1,%d0
	lsl.w %d1,%d0
	subq.w #1,%d0
	and.w %d6,%d0
	lsr.l %d1,%d6
	sub.w %d1,%d7
	ext.l %d0
	rts
| next symbol to d1 by the tables at a3
ISYM:	BITS16
	move.w #511,%d0
	and.w %d6,%d0
	add.w %d0,%d0
	add.w %d0,%d0
	move.w (%a3,%d0.w),%d1
	beq.s ISLOW
	lsr.l %d1,%d6
	sub.w %d1,%d7
	move.w 2(%a3,%d0.w),%d1
	and.w #0x1ff,%d1
	rts
| the same bit by bit, for codes of more than 9 bits
ISLOW:	movem.l %d2-%d5/%a4,-(%sp)
	BITS16
	lea 2048+2(%a3),%a4		| how many codes of 1, 2, ... bits
	moveq #0,%d1			| code
	moveq #0,%d2			| first code of this length
	moveq #0,%d3			| its place in the list
1:	lsr.l #1,%d6
	bcc.s 2f
	addq.w #1,%d1
2:	subq.w #1,%d7
	move.w (%a4)+,%d4
	move.w %d1,%d5
	sub.w %d2,%d5
	cmp.w %d4,%d5
	blt.s 3f
	add.w %d4,%d3
	add.w %d4,%d2
	add.w %d2,%d2
	add.w %d1,%d1
	bra.s 1b
3:	add.w %d3,%d5
	add.w %d5,%d5
	add.w #2048+32,%d5
	move.w (%a3,%d5.w),%d1
	movem.l (%sp)+,%d2-%d5/%a4
	rts
| tables at a3 for d0 codes with their lengths at a2
IBUILD:	movem.l %d3-%d7/%a0-%a1/%a4/%a6,-(%sp)
	move.w %d0,%d5
	movea.l %a3,%a4
	move.w #511+8,%d1
1:	clr.l (%a4)+
	dbra %d1,1b
	lea 2048(%a3),%a4		| count them
	movea.l %a2,%a0
	move.w %d5,%d1
	subq.w #1,%d1
2:	moveq #0,%d0
	move.b (%a0)+,%d0
	add.w %d0,%d0
	addq.w #1,(%a4,%d0.w)
	dbra %d1,2b
	clr.w (%a4)
	lea -32(%sp),%sp		| where each length starts in the list
	clr.w 2(%sp)
	moveq #2,%d1
3:	move.w (%sp,%d1.w),%d0
	add.w (%a4,%d1.w),%d0
	addq.w #2,%d1
	move.w %d0,(%sp,%d1.w)
	cmp.w #30,%d1
	bne.s 3b
	lea 2048+32(%a3),%a6
	movea.l %a2,%a0
	moveq #0,%d1
4:	moveq #0,%d0
	move.b (%a0)+,%d0
	beq.s 5f
	add.w %d0,%d0
	move.w (%sp,%d0.w),%d2
	addq.w #1,(%sp,%d0.w)
	add.w %d2,%d2
	move.w %d1,(%a6,%d2.w)
5:	addq.w #1,%d1
	cmp.w %d5,%d1
	bne.s 4b
	lea 32(%sp),%sp
	| the quick table: every number of 9 bits that begins (from the right) with a code
	moveq #1,%d1			| bits
	moveq #0,%d2			| code
6:	move.w %d1,%d0
	add.w %d0,%d0
	move.w (%a4,%d0.w),%d3		| codes of this length
	beq.s 10f
	subq.w #1,%d3
7:	move.w %d2,%d4			| turned round
	moveq #0,%d5
	move.w %d1,%d0
	subq.w #1,%d0
8:	lsr.w #1,%d4
	addx.w %d5,%d5
	dbra %d0,8b
	move.w (%a6)+,%d6
	cmp.w #256,%d6
	bcs.s 81f
	or.w #0x8000,%d6
81:	lsl.w #2,%d5
	moveq #4,%d7
	lsl.w %d1,%d7
9:	move.w %d1,(%a3,%d5.w)
	move.w %d6,2(%a3,%d5.w)
	add.w %d7,%d5
	cmp.w #2048,%d5
	bcs.s 9b
	addq.w #1,%d2
	dbra %d3,7b
10:	add.w %d2,%d2
	addq.w #1,%d1
	cmp.w #10,%d1
	bne.s 6b
	movem.l (%sp)+,%d3-%d7/%a0-%a1/%a4/%a6
	rts
ILEN:	.dc.w 3,0,4,0,5,0,6,0,7,0,8,0,9,0,10,0,11,1,13,1,15,1,17,1,19,2,23,2,27,2,31,2
	.dc.w 35,3,43,3,51,3,59,3,67,4,83,4,99,4,115,4,131,5,163,5,195,5,227,5,258,0
IDST:	.dc.w 1,0,2,0,3,0,4,0,5,1,7,1,9,2,13,2,17,3,25,3,33,4,49,4,65,5,97,5,129,6,193,6
	.dc.w 257,7,385,7,513,8,769,8,1025,9,1537,9,2049,10,3073,10,4097,11,6145,11,8193,12,12289,12,16385,13,24577,13
ICLO:	.byte 16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15
	.balign 2
