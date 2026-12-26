| ---------------------------------------------------------------------------
| Chase H.Q. (Amstrad CPC version) - native Atari STE port layer
| ---------------------------------------------------------------------------
WIDE = 1
HUD = 1
NAT = 1
	.include "mac.s"
	.text
start:
.ifndef BARE
	movea.l 4(%sp),%a5		| basepage
	lea USTK,%sp
	move.l 12(%a5),%d0		| text
	add.l 20(%a5),%d0
	add.l 28(%a5),%d0
	add.l #0x100,%d0
	move.l %d0,-(%sp)
	move.l %a5,-(%sp)
	clr.w -(%sp)
	move.w #0x4a,-(%sp)		| Mshrink
	trap #1
	lea 12(%sp),%sp
	clr.l -(%sp)
	move.w #0x20,-(%sp)		| Super
	trap #1
	addq.l #6,%sp
	move.l %d0,OLDSSP
	| need an STE: cookie _MCH = 1.x
	move.l 0x5a0.w,%d0
	beq.w NOTSTE
	movea.l %d0,%a0
1:	move.l (%a0)+,%d0
	beq.w NOTSTE
	move.l (%a0)+,%d1
	cmp.l #0x5f4d4348,%d0
	bne.s 1b
	swap %d1
	cmp.w #1,%d1
	bne.w NOTSTE
	bra.s ISSTE
NOTSTE:	pea MSGSTE(%pc)
	move.w #9,-(%sp)
	trap #1
	addq.l #6,%sp
	move.w #7,-(%sp)
	trap #1
	addq.l #2,%sp
	move.l OLDSSP,-(%sp)
	move.w #0x20,-(%sp)
	trap #1
	addq.l #6,%sp
	clr.w -(%sp)
	trap #1
MSGSTE:	.ascii "\033EThis program needs an Atari STE.\r\n\r\nPress a key.\r\n\0"
	.balign 2
ISSTE:
	bsr SAYLD
	move.l #32000+256,-(%sp)
	move.w #0x48,-(%sp)		| Malloc
	trap #1
	addq.l #6,%sp
	tst.l %d0
	bgt.s 1f
	move.l #-255,%d0
1:	add.l #255,%d0
	clr.b %d0
	move.l %d0,SCR2A
	| what is still free is for ready-made code to draw sprites with (cspr.s)
	clr.l CSTAB
	clr.l SCR0A
	move.l #-1,-(%sp)
	move.w #0x48,-(%sp)		| Malloc: how much is there?
	trap #1
	addq.l #6,%sp
	sub.l #CSKEEP,%d0
	cmp.l #CSMIN,%d0
	blt.s 1f
	move.l %d0,%d7
	pea CSMSG(%pc)
	move.w #9,-(%sp)
	trap #1
	addq.l #6,%sp
	move.l %d7,-(%sp)
	move.w #0x48,-(%sp)
	trap #1
	addq.l #6,%sp
	tst.l %d0
	ble.s 1f
	movea.l %d0,%a0
	move.l %d7,%d0
	jbsr CSPR
1:	bra.s 2f
CSKEEP = 16384				| left for the system
CSMIN = 100000				| not worth it with less
CSMSG:	.asciz "\r\nPreparing sprites...\r\n"
	.balign 2
2:
.endif
.ifdef BARE
.ifndef TRIPA				| test: place of the third screen
TRIPA = 0xf0000
.endif
	clr.l SPLD
	clr.l SCR2A
	clr.l CSTAB
	clr.l SCR0A
.ifdef TRIP
	move.l #TRIPA,SCR2A
.endif
.ifdef CSPRT				| test: size of the memory from 2 MB on
	lea SSTK,%sp
	lea 0x200000,%a0
	move.l #CSPRT,%d0
	jbsr CSPR
