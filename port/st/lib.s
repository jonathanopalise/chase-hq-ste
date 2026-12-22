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
