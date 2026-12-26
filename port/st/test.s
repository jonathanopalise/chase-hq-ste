| bare self-checking harness. Entered in supervisor (debugger sets SR)
MMUCFG = 0x0a
	.include "mac.s"
	.text
start:	move.w #0x2700,%sr
	move.b #MMUCFG,0xffff8001.w
	lea SSTK,%sp
	lea 8.w,%a0
	moveq #45,%d0
7:	move.l #EXCH,(%a0)+
	dbra %d0,7b
	| RAM base: 64K aligned at 0x90000
	lea 0x90000,%a0
	move.l %a0,%d0
	lea ST(%pc),%a6
	move.l %d0,-4(%a6)
	lea (%a0),%a1
	adda.l #0x8000,%a1
	movea.l %a1,%a5
	lea SNAP,%a1
	move.w #16383,%d1
1:	move.l (%a1)+,(%a0)+
	dbra %d1,1b
	move.l #KEYS,KEYP
	move.l #HASH,HASHP
	move.l #LEVELS,LEVPTR
	move.l -4(%a6),%d0
	move.l %d0,%d1
	move.l %d0,%d2
	move.l %d0,%d3
	move.l %d0,%d5
	move.l %d0,%d6
	move.l %d0,%d7
	movea.l %d0,%a0
	lea 0x300(%a0),%a0
	move.l %a0,%usp
	movea.l %d0,%a2
	movea.l %d0,%a3
	move.w #0x0700,%sr
	jmp L0300
TRAP:	bra.s TRAP
TRAPINF: .long 0
	.long 0,0,0,0,0,0
EXCH:	move.l (%sp),TRAPINF+4
	move.l 4(%sp),TRAPINF+8
	move.l 8(%sp),TRAPINF+12
	move.l 12(%sp),TRAPINF+16
	jmp TRAP
TRAPJ = JTRAP
DONE:	bra.s DONE
MISM:	bra.s MISM
LEVPTR:	.long 0
KEYP:	.long 0
HASHP:	.long 0
FLIPS:	.long 0
POLLS:	.long 0
CYC:	.long 0
LEVCPY:	move.w #8191,%d0
1:	move.b (%a0)+,(%a1)+
	dbra %d0,1b
	rts
SPEECH:	rts
SFX:	rts
AYDUMP:	rts
KEYSCAN: movea.l KEYP,%a0
	cmpa.l #KEYEND,%a0
	jbeq DONE
	lea 0x0f4b-0x8000(%a5),%a1
	moveq #9,%d4
1:	move.b (%a0)+,%d0
	not.b %d0
	move.b %d0,(%a1)+
	dbra %d4,1b
	move.l %a0,KEYP
	addq.l #1,POLLS
	rts
PRESENT:
PRES1:	addq.l #1,FLIPS
.ifdef CHECK
	movem.l %d1-%d3/%a1,-(%sp)
	lea -0x8000(%a5),%a0
	lea 0x300(%a0),%a0
	move.w #(0x10000-0x300)/16-1,%d2
	moveq #0,%d1
	clr.b 0x0f11-0x300(%a0)
	jbsr SKIPSV
1:
.ifdef NAT
	move.w %a0,%d3			| the CPC's screen is not compared
	bpl.s 3f
	and.w #0x7ff,%d3
	cmp.w #0x600,%d3
	bcc.s 3f
	lea 16(%a0),%a0
	bra.s 4f
3:
.endif
.ifdef POISON				| (lane tables: not kept up)
	move.w %a0,%d3
	sub.w #0x7b30,%d3
	cmp.w #0x7cb0-0x7b30,%d3
	bcs.s 31f
	sub.w #0x7d00-0x7b30,%d3
	cmp.w #0x100,%d3
	bcc.s 32f
31:	lea 16(%a0),%a0
	jbra 4f