.endif
.ifdef SAYTEST				| (the debugger puts the unpacked samples there, with the table in front)
	move.l #0x200000,SPLD
	lea 0x200000-320,%a0
	lea SPTAB,%a1
	moveq #79,%d0
1:	move.l (%a0)+,(%a1)+
	dbra %d0,1b
.endif
.endif
	move.w #0x2700,%sr
.ifdef BARE
.ifdef SAYTEST
	move.b #0x0a,0xffff8001.w
.else
	move.b #0x05,0xffff8001.w
.endif
.endif
	lea SSTK,%sp
	| ---- save machine state
	lea SAVE,%a0
	move.l 0x70.w,(%a0)+
	move.l 0x118.w,(%a0)+
	move.l 0x68.w,(%a0)+
	move.l 0x120.w,(%a0)+
	move.l 0x8c.w,(%a0)+
	move.l 0x90.w,(%a0)+
	move.b 0xfffffa07.w,(%a0)+
	move.b 0xfffffa09.w,(%a0)+
	move.b 0xfffffa13.w,(%a0)+
	move.b 0xfffffa15.w,(%a0)+
	move.b 0xffff8201.w,(%a0)+
	move.b 0xffff8203.w,(%a0)+
	move.b 0xffff820d.w,(%a0)+
	move.b 0xffff820a.w,(%a0)+
	move.b 0xffff8260.w,(%a0)+
	move.b 0xffff820f.w,(%a0)+
	lea 0xffff8240.w,%a1
	moveq #7,%d0
1:	move.l (%a1)+,(%a0)+
	dbra %d0,1b
	| black screen while setting up
	lea 0xffff8240.w,%a1
	moveq #7,%d0
1:	clr.l (%a1)+
	dbra %d0,1b
	| ---- clear bss
	lea BSS0,%a0
	move.l #(BSS1-BSS0)/4-1,%d0
1:	clr.l (%a0)+
	subq.l #1,%d0
	bpl.s 1b
	| ---- memory layout. The CPC's memory has to start at a multiple of 64K. Its starting contents (SNAP) come last in
	| the program with 64K of empty space (POOL2) right behind, so it is moved up from there to the next such address, over
	| itself. What is left in front and behind adds up to 64K: the second screen goes into the larger part, and the
	| rest is used for converted sprites
	move.l #SNAP+0xffff,%d0
	clr.w %d0
	move.l %d0,RAMB
	lea SNAP+65536,%a1
	movea.l %d0,%a0
	adda.l #65536,%a0
	move.w #16383,%d1
1:	move.l -(%a1),-(%a0)		| from the top down: the two overlap
	dbra %d1,1b
	move.l %d0,%d1			| d0..d1 = the part in front
	move.l #SNAP,%d0
	move.l RAMB,%d2			| d2..d3 = the part behind
	add.l #65536,%d2
	move.l #SNAP+131072,%d3
	move.l %d3,%d4
	sub.l %d2,%d4
	add.l %d0,%d4
	cmp.l %d1,%d4
	bcc.s 1f
	exg %d0,%d2			| make the larger one d2..d3
	exg %d1,%d3
1:	lea NARN,%a0			| places for converted sprites: start, end
	move.l #NHEAP,(%a0)+
	move.l #NHEND,(%a0)+
	move.l %d0,(%a0)+		| the smaller part
	move.l %d1,(%a0)+
	add.l #0xff,%d2
	clr.b %d2
	move.l %d2,SCR1			| (in one piece of 64K: both parts end or start at a border)
	add.l #32000,%d2
	move.l %d2,(%a0)+		| what the screen leaves of the larger part
	move.l %d3,(%a0)+
	clr.l (%a0)
	move.l SCR0A,%d0		| (somewhere else if this one crosses a 64K border: CSPR)
	bne.s 1f
	move.l #SCRBUF+0xff,%d0
	clr.b %d0
