NSEG:	move.b 8(%a6),%d0		| the two usual patterns only
	cmp.b #0x55,%d0
	beq.s 1f
	cmp.b #0xaa,%d0
	jbne 99f
1:	move.w RLNEXT,%d4		| goes on where the last one ended?
	cmp.w %d2,%d4
	beq.s 2f
	move.w %d2,%d0			| no: line and screen address from the CPC's
	jbsr WSTEP
	jbsr WSOF
	move.l %a4,%d0
	sub.l #WS,%d0
	asr.w #4,%d0
	move.w %d0,NY
	jbsr NLADR
	move.l %a4,NLAD
2:	move.w %d2,RLD2
	moveq #0,%d4
	move.b %d1,%d4
	jbeq 99f
	move.w NY,%d0
	cmp.w #128,%d0
	jbcc 99f			| below the screen
	sub.w %d4,%d0
	addq.w #1,%d0			| topmost line
	jbmi 99f
	cmp.w NCLRY,%d0
	jblt 99f			| above the last hill's top: lines to be cleared first
	cmp.w NYMIN,%d0
	bge.s 3f
	move.w %d0,NYMIN
3:	st WDRAW
movem.w %d1/%d3,-(%sp)
	subq.w #1,%d4
	move.w %d4,%d1			| counter
	| what NEND makes the colours from: ground, road, kerb, 0 for the lines in turn
	moveq #0,%d6
	moveq #0,%d5
	lea 0xd702-0x8000(%a5),%a0
	move.b 0x4af8-0x8000(%a5),%d5
	move.b (%a0,%d5.w),%d4		| kerb
	tst.b 0x4a51-0x8000(%a5)
	bne.s 4f
	move.b 0x4a5b-0x8000(%a5),%d6
	move.b %d6,%d7
	lsl.w #8,%d6
	lsl.w #8,%d7
	move.b 0x4a62-0x8000(%a5),%d6
	move.b 0x4a5d-0x8000(%a5),%d7
	moveq #0,%d2			| no lane markings
	bra.s 5f
4:	move.b 0x4a6e-0x8000(%a5),%d6
	move.b 0x4a69-0x8000(%a5),%d7
	lsl.w #8,%d6
	lsl.w #8,%d7
	move.b 0x4a67-0x8000(%a5),%d6
	move.b %d6,%d7
	moveq #0,%d2
	move.b 0x49ff+1-0x8000(%a5),%d2
	not.b %d2
5:	move.w %d2,24(%a6)
	add.w %d2,%d2
	tst.b 0x4a73-0x8000(%a5)
	beq.s 6f
	and.w #0xff,%d6
	or.w #0xc000,%d6
	and.w #0xff,%d7
	or.w #0xc000,%d7
6:	swap %d6
	swap %d7
	move.b %d4,(%a6)
	clr.b 1(%a6)
	move.w (%a6),%d6
	move.w %d6,%d7
	tst.b 8(%a6)
	bpl.s 7f
	exg %d6,%d7
7:	| edges
	move.b 0x4a07-0x8000(%a5),%d4
	move.b %d4,(%a6)
	move.b %d3,1(%a6)
	move.w (%a6),%d0
	lea -0x8000+1(%a5),%a2		| (one entry further: they are read backwards)
	adda.w %d0,%a2
	move.b 0x4a26-0x8000(%a5),%d5
	move.b %d5,(%a6)
	move.w (%a6),%d0
	lea -0x8000+1(%a5),%a3
	adda.w %d0,%a3
	sf RLSTD			| as in hot.py
	tst.b LAZY
	beq.s 8f
	cmp.b #0x7a,%d4
	bne.s 8f
	cmp.b #0x7e,%d5
	bne.s 8f
	st RLSTD
8:	movea.l NLAD,%a4
	move.w NY,%d0
	addq.w #1,%d0
	lsl.w #2,%d0
	lea NKEY,%a1
	adda.w %d0,%a1
	tst.w %d2
	beq.s 10f
	cmp.w #3*2,%d2
	bhi 30f
	tst.b RLSTD
	beq 20f
	| ---- lines without markings, or with all of them where they belong
