| Tunes on channels A and B of the sound chip; the engine keeps C. Data: music.s, made by mkmus.py.
| The VBL plays them. While the game has the chip silent (MUSPAU: pause, arrest, end of the game) they wait; then they go on, or
| the next stage starts its own.
.ifndef NOMUS
	.include "music.s"
.endif
| a stage begins ("setting off", 035f): its tune from the start
MUSST:
.if NMUS1
	clr.b MUSON			| (the VBL may come in between)
	move.l #MUS1,MUSP
	bra.s MUSGO
.else
	bra.s MUSOFF
.endif
| the car being chased is in sight (3c5c): the pursuit's
MUSPU:
.if NMUS2
	clr.b MUSON			| (the VBL may come in between)
	move.l #MUS2,MUSP
.else
	bra.s MUSOFF
.endif
MUSGO:	clr.w MUSF
	st MUSON
	rts
| both have stopped (10f8)
MUSOFF:	clr.b MUSON
	rts
| each VBL: a0 = sound chip. -> MUSMX = mixer bits of A and B, MUSNP = noise pitch, MUSCH set if these may have changed. d0, d1, a1
MUSVBL:	tst.b MUSON
	jbeq 8f
	tst.b MUSPAU
	jbne 8f
	move.l %a2,-(%sp)
	movea.l MUSP,%a2		| frames, first one when it repeats, tables: A, pitch of B, noise; the frames
	move.w MUSF,%d0
	move.w %d0,%d1
	addq.w #1,%d1
	cmp.w (%a2),%d1
	bcs.s 1f
	move.w 2(%a2),%d1
1:	move.w %d1,MUSF
	move.l %a3,-(%sp)
	movea.l 16(%a2),%a1
	move.w %d0,%d1
	add.w %d0,%d0
	add.w %d1,%d0
	adda.w %d0,%a1
	moveq #0,%d0
	move.b (%a1)+,%d0
	lsl.w #2,%d0
	movea.l 4(%a2),%a3
	adda.w %d0,%a3
	move.b #1,(%a0)
	move.b (%a3)+,2(%a0)
	move.b #0,(%a0)
	move.b (%a3)+,2(%a0)
	move.b #8,(%a0)
	move.b (%a3)+,2(%a0)
	move.b (%a3),%d1
	moveq #0,%d0
	move.b (%a1)+,%d0
	lsl.w #2,%d0
	movea.l 8(%a2),%a3
	adda.w %d0,%a3
	move.b #3,(%a0)
	move.b (%a3)+,2(%a0)
	move.b #2,(%a0)
	move.b (%a3)+,2(%a0)
	or.b (%a3),%d1
	move.b %d1,MUSMX
	moveq #0,%d0
	move.b (%a1),%d0
	move.b %d0,%d1
	lsr.b #4,%d1
	move.b #9,(%a0)
	move.b %d1,2(%a0)
	and.w #15,%d0
	movea.l 12(%a2),%a3
	move.b (%a3,%d0.w),MUSNP
	movea.l (%sp)+,%a3
	movea.l (%sp)+,%a2
	st MUSCH
	rts
8:	cmp.b #0x1b,MUSMX		| not playing: A and B off, once
	beq.s 9f
	move.b #0x1b,MUSMX
	move.b #8,(%a0)
	clr.b 2(%a0)
	move.b #9,(%a0)
	clr.b 2(%a0)
	st MUSCH
9:	rts