1:	move.l %d0,SCR0
	move.l %d0,SHOWN
	move.w #2,NSCN
	move.l SCR2A,%d1		| a third screen, if there was memory for it: no waiting for a free one
	beq.s 1f
	move.l %d1,SCR2
	addq.w #1,NSCN
	movea.l %d1,%a0
	move.w #7999,%d1
2:	clr.l (%a0)+
	dbra %d1,2b
1:
	movea.l %d0,%a0
	movea.l SCR1,%a1
	move.w #7999,%d0
1:	clr.l (%a0)+
	clr.l (%a1)+
	dbra %d0,1b
	move.l #LEVELS,LEVPTR
.ifdef DEMO
	move.l #KEYS,KEYP
.endif
	lea ST,%a6
	lea WSP,%a0
	move.l #(NHEAP-WSP)/4-1,%d0
1:	clr.l (%a0)+
	subq.l #1,%d0
	bpl.s 1b
	jbsr OTAB
	jbsr HINIT
	jbsr NINIT
.ifdef BARE
	lea 8.w,%a0
	moveq #9,%d0
1:	move.l #CRASH,(%a0)+
	dbra %d0,1b
.endif
	| ---- hardware
	move.l SCR0,%d0
	bsr SETSCR
	bsr HWON
	bsr YMINIT
	lea LMC(%pc),%a0		| STE volume / tone / mixer chip
1:	move.w (%a0)+,%d0
	beq.s 3f
	move.w #0x7ff,0xffff8924.w
	move.w %d0,0xffff8922.w
	move.w #400,%d1
2:	cmp.w #0x7ff,0xffff8924.w
	dbne %d1,2b
	move.w #400,%d1
2:	cmp.w #0x7ff,0xffff8924.w
	dbeq %d1,2b
	bra.s 1b
3:	lea IKINIT(%pc),%a0
	bsr IKSEND
1:	move.b 0xfffffc02.w,%d0		| drain stale bytes, or no further interrupts would arrive
	move.b 0xfffffc06.w,%d0
	btst #0,0xfffffc00.w
	bne.s 1b
	btst #0,0xfffffc04.w
	bne.s 1b
	lea 0xffff8240.w,%a0
	lea PALET(%pc),%a1
	moveq #7,%d0
1:	move.l (%a1)+,(%a0)+
	dbra %d0,1b
	| ---- enter the game in user mode; its Z80 stack is the user stack
	lea ST,%a6
	move.l RAMB,%d0
	move.l %d0,-4(%a6)
	movea.l %d0,%a5
	adda.l #0x8000,%a5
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
	move.b #250,FLOPM			| (the drive may still be running)
	move.w #0x0300,%sr
	jmp L0300
LMC:	.dc.w 0x4e8,0x554,0x514,0x446,0x486,0x401,0
IKINIT:	.byte 2, 0x12,0x14			| mouse off, joystick event reporting
	.balign 2
| palette: CPC inks as STE colours
PALET:	.dc.w PAL0,PAL1,PAL2,PAL3,PAL4,PAL5,PAL6,PAL7,PAL8,PAL9,PAL10,PAL11,PAL12,PAL13,PAL14,PAL15

| ---------------------------------------------------------------- interrupts
HBLR:	move.w #0x2300,(%sp)
	rte
HOLD = 15				| 0.3 s
VBL:	movem.l %d0-%d2/%a0-%a1,-(%sp)
.ifndef NORAD
	tst.b RADST
	beq.s 1f
	jbsr RADVB
1:	tst.b FLOPM
	beq.s 1f
	jbsr RADMO
1:
.endif
	tst.b JOY
	bpl.s 1f
	addq.w #1,FIRET
	cmp.w #HOLD,FIRET
	bne.s 1f
	st TURBL			| held long enough: turbo, once per press
