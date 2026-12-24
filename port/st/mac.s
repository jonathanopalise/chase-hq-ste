.ifdef NAT
.ifdef NATS
	.macro NCALL r
	.endm
.else
	.macro NCALL r
	move.l #\r,NVEC
	trap #3
	.endm
.endif
.endif
| next screen to draw on (0, 1, 2). d0 used
	.macro NXCUR
	move.w CUR,%d0
	addq.w #1,%d0
	cmp.w NSCN,%d0
	bcs.s 86f
	moveq #0,%d0
86:	move.w %d0,CUR
	.endm
