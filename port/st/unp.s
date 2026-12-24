| The start of the packed program: unpacks the real one to where it belongs, relocates it and runs it.
| Memory from the start of the program: the unpacked program, ROOM bytes, then this code (moved there), its work space and stack
	.text
S0:	movea.l 4(%sp),%a5		| basepage
	lea S0(%pc),%a0
	movea.l 8(%a5),%a4		| where the program goes
	move.l #ULEN+ROOM,%d0
	lea (%a4,%d0.l),%a3
	movea.l %a3,%a1
	move.w #(SE-S0)/2-1,%d0		| this code out of the way
1:	move.w (%a0)+,(%a1)+
	dbra %d0,1b
	jmp S1-S0(%a3)
S1:	move.l %a5,-(%sp)
	lea (SE-S0)(%a4),%a0		| the packed data to the end of its space, from the top down
	adda.l #ZLEN,%a0
	movea.l %a3,%a1
	move.l #ZLEN/4,%d0
1:	move.l -(%a0),-(%a1)
	subq.l #1,%d0
	bne.s 1b
	movea.l %a1,%a0
	movea.l %a4,%a1
	lea WORK-S0(%a3),%a5
	bsr INFLATE
	movea.l (%sp)+,%a5
	movea.l 8(%a5),%a2
	move.l %a2,%d1
	movea.l %a2,%a1
	adda.l #TLEN,%a1		| relocation table: a long, then distances
	movea.l %a2,%a3
	move.l (%a1)+,%d0
	beq.s 4f
	adda.l %d0,%a3
	bra.s 3f
2:	cmp.b #1,%d0
	bne.s 21f
	lea 254(%a3),%a3
	bra.s 31f
21:	adda.l %d0,%a3
3:	add.l %d1,(%a3)
31:	moveq #0,%d0
	move.b (%a1)+,%d0
	bne.s 2b
4:	lea 12(%a5),%a0			| the basepage as if TOS had loaded it
	move.l #TLEN,(%a0)+
	move.l %d1,%d0
	add.l #TLEN,%d0
	move.l %d0,(%a0)+
	clr.l (%a0)+
	move.l %d0,(%a0)+
	move.l #BLEN,(%a0)+
	jmp (%a2)
	.include "inflate.s"
	.balign 4
SE:
WORK = SE