1:
	addq.w #1,VBLC
	| The video chip fetches the screen address a few lines BEFORE this interrupt, so an address written here is only
	| used from the next frame. The new colours, and the go-ahead to reuse the old screen, wait until it is really on.
	move.l PEND,%d0
	beq.s 1f
	bsr VIDCNT
	sub.l %d0,%d1
	bcs.s 2f
	cmp.l #32000,%d1
	bcs.s 3f
2:	bsr SETSCR			| still showing the old one
	addq.b #1,PTRY
	cmp.b #3,PTRY			| never wait for ever
	bcs.s 1f
3:	clr.b PTRY
	move.l %d0,SHOWN
	clr.l PEND
	jbsr NVBL
1:
.ifndef NORAD
	tst.b RADST
	bne.s 1f
.endif
	jbsr NVBT
1:	bsr SOUND
	| sample player
	tst.w SPKT
	beq.s 3f
	subq.w #1,SPKT
3:	move.l SAYN,%d0			| something new to say?
	beq.s 31f
	clr.l SAYN
	move.l %d0,SAYP
	clr.w SPKT
31:	move.l SAYP,%d0
	beq.s 34f
	clr.w SMPQ			| (no effects meanwhile)
	tst.w SPKT
	bne 4f
	movea.l %d0,%a1
SAYNX:	move.w (%a1)+,%d0
	bne.s 32f
	clr.l SAYP			| all said
	clr.b SAYB
	bra 4f
32:	move.l %a1,SAYP
	lea SPTAB-8,%a1
	lsl.w #3,%d0
	adda.w %d0,%a1
	move.l (%a1)+,%d1
	add.l SPLD,%d1			| start
	move.l (%a1),%d2
	move.l %d2,%d0
	divu #250,%d0			| time for it, and a little pause
	addq.w #3,%d0
	move.w %d0,SPKT
	add.l %d1,%d2
	clr.b 0xffff8901.w
	bra.s 33f
34:	move.w SMPQ,%d0
	beq 4f
	clr.w SMPQ
	lea SMPTAB-6,%a1
	mulu #6,%d0
	adda.w %d0,%a1
	clr.b 0xffff8901.w
	move.l (%a1)+,%d1		| start
	moveq #0,%d2
	move.w (%a1),%d2
	add.l %d1,%d2			| end
33:	move.b %d1,0xffff8907.w
	lsr.l #8,%d1
	move.b %d1,0xffff8905.w
	lsr.l #8,%d1
	move.b %d1,0xffff8903.w
	move.b %d2,0xffff8913.w
	lsr.l #8,%d2
	move.b %d2,0xffff8911.w
	lsr.l #8,%d2
	move.b %d2,0xffff890f.w
	move.b #0x81,0xffff8921.w	| mono 12517 Hz
	move.b #1,0xffff8901.w
4:	tst.b QUIT
	bne.s 5f
	movem.l (%sp)+,%d0-%d2/%a0-%a1
	rte
5:	jmp EXIT
| the sound chip, 50 times a second: channel C and the noise pitch as the game wants them (AYDUMP), A and B a tune (music.s)
| d0, d1, a0, a1
SOUND:	lea 0xffff8800.w,%a0
	tst.b YMD
	beq.s 1f
	clr.b YMD
	lea YMS,%a1
	move.b #4,(%a0)
	move.b (%a1)+,2(%a0)
	move.b #5,(%a0)
	move.b (%a1)+,2(%a0)
	move.b #10,(%a0)
	move.b YMS+4,2(%a0)
	st MUSCH
1:	jbsr MUSVBL			| -> MUSMX, MUSNP; sets MUSCH
	tst.b MUSCH
	beq.s 9f
	clr.b MUSCH
	move.b YMS+3,%d1		| mixer: C from the game, A and B from the tune (or off)
	move.b YMS+2,%d0		| one noise pitch for all: the game's, if it uses noise
	btst #5,%d1
	beq.s 2f
	move.b MUSNP,%d0
