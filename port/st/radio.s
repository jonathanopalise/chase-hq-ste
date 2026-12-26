| The radio at the start of a stage: 320 x 240 with the top and the bottom border open, from the disk (RADIO.DAT, mkradio.py).
| The game's own briefing goes on underneath with its pace and its end; only its pictures are not shown. No memory of its own: it borrows
| the block from NBG to RLB (backdrop, converted sprites' list, ready-made road lines), which RADEND has made again.
| Without the file, or if it cannot be read, the CPC's briefing is shown as before.
RADL = 276				| lines on display with both borders open
RADY = 9				| the picture starts there: its middle is that of a normal screen
RADSZ = RLEND-NBG
| RADST: 0 off, 1 dark, 2 picture ready, 3 on display, 4 to be switched off
	.ifndef RT1
RT1 = 24				| top: from the start of line 33 to 60 Hz
	.endif
	.ifndef RT2
RT2 = 3					| and back to 50 Hz
	.endif
	.ifndef RTN
RTN = 33				| HBLs from the VBL to line 33
	.endif
.ifndef NORAD
| ---- before the briefing (04f3), user mode
RADGO:	movem.l %d0-%d7/%a0-%a6,-(%sp)
1:	tst.l PEND			| the last picture's turn first
	bne.s 1b
	move.b #1,RADST
	bsr RADW2
	move.l #RADLD,NVEC
	trap #3
	tst.w RADOK
	beq.s 8f
	| ---- unpack: a0 = packed (behind the 48 bytes of the head), a1 = picture, a2 = its end
	move.l #RADB+255,%d0		| its screen: from a multiple of 256 on
	clr.b %d0
	movea.l %d0,%a1
	move.w #RADL*160/4-1,%d0
	movea.l %a1,%a0
2:	clr.l (%a0)+
	dbra %d0,2b
	movea.l RADP,%a0
	move.w 8(%a0),%d0		| lines
	mulu #160,%d0
	lea RADY*160(%a1),%a1
	lea (%a1,%d0.l),%a2
	lea 12(%a0),%a0
	lea RADPL,%a3
	moveq #7,%d0
3:	move.l (%a0)+,(%a3)+
	dbra %d0,3b
	bsr UNLZ4
	move.b #2,RADST
	bra.s 9f
8:	bsr.s RADEND			| no picture: everything back as it was, interrupts too
9:	movem.l (%sp)+,%d0-%d7/%a0-%a6
	rts
| ---- after it (033c)
RADEND:	tst.b RADST
	beq.s 9f
	move.b #4,RADST
1:	tst.b RADST
	bne.s 1b
	bsr RADFIX
9:	rts
RADW2:	move.w VBLC,%d0
	addq.w #2,%d0
1:	cmp.w VBLC,%d0
	bne.s 1b
	rts
| what was in the borrowed memory
RADFIX:	clr.b NBGOK			| backdrop: made when it is next drawn
	jbsr NFLUSH			| no converted sprites
	jbra NMKRL			| road lines
| ---- instead of a picture of the briefing: the original's pace
RADPR:	move.l %d0,-(%sp)
1:	move.w VBLC,%d0
	sub.w RADLV,%d0
	cmp.w #5,%d0
	bcs.s 1b
	move.w VBLC,RADLV
	addq.l #1,FLIPS
	move.l (%sp)+,%d0
	rts
| ---- LZ4 block a0 -> a1 until a2
UNLZ4:	moveq #0,%d0
	move.b (%a0)+,%d0
	move.w %d0,%d2
	lsr.w #4,%d0
	beq.s 3f
	cmp.w #15,%d0
	bne.s 2f
	bsr.s 7f
2:	move.b (%a0)+,(%a1)+
	subq.w #1,%d0
	bne.s 2b
3:	cmpa.l %a2,%a1
	bcc.s 9f
	moveq #0,%d1
	move.b 1(%a0),%d1
	lsl.w #8,%d1
	move.b (%a0),%d1
	addq.l #2,%a0
	movea.l %a1,%a3
	suba.l %d1,%a3
	moveq #15,%d0
	and.w %d2,%d0
	cmp.w #15,%d0
	bne.s 4f
	bsr.s 7f
4:	addq.w #3,%d0
5:	move.b (%a3)+,(%a1)+
	dbra %d0,5b
	bra.s UNLZ4
7:	moveq #0,%d1
	move.b (%a0)+,%d1
	add.w %d1,%d0
	cmp.b #255,%d1
	beq.s 7b
9:	rts
| ---- in the VBL while RADST <> 0; d0-d2, a0, a1. In state 3 it takes until line 34
RADVB:	move.b RADST,%d0
	subq.b #3,%d0
	beq.s RADV3
	lea 0xffff8240.w,%a0		| dark
	moveq #7,%d1
1:	clr.l (%a0)+
	dbra %d1,1b
	clr.b 0xfffffa1b.w
	move.l #RADTB,0x120.w
	addq.b #1,%d0
	beq.s 2f
	bmi.s 9f
	move.l #TIMB,0x120.w		| end
	move.l #HBLR,0x68.w
	bset #6,0xfffffa15.w
	clr.b RADST
9:	rts
2:	move.l #RADB+255,%d0		| its address is used from the next frame on
	clr.b %d0
	bsr SETSCR
	move.b #3,RADST
	rts
RADV3:	move.w #0x2100,%sr		| the pulse of line 0 may be waiting or not: let it pass. HBLR sets the mask to 3 again, so that it
	nop				| can only be one, however late this is
	nop
	move.w #0x2700,%sr
	move.l #RADHB,0x68.w
	clr.b 0xfffffa1b.w
	bset #6,0xfffffa15.w		| (keyboard and joystick: off since the last lines of the frame)
	move.w #RTN,%d2
1:	stop #0x2100			| lines go by; others may interrupt
	move.w #0x2700,%sr
	cmp.w #2,%d2
	bne.s 2f
	bclr #6,0xfffffa15.w		| but not now
2:	tst.w %d2
	bne.s 1b
	moveq #RT1,%d0			| top border: 60 Hz while the chip compares its line with the first one at 60 Hz, 34
3:	dbra %d0,3b
	clr.b 0xffff820a.w
	moveq #RT2,%d0
4:	dbra %d0,4b
	move.b #2,0xffff820a.w
	move.b #RADN1,0xfffffa21.w	| lines on display until line 260
	move.b #8,0xfffffa1b.w
	bset #6,0xfffffa15.w
	move.l #RADTB,0x120.w
	move.l #HBLR,0x68.w
	move.w #0x2400,%sr
	lea RADPL,%a0
	lea 0xffff8240.w,%a1
	moveq #7,%d0
5:	move.l (%a0)+,(%a1)+
	dbra %d0,5b
	rts
RADHB:	subq.w #1,%d2
	rte
RADN1 = 260-34+1
| bottom border: two lines early, so that whatever delays this does not matter. Then as above when the chip compares with 50 Hz's
| last line, at the end of 262
RADTB:	move.w #0x2700,%sr
	move.w %d0,-(%sp)
	move.w #200,%d0
1:	cmp.b #RADN1-2,0xfffffa21.w
	dbeq %d0,1b
	nop				| (from the end of line 262's pixels: about cycle 456)
	clr.b 0xffff820a.w
	moveq #RT2,%d0
3:	dbra %d0,3b
	move.b #2,0xffff820a.w
	clr.b 0xfffffa1b.w
	move.b #307-263+1,0xfffffa21.w
	move.b #8,0xfffffa1b.w
	move.l #RADT2,0x120.w
	move.w (%sp)+,%d0
	rte
| line 307: no keyboard or joystick interrupts until the VBL, it has to be on time
RADT2:	bclr #6,0xfffffa15.w
	clr.b 0xfffffa1b.w
	rte
| ---- the disk drive's motor is still on after a file: when it stops, the drive's light goes out (TOS would do it). VBL; d0, a0
RADMO:	subq.b #1,FLOPM			| (without a disk it never says so: 5 seconds at most)
	beq.s 1f
	move.w #0x80,0xffff8606.w
	move.w 0xffff8604.w,%d0
	tst.b %d0
	bmi.s 9f
1:	lea 0xffff8800.w,%a0
	move.b #14,(%a0)
	move.b (%a0),%d0
	or.b #7,%d0
	move.b %d0,2(%a0)
	clr.b FLOPM
9:	rts
| ---- the file into the end of the borrowed memory (supervisor, trap #3) -> RADOK, RADP
RADLD:	clr.w RADOK
.ifdef BARE
.ifdef RADT
	lea RADTF,%a0
	move.l #RADTE-RADTF,%d0
	lea RADX,%a1
	suba.l %d0,%a1
	move.l %a1,RADP
	lsr.l #1,%d0
1:	move.w (%a0)+,(%a1)+
	subq.l #1,%d0
	bne.s 1b
	st RADOK
.endif
	rts
.else
	movem.l %d0-%d7/%a0-%a6,-(%sp)
	move.l %usp,%a0
	move.l %a0,-(%sp)
	move.l %sp,RADSP
	lea RLEND,%sp			| more room for TOS than on the game's own stack
	move.w #0x2700,%sr
	bsr TOSON
	move.w #0x2300,%sr
	move.w #34,-(%sp)		| Kbdvbase: the joystick's state must not get lost meanwhile
	trap #14
	addq.l #2,%sp
	movea.l %d0,%a5
	move.l 24(%a5),-(%sp)
	move.l #RADJ,24(%a5)
	move.l 0x404.w,-(%sp)		| no questions about the disk
	move.l #RADCE,0x404.w
	moveq #0,%d7
	lea RADF(%pc),%a3
	bsr SAYOP
	bpl.s 1f
	lea RADF2(%pc),%a3
	bsr SAYOP
	bmi.s 8f
1:	move.w %d0,%d7
	lea RADHD,%a4			| head
	moveq #8,%d3
	bsr SAYRD
	bne.s 7f
	cmp.l #0x52414431,(%a4)
	bne.s 7f
	move.l 4(%a4),%d3
	add.l #36,%d3
	cmp.l #RADX-RADB-1024,%d3
	bcc.s 7f
	lea RADX,%a4
	suba.l %d3,%a4
	subq.l #8,%a4
	move.l %a4,RADP
	addq.l #8,%a4
	bsr SAYRD
	bne.s 7f
	st RADOK
7:	bsr SAYCL
8:	move.l (%sp)+,0x404.w
	move.l (%sp)+,24(%a5)
	move.w #0x2700,%sr
	bsr HWON
	move.b #250,FLOPM
	movea.l RADSP,%sp
	move.l (%sp)+,%a0
	move.l %a0,%usp
	clr.b JOYN
	clr.l KMAT
	clr.l KMAT+4
	clr.l KMAT+8
	move.w #0x2300,%sr
	movem.l (%sp)+,%d0-%d7/%a0-%a6
	rts
RADJ:	cmp.b #0xff,(%a0)		| a joystick packet, as TOS hands it on
	bne.s 1f
	move.b 2(%a0),JOY
1:	rts
RADCE:	move.w 4(%sp),%d0
	ext.l %d0
	rts
RADF:	.asciz "RADIO.DAT"
RADF2:	.asciz "\\RADIO.DAT"
	.balign 2
.endif
.ifdef RADT
	.balign 2
RADTF:	.incbin "../dist/RADIO.DAT"
	.balign 2
RADTE:
.endif
.else
RADGO:	rts
RADEND:	rts
.endif