32:
.endif
	add.l (%a0)+,%d1
	rol.l #1,%d1
	add.l (%a0)+,%d1
	rol.l #1,%d1
	add.l (%a0)+,%d1
	rol.l #1,%d1
	add.l (%a0)+,%d1
	rol.l #1,%d1
4:	dbra %d2,1b
	jbsr SKIPRS
	movea.l HASHP,%a0
	cmpa.l #HASHE,%a0
	jbcc DONE
	cmp.l (%a0)+,%d1
	jbne MISM
	move.l %a0,HASHP
	movem.l (%sp)+,%d1-%d3/%a1
.endif
PRES2:	rts
SKIPL:	.dc.w 0x1696,0x1697,0x1698,0x1699,0x169a,0x169b,0x169c,0x169d,0x169e,0x169f,0x16a0,0x16a1,0x16a2,0x16a3,0x16a4,0x16a5,0x16a6,0x16a9,0x16aa,0x16ab,0x16ac,0x16ad,0x16ae,0x16af,0x16b0,0x16b1,0x16b2,0x16b3,0x16b4,0x1789,0x178a,0x4a45,0x4a46,0x4a7b,0x4a9d,0x4abf,0x4004,0x4011,0x401b,0x4020,0x5213,0x5222,0x4d21,0x4d22,0x2636,0x2637,0x26ac,0x26ad,0x2644,0x2623,0x2624,0x276d,0x282d,0x283b,0x283c,0x283e,0x27f5,0x2838,0x2839,0x2846,0x2847,0x28b2,0x28b3,0x295e,0x295f,0x2a0f,0x2a10,0x2aed,0x2aee,0x250c,0x253c,0x31ea,0x31fa,0x3764,0x3789,0x378f,0x3792,0x4ed2,0x4ef4,0x4f16,0x4f38,0x4f5a,0
SKIPB:	.space 160
SKIPSV:	movem.l %d0/%a0-%a3,-(%sp)
	lea SKIPL,%a1
	lea SKIPB,%a2
1:	move.w (%a1)+,%d0
	beq.s 2f
	lea -0x8000(%a5),%a3
	adda.w %d0,%a3
	move.b (%a3),(%a2)+
	clr.b (%a3)
	bra.s 1b
2:	movem.l (%sp)+,%d0/%a0-%a3
	rts
SKIPRS:	movem.l %d0/%a0-%a3,-(%sp)
	lea SKIPL,%a1
	lea SKIPB,%a2
1:	move.w (%a1)+,%d0
	beq.s 2f
	lea -0x8000(%a5),%a3
	adda.w %d0,%a3
	move.b (%a2)+,(%a3)
	bra.s 1b
2:	movem.l (%sp)+,%d0/%a0-%a3
	rts
	.include "lib.s"
	.include "say.s"
NOMUS = 1				| (no room for it here)
NMUS1 = 0
NMUS2 = 0
	.include "mus.s"
NORAD = 1
	.include "radio.s"
	.balign 2
	.include "z80.s"
	.balign 2
.ifdef HUD
	.include "hud.s"
.endif
.ifdef NAT
.ifndef NATS
	.include "nat.s"
.endif
.endif
JTRAP:	jmp TRAP
	.balign 2
	.org 0x1d000
	.include "widebss.s"
SPLD:	.long 0
SAYN:	.long 0
SAYB:	.word 0
SPMODE:	.word 0
MUSP:	.long 0
MUSF:	.word 0
MUSON:	.word 0
MUSPAU:	.word 0
MUSMX:	.word 0
MUSNP:	.word 0
MUSCH:	.word 0
SPRND:	.word 0
VBLC:	.word 0
CUR:	.word 0
NSCN:	.word 2
SNAP:	.incbin "../snap.bin"
KEYS:	.incbin "keys.bin"
KEYEND:	.balign 4
HASH:	.incbin "hash.bin"
HASHE:
	.balign 2
	.byte 0
LEVELS:	.incbin "../levels.bin"
	.balign 4
	.space 1024
SSTK:	.long 0