2:	move.b #6,(%a0)
	move.b %d0,2(%a0)
	and.b #0x24,%d1
	or.b MUSMX,%d1
	move.b #7,(%a0)
	move.b (%a0),%d0		| (keep the port directions)
	and.b #0xc0,%d0
	or.b %d1,%d0
	move.b %d0,2(%a0)
9:	rts
| where the picture is being read from -> d1
VIDCNT:	moveq #0,%d1
	move.b 0xffff8205.w,%d1
	swap %d1
	move.b 0xffff8207.w,%d1
	lsl.w #8,%d1
	move.b 0xffff8209.w,%d1
	rts
| supervisor mode, d0 = finished screen (PEND set already): have it fetched for the very next frame if there is time.
| Only between the VBL and the end of the picture: outside it the fetch might come between the two bytes, showing garbage for
| a frame, so there it is left to the VBL. d1,d2 used
FLIPNOW: bsr VIDCNT
	move.l SHOWN,%d2
sub.l %d2,%d1			| how far into the screen on display
	bcs.s 9f
	bne.s 2f
	move.l NBCUR,%d2		| at its start: fine from the VBL to the first Timer B
	beq.s 2f
	lea 28.w,%a0
	adda.l %d2,%a0
	cmpa.l TIMB+4,%a0
	bne.s 9f
2:	cmp.l #32000,%d1
	bcc.s 9f
	bsr SETSCR
9:	rts
SETSCR:	move.l %d0,%d1
	lsr.l #8,%d1
	move.l %a0,-(%sp)
	lea 0xffff8201.w,%a0
	movep.w %d1,0(%a0)
	movea.l (%sp)+,%a0
	clr.b 0xffff820d.w
	rts
| keyboard / joystick
KBD:	movem.l %d0-%d2/%a0,-(%sp)
1:	btst #0,0xfffffc00.w
	beq.w 8f
	moveq #0,%d0
	move.b 0xfffffc02.w,%d0
	tst.b JOYN
	beq.s 2f
	| second byte of a joystick packet
	btst #0,JOYN			| $ff = port 1, $fe = port 0 (mouse port, ignored)
	beq.s 12f
	move.b JOY,%d1
	move.b %d0,JOY
	eor.b %d0,%d1
	bpl.s 12f			| fire unchanged
	tst.b %d0
	bpl.s 11f
	clr.w FIRET			| pressed: start timing
	bra.s 12f
11:	cmp.w #HOLD,FIRET		| released: a short press is a gear change
	bcc.s 12f
	st GEARL
12:	clr.b JOYN
	bra.w 1b
2:	cmp.b #0xfe,%d0
	bcs.s 3f
	move.b %d0,JOYN
	bra.w 1b
3:	cmp.b #0xf6,%d0
	bcc.w 1b
	move.w %d0,%d1
	and.w #0x7f,%d1
	cmp.b #0x44,%d0			| F10 = quit
	bne.s 4f
	st QUIT
4:	lea KEYMAP,%a0
	moveq #0,%d2
	move.b (%a0,%d1.w),%d2
	bmi.w 1b
	move.w %d2,%d1
	lsr.w #3,%d1
	lea KMAT,%a0
	adda.w %d1,%a0
	tst.b %d0
	bmi.s 7f
	bset %d2,(%a0)
	bra.w 1b
7:	bclr %d2,(%a0)
	bra.w 1b
8:	btst #0,0xfffffc04.w		| drain midi
	beq.s 9f
	move.b 0xfffffc06.w,%d0
9:	movem.l (%sp)+,%d0-%d2/%a0
	rte
IKSEND:	moveq #0,%d0
	move.b (%a0)+,%d0
	subq.w #1,%d0
1:	btst #1,0xfffffc00.w
	beq.s 1b
	move.b (%a0)+,%d1
	and.b #0x7f,%d1
	move.b %d1,0xfffffc02.w
	dbra %d0,1b
	rts
