| Speech samples in place of captions. They are only there if there was memory for them (SPLD not 0) and in English.
| The game starts a message with its address and an importance; a more important one cuts another off, as with captions.
| Numbers: place in SAY in mkpack.py
F009 = 1
F013 = 2
F014 = 3
F015 = 4
F017 = 5
F018 = 6
F019 = 7
F020 = 8
F021 = 9
F022 = 10
F023 = 11
F025 = 12
F027 = 13
F029 = 14
F030 = 15
F032 = 16
F038 = 17
F039 = 18
F040 = 19
F041 = 20
F042 = 21
F043 = 22
F044 = 23
F046 = 24
F048 = 25
V010 = 26
V011 = 27
V012 = 28
V019 = 29
| message in the game's memory, what to say for it
SAYTAB:	.dc.w 0x1af8,SYGO-SAYTAB	| setting off
	.dc.w 0x1ab0,SYTRB-SAYTAB	| turbo
	.dc.w 0x1a83,SYSLO-SAYTAB	| slow
	.dc.w 0x1a97,SYHIT-SAYTAB	| into another car
	.dc.w 0x1a57,SYRAM-SAYTAB	| into the one being chased
	.dc.w 0x1ac3,SYONE-SAYTAB	| one hit left
	.dc.w 0x1a14,SYLFT-SAYTAB	| helicopter: left
	.dc.w 0x1a24,SYRGT-SAYTAB	| right
	.dc.w 0x1af2,SYYES-SAYTAB	| the correct way
	.dc.w 0x1a4d,SYNO-SAYTAB	| the wrong one
	.dc.w 0x1a89,SYT15-SAYTAB	| 15 seconds
	.dc.w 0x1ac9,SYEND-SAYTAB	| game over
	.dc.w 0
| how many to choose from; for each up to three samples and 0 (a single choice may be longer)
SYGO:	.dc.w 3, F014,0,0,0, F015,0,0,0, F013,0,0,0
SYTRB:	.dc.w 3, F025,0,0,0, F021,0,0,0, F025,0,0,0
SYSLO:	.dc.w 1, F038,0,0,0
SYHIT:	.dc.w 3, F023,0,0,0, F030,0,0,0, F020,0,0,0
SYRAM:	.dc.w 6, F039,0,0,0, F040,0,0,0, F022,0,0,0, F039,0,0,0, F040,0,0,0, F029,0,0,0
SYONE:	.dc.w 1, F048,0,0,0
SYLFT:	.dc.w 1, V010,V019,V012,F009, 0
SYRGT:	.dc.w 1, V010,V011,V012,F009,0
SYYES:	.dc.w 1, F013,0,0,0
SYNO:	.dc.w 2, F017,F018,0,0, F017,F019,0,0
SYT15:	.dc.w 1, F046,F027,0,0
SYEND:	.dc.w 3, F044,0,0,0, F041,0,0,0, F042,0,0,0
SYSEE:	.dc.w F032,0
SYTUP:	.dc.w F043,0
| in use? (not equal: yes)
SPON:	tst.l SPLD
	beq.s 1f
	tst.b 0x1644-0x8000(%a5)
	seq SPTMP			| French: captions
	tst.b SPTMP
1:	rts
| message d3.w has been accepted
SPMSG:	clr.b SPMODE
	bsr SPON
	beq.s 9f
	movem.l %d0-%d1/%a0-%a1,-(%sp)
	lea SAYTAB(%pc),%a0
1:	move.w (%a0)+,%d0
	beq.s 8f
	move.w (%a0)+,%d1
	cmp.w %d0,%d3
	bne.s 1b
	lea SAYTAB(%pc),%a0
	adda.w %d1,%a0
	move.w SPRND,%d0		| own random numbers: the game's have to stay in step
	mulu #31421,%d0
	add.w #6927,%d0
	add.w VBLC,%d0
	move.w %d0,SPRND
	mulu (%a0)+,%d0
	swap %d0
	lsl.w #3,%d0
	adda.w %d0,%a0
	bsr.s SAYIT
8:	movem.l (%sp)+,%d0-%d1/%a0-%a1
9:	rts
SAYIT:	st SAYB
	st SPMODE
	move.l %a0,SAYN			| the VBL takes it from here
	rts
| each picture. Equal: the captions have nothing to do
SPTICK:	tst.b SPMODE
	beq.s 3f
	tst.b 0x17c1-0x8000(%a5)
	beq.s 1f			| the game has dropped it
	tst.b SAYB
	bne.s 2f
	clr.b 0x17c1-0x8000(%a5)	| said
1:	clr.b SPMODE
2:	cmp.w %d0,%d0
	rts
3:	move.w #0,%ccr
	rts
| announcements: these have their text as well
SPSEE:	bsr SPON
	beq.s 9f
	move.b #0x0b,0x17c2-0x8000(%a5)
	move.l %a0,-(%sp)
	lea SYSEE(%pc),%a0
	bra.s 1f
SPTUP:	cmp.b #4,8(%a6)			| (5 is for carrying on, 1 to 3 were for setting off)
	bne.s 9f
	bsr SPON
	beq.s 9f
	move.b #0x20,0x17c2-0x8000(%a5)
	move.l %a0,-(%sp)
	lea SYTUP(%pc),%a0
1:	bsr.s SAYIT
	move.b #1,0x17c1-0x8000(%a5)
	movea.l (%sp)+,%a0
9:	rts
