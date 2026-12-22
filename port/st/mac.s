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