.ifndef BARE
| ---------------------------------------------------------------- speech samples, if there is room (2 MB and up)
| The file (see mkpack.py): 'SAY1', samples, bytes unpacked, bytes packed, space needed, a table, the packed data
SAYLD:	clr.l SPLD
	lea SAYF(%pc),%a3
	bsr SAYOP
	bpl.s 1f
	lea SAYF2(%pc),%a3
	bsr SAYOP
	bmi 9f
1:	move.w %d0,%d7			| file
	lea SCRBUF,%a4
	moveq #20,%d3
	bsr SAYRD
	bne 8f
	cmp.l #0x53415931,(%a4)
	bne 8f
	move.l 4(%a4),%d3
	cmp.l #40,%d3
	bhi 8f
	movem.l 8(%a4),%d4-%d6		| unpacked, packed, space
	move.l %d6,-(%sp)
	move.w #0x48,-(%sp)		| Malloc
	trap #1
	addq.l #6,%sp
	tst.l %d0
	ble 8f				| not enough memory: captions
	movea.l %d0,%a6
	pea SAYT(%pc)
	move.w #9,-(%sp)
	trap #1
	addq.l #6,%sp
	lea SPTAB,%a4
	lsl.l #3,%d3
	bsr SAYRD
	bne.s 8f
	lea (%a6,%d6.l),%a4
	suba.l %d5,%a4			| packed data to the end of the space
	move.l %d5,%d3
	bsr SAYRD
	bne.s 8f
	bsr.s SAYCL
	movem.l %d4/%a6,-(%sp)
	movea.l %a4,%a0
	movea.l %a6,%a1
	lea SCRBUF,%a5
	bsr INFLATE
	movem.l (%sp)+,%d4/%a6
	movea.l %a6,%a0			| what is stored is the step from each value to the next
	moveq #0,%d0
	lsr.l #2,%d4
2:	.rept 4
	add.b (%a0),%d0
	move.b %d0,(%a0)+
	.endr
	subq.l #1,%d4
	bne.s 2b
	move.l %a6,SPLD
9:	rts
8:	bsr.s SAYCL
	rts
SAYCL:	move.w %d7,-(%sp)
	move.w #0x3e,-(%sp)		| Fclose
	trap #1
	addq.l #4,%sp
	rts
SAYOP:	clr.w -(%sp)
	move.l %a3,-(%sp)
	move.w #0x3d,-(%sp)		| Fopen
	trap #1
	addq.l #8,%sp
	tst.l %d0
	rts
SAYRD:	move.l %a4,-(%sp)		| d3 bytes to a4; equal: all came
	move.l %d3,-(%sp)
	move.w %d7,-(%sp)
	move.w #0x3f,-(%sp)		| Fread
	trap #1
	lea 12(%sp),%sp
	cmp.l %d3,%d0
	rts
SAYF:	.asciz "SPEECH.DAT"
SAYF2:	.asciz "\\SPEECH.DAT"
SAYT:	.asciz "\r\nLoading speech...\r\n"
	.balign 2
	.include "inflate.s"
.endif
| ---- the machine for the game (interrupts off)
HWON:	move.b #0,0xffff8260.w		| low res
	move.b #2,0xffff820a.w		| 50 Hz
	clr.b 0xffff820f.w
	clr.b 0xffff8265.w
	clr.b 0xfffffa1b.w
	move.b #1,0xfffffa07.w		| timer B
	move.b #1,0xfffffa13.w
	move.b #0x40,0xfffffa09.w	| keyboard only
	move.b #0x40,0xfffffa15.w
.ifdef BARE
	move.b #0x40,0xfffffa17.w
.endif
	bclr #3,0xfffffa17.w		| automatic end of interrupt
	move.l #VBL,0x70.w
	move.l #KBD,0x118.w
	move.l #HBLR,0x68.w
	move.l #TIMB,0x120.w
	move.l #TRAP3,0x8c.w
	move.l #RLBL1,0x90.w
	clr.b 0xffff8901.w
	rts
