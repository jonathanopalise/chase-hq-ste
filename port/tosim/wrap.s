| minimal TOS stand-in: loads a PRG like GEMDOS Pexec, provides trap #1 and a cookie jar
.ifndef MFREE
MFREE = 0x1e0000
.endif
	.text
start:	move.w #0x2700,%sr
	move.b #0x0a,0xffff8001.w
	lea 0x1000.w,%sp
	lea 0x8.w,%a0
	moveq #61,%d0
1:	move.l #BADEX,(%a0)+
	dbra %d0,1b
	move.l #TRAP1,0x84.w
	move.l #NOVBL,0x70.w
	move.l #NOVBL,0x68.w
	move.l #NOVBL,0x118.w
	move.l #JAR,0x5a0.w
	move.b #3,0xfffffc00.w
	move.b #0x96,0xfffffc00.w
	move.b #3,0xfffffc04.w
	move.b #0x95,0xfffffc04.w
	move.b #0x48,0xfffffa17.w
	| basepage right after us
	lea PEND0+255,%a0
	move.l %a0,%d0
	clr.b %d0
	movea.l %d0,%a0
	movea.l %a0,%a5
	lea PRG,%a1
	move.l 2(%a1),%d2		| text
	move.l 6(%a1),%d3
	move.l 10(%a1),%d4
	move.l %a0,(%a0)
	move.l #0x1f0000,4(%a0)
	lea 0x100(%a0),%a2
	move.l %a2,8(%a0)
	move.l %d2,12(%a0)
	lea (%a2,%d2.l),%a3
	move.l %a3,16(%a0)
	move.l %d3,20(%a0)
	adda.l %d3,%a3
	move.l %a3,24(%a0)
	move.l %d4,28(%a0)
	lea 28(%a1),%a4
	move.l %d2,%d0
	movea.l %a2,%a3
1:	move.w (%a4)+,(%a3)+
	subq.l #2,%d0
	bne.s 1b
	move.l %d4,%d0			| fill bss with junk to prove the program clears what it needs
1:	move.w #0x5a5a,(%a3)+
	subq.l #2,%d0
	bne.s 1b
	move.l %a2,%d1
	move.l (%a4)+,%d0
	beq.s 9f
	movea.l %a2,%a3
	adda.l %d0,%a3
2:	add.l %d1,(%a3)
3:	moveq #0,%d0
	move.b (%a4)+,%d0
	beq.s 9f
	cmp.b #1,%d0
	bne.s 4f
	lea 254(%a3),%a3
	bra.s 3b
4:	adda.l %d0,%a3
	bra.s 2b
9:	lea 0x1f0000,%a1
	move.l %a0,-(%a1)
	clr.l -(%a1)
	move.l %a1,%usp
	move.l 8(%a0),TXT
	move.w #0x0300,%sr
	movea.l TXT,%a0
	jmp (%a0)
TXT:	.long 0
TRAP1:	move.w (%sp),%d0
	btst #13,%d0
	bne.s 1f
	move.l %usp,%a0
	bra.s 2f
1:	lea 6(%sp),%a0
2:	move.w (%a0)+,%d0
	addq.w #1,CALLS
	cmp.w #0x20,%d0
	beq SUP
	cmp.w #0x4a,%d0
	beq OKK
	tst.w %d0
	beq FIN
	cmp.w #0x48,%d0			| Malloc: one block of MFREE bytes
	bne.s 1f
	move.l (%a0),%d1
	move.l MLEFT,%d0		| Malloc(-1): how much is free
	cmp.l #-1,%d1
	beq JNK
	moveq #0,%d0
	cmp.l MLEFT,%d1
	bhi JNK
	sub.l %d1,MLEFT
	move.l MNEXT,%d0
	add.l %d1,MNEXT
	bra JNK
1:	cmp.w #0x3d,%d0			| Fopen: any name (counted)
	bne.s 1f
	addq.w #1,OPENS
	moveq #-33,%d0
	lea SPF,%a1
	cmpa.l #SPFE,%a1
	beq JNK
	clr.l SPOS
	moveq #6,%d0
	bra JNK
1:	cmp.w #0x3f,%d0			| Fread
	bne OKK
	addq.l #2,%a0
	move.l (%a0)+,%d1
	movea.l (%a0),%a1
	lea SPF,%a0
	adda.l SPOS,%a0
	move.l #SPFE,%d0
	sub.l %a0,%d0
	cmp.l %d0,%d1
	bls.s 2f
	move.l %d0,%d1
2:	add.l %d1,SPOS
	move.l %d1,%d0
	beq JNK
3:	move.b (%a0)+,(%a1)+
	subq.l #1,%d1
	bne.s 3b
	bra JNK
OKK:	moveq #0,%d0
	bra JNK
SUP:	btst #5,(%sp)
	bne.s 3f
	move.l %sp,%d0			| user -> super: old ssp returned, continue on user stack in super mode
	addq.l #6,%d0
	move.w (%sp),%d1
	move.l 2(%sp),%a1
	move.l %usp,%a0
	movea.l %a0,%sp
	or.w #0x2000,%d1
	move.l %a1,-(%sp)
	move.w %d1,-(%sp)
	bra.s JNK
3:	move.l (%a0),%a1		| back to user mode with given ssp
	move.w (%sp),%d1
	move.l 2(%sp),%a2
	lea 6(%sp),%a0
	move.l %a0,%usp
	movea.l %a1,%sp
	and.w #0xdfff,%d1
	move.l %a2,-(%sp)
	move.w %d1,-(%sp)
	moveq #0,%d0
JNK:	move.l #0xdeadbee1,%d1
	move.l %d1,%d2
	move.l %d1,%a0
	move.l %d1,%a1
	move.l %d1,%a2
	rte
FIN:	move.w #0xF1F1,CALLS
FIN2:	bra.s FIN2
BADEX:	bra.s BADEX
NOVBL:	rte
CALLS:	.word 0
OPENS:	.word 0
SPOS:	.long 0
MLEFT:	.long MFREE
MNEXT:	.long 0x200002
JAR:	.long 0x5f435055,0,0x5f4d4348,0x00010000,0,16
	.balign 4
	.org 0x17000			| Hatari writes 8 bytes at $17ff8 before we start
PRG:	.incbin "CHASEHQ.PRG"
	.balign 4
SPF:	.incbin "SPEECH.DAT"
SPFE:
	.balign 4
	.balign 4
PEND0:	.long 0