10:	move.l %d6,-(%a1)
	exg %d6,%d7
	move.w -(%a2),%d0
	rol.w #8,%d0
	move.w -(%a3),%d5
	rol.w #8,%d5
	sub.w %d0,%d5
	sub.w #RLMIN,%d5
	cmp.w #RLMAX-RLMIN+1,%d5
	bcc.s 12f
	lsl.w #5,%d5
	lea RLT,%a0
	adda.w %d5,%a0
	add.w #32,%d0
	move.w %d2,%d5
	trap #4
	lea -160(%a4),%a4
	dbra %d1,10b
	jbra 40f
12:	bsr 35f
	dbra %d1,10b
	jbra 40f
	| ---- with markings that have to be looked at
20:	move.l %d6,-(%a1)
	exg %d6,%d7
	move.w -(%a2),%d0
	rol.w #8,%d0
	move.w -(%a3),%d5
	rol.w #8,%d5
	sub.w %d0,%d5
	sub.w #RLMIN,%d5
	cmp.w #RLMAX-RLMIN+1,%d5
	bcc.s 22f
	lsl.w #5,%d5
	lea RLT,%a0
	adda.w %d5,%a0
	move.w %d2,%d5
	move.w 256(%a2),%d4
	rol.w #8,%d4
	sub.w %d0,%d4
	sub.w 10(%a0,%d5.w),%d4
	addq.w #2,%d4
	cmp.w #4,%d4
	bhi.s 22f
	cmp.w #2*2,%d5
	bne.s 21f
	move.w 512(%a2),%d4
	rol.w #8,%d4
	sub.w %d0,%d4
	sub.w 14(%a0),%d4
	sub.w 14(%a0),%d4
	addq.w #2,%d4
	cmp.w #5,%d4
	bhi.s 22f
21:	add.w #32,%d0
	trap #4
	lea -160(%a4),%a4
	dbra %d1,20b
	bra.s 40f
22:	bsr.s 35f
	dbra %d1,20b
	bra.s 40f
	| ---- more markings than there are lines for
30:	move.l %d6,-(%a1)
	exg %d6,%d7
	subq.l #2,%a2
	subq.l #2,%a3
	bsr.s 35f
	dbra %d1,30b
	bra.s 40f
35:	move.l %a1,%d0			| one line by the CPU
	sub.l #NKEY,%d0
	lsr.w #2,%d0
	move.w %d0,NY
	jbra NLCPU
40:	| ---- what the original leaves behind
	move.l %a4,NLAD
	move.l %a1,%d0
	sub.l #NKEY,%d0
	lsr.w #2,%d0			| last line
	move.w %d0,%d4
	subq.w #1,%d4
	move.w %d4,NY
	movem.w (%sp)+,%d1/%d3
	and.w #255,%d1
	btst #0,%d1
	beq.s 41f
	move.b 8(%a6),%d4
	rol.b #1,%d4
	move.b %d4,8(%a6)
41:	and.w #0xfffe,6(%a6)
	moveq #1,%d4
	and.b 8(%a6),%d4
	or.w %d4,6(%a6)
	add.w %d1,%d1
	sub.b %d1,%d3
	move.b 0x4b35-0x8000(%a5),(%a6)
	move.b %d3,1(%a6)
	add.w #64,%d0			| its CPC address
	move.w %d0,%d4
	and.w #7,%d4
	lsl.w #8,%d4
	lsl.w #3,%d4
	lsr.w #3,%d0
	lsl.w #6,%d0
	or.w %d4,%d0
	move.w RLD2,%d4
	and.w #0x3f,%d4
	or.w %d4,%d0
	move.b 0x49f6-0x8000(%a5),(%a6)	| in the 16K from the screen's first page on
	move.w (%a6),%d4
	clr.b %d4
	sub.w %d4,%d0
	and.w #0x3fff,%d0
	add.w %d4,%d0
	move.b 0x4b35-0x8000(%a5),(%a6)
	move.l %a5,%d1
	move.l %d1,%d2
	move.l %d1,%d3
	move.w %d0,%d2
	move.w %d0,RLNEXT
	move.w (%a6),%d3
	clr.w %d1
	move.l %a5,%d5
	move.l %a5,%d6
	move.l %a5,%d7
	movem.l 28(%a6),%a2-%a3
	moveq #1,%d0
	rts
99:	clr.w RLNEXT
	moveq #0,%d0
	rts