| ---- interrupts as TOS had them (interrupts off) -> a0 behind them in SAVE
TOSON:	lea SAVE,%a0
	move.l (%a0)+,0x70.w
	move.l (%a0)+,0x118.w
	move.l (%a0)+,0x68.w
	clr.b 0xfffffa1b.w
	move.l (%a0)+,0x120.w
	move.l (%a0)+,0x8c.w
	move.l (%a0)+,0x90.w
	move.b (%a0)+,0xfffffa07.w
	move.b (%a0)+,0xfffffa09.w
	move.b (%a0)+,0xfffffa13.w
	move.b (%a0)+,0xfffffa15.w
	bset #3,0xfffffa17.w
	rts
| ---------------------------------------------------------------- quit
EXIT:	move.w #0x2700,%sr
	lea SSTK,%sp
	clr.b 0xffff8901.w
	bsr YMINIT
	bsr TOSON
	move.b (%a0)+,0xffff8201.w
	move.b (%a0)+,0xffff8203.w
	move.b (%a0)+,0xffff820d.w
	move.b (%a0)+,0xffff820a.w
	move.b (%a0)+,0xffff8260.w
	move.b (%a0)+,0xffff820f.w
	lea 0xffff8240.w,%a1
	moveq #7,%d0
1:	move.l (%a0)+,(%a1)+
	dbra %d0,1b
	lea IKEXIT(%pc),%a0
	bsr IKSEND
.ifndef BARE
	lea USTK,%sp
	move.l %sp,%usp
	move.w #0x2300,%sr
	move.l OLDSSP,-(%sp)
	move.w #0x20,-(%sp)
	trap #1
	addq.l #6,%sp
	clr.w -(%sp)
	trap #1
.endif
1:	bra.s 1b
IKEXIT:	.byte 2,0x08,0x14		| relative mouse again
	.balign 2
YMINIT:	lea 0xffff8800.w,%a0
	move.b #8,(%a0)
	clr.b 2(%a0)
	move.b #9,(%a0)
	clr.b 2(%a0)
	move.b #10,(%a0)
	clr.b 2(%a0)
	move.b #7,(%a0)
	move.b (%a0),%d0
	or.b #0x3f,%d0
	move.b %d0,2(%a0)
	move.b #0x3f,YMS+3
	move.b #0x1b,MUSMX
	rts
| ---------------------------------------------------------------- services called by the translated code (user mode)
TRAP:
.ifdef BARE
	bra.s TRAP
.endif
RESTART: lea -0x8000(%a5),%a0		| should never happen: go back to the title screen
	move.l %a0,%d0
	move.l %d0,%d1
	move.l %d0,%d2
	move.l %d0,%d3
	move.l %d0,%d5
	move.l %d0,%d6
	move.l %d0,%d7
	movea.l %d0,%a2
	movea.l %d0,%a3
	lea ST,%a6
	lea 0x300(%a0),%sp
	jmp L0300
TRAPINF: .long 0
.ifdef BARE
CRASH:	bra.s CRASH
.endif
LEVCPY:	move.w #511,%d0			| both pointers odd -> make even
	move.b (%a0)+,(%a1)+
1:	move.l (%a0)+,(%a1)+
	move.l (%a0)+,(%a1)+
	move.l (%a0)+,(%a1)+
	move.l (%a0)+,(%a1)+
	dbra %d0,1b
	rts
SFX:	tst.w SPKT
	bne.s 9f
	movem.l %d0-%d1/%a0,-(%sp)
	lea SFXTAB(%pc),%a0
	move.w (%a6),%d1
1:	tst.w (%a0)
	beq.s 3f
	cmp.w (%a0),%d0
	bne.s 2f
	cmp.w 2(%a0),%d1
	beq.s 4f
	tst.w 2(%a0)
	beq.s 4f
2:	addq.l #6,%a0
	bra.s 1b
4:	move.w 4(%a0),SMPQ
3:	movem.l (%sp)+,%d0-%d1/%a0
9:	rts
SFXTAB:	.dc.w 1,0x0a00,2, 1,0,1, 2,0x0200,3, 2,0x0600,4, 2,0,4
	.dc.w 4,0x5001,5, 4,0x1a02,6, 4,0x0264,7, 4,0,5
	.dc.w 3,0x7878,8, 3,0xa0f0,9, 3,0xc8c8,10, 3,0x0101,11, 3,0,9
	.dc.w 0
| AY registers live at 1743-174e: only channel C carries the engine note
AYDUMP:	move.l %d0,-(%sp)
	moveq #0,%d0
	move.b 0x1748-0x8000(%a5),%d0
	lsl.w #8,%d0
	move.b 0x1747-0x8000(%a5),%d0
	add.w %d0,%d0			| 1 MHz AY -> 2 MHz YM
	cmp.w #0xfff,%d0
	bls.s 1f
	move.w #0xfff,%d0
1:	move.b %d0,YMS
	lsr.w #8,%d0
	move.b %d0,YMS+1
	move.b 0x1749-0x8000(%a5),%d0
	add.b %d0,%d0
	cmp.b #31,%d0
	bls.s 2f
	moveq #31,%d0
2:	move.b %d0,YMS+2
	move.b 0x174a-0x8000(%a5),%d0
	and.b #0x3f,%d0
	or.b #0x1b,%d0			| channels A/B silent
	move.b %d0,YMS+3
	move.b 0x174d-0x8000(%a5),%d0
	and.b #0x0f,%d0
	move.b %d0,YMS+4
	cmp.b #63,0x174a-0x8000(%a5)	| all off (0abe: pause, time up, end of a stage): so is the tune, until the engine is heard again
	seq MUSPAU
	st YMD
	move.l (%sp)+,%d0
	rts
KEYSCAN: movem.l %d0-%d1/%a0-%a1,-(%sp)
.ifdef DEMO
	movea.l KEYP,%a0
	lea 0x0f4b-0x8000(%a5),%a1
	moveq #9,%d4
1:	move.b (%a0)+,%d0
	not.b %d0
	move.b %d0,(%a1)+
	dbra %d4,1b
	cmpa.l #KEYEND,%a0
	bcs.s 1f
	lea KEYS,%a0
1:	move.l %a0,KEYP
.else
	lea KMAT,%a0
	lea 0x0f4b-0x8000(%a5),%a1
	moveq #8,%d4
1:	move.b (%a0)+,%d0
	not.b %d0
	move.b %d0,(%a1)+
	dbra %d4,1b
	moveq #0x0f,%d0			| row 9: stick
	and.b JOY,%d0
	tst.b GEARL
	beq.s 2f
	clr.b GEARL
	or.b #0x10,%d0			| fire = gear
2:	not.b %d0
	move.b %d0,(%a1)
	tst.b TURBL
	beq.s 3f
	clr.b TURBL
	bclr #7,0x0f4b+5-0x8000(%a5)	| SPACE = turbo
3:
.endif
	movem.l (%sp)+,%d0-%d1/%a0-%a1
	rts
	.include "video.s"
	.include "lib.s"
	.include "say.s"
	.include "mus.s"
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
	.include "cspr.s"
.endif
.endif
	.balign 2
	.include "tables.s"
	.balign 2
	.byte 0				| the level data must start at an odd address: it goes to one ($59ab), copied as longs
LEVELS:	.incbin "../levelste.bin"
	.balign 4
.ifdef DEMO
KEYS:	.incbin "keys.bin"
KEYEND:	.balign 4
.endif
	.balign 4
	.data				| (comes after everything else; bss.s starts with POOL2)
	.balign 4
SNAP:	.incbin "../snapste.bin"
	.include "bss.s"
