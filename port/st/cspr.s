| Compiled sprites, after Jonathan Thomas's FASTER (github.com/jonathanopalise/le-mans-minigame, src/sprite_spans.php): for each
| silhouette and each of the 16 places in a word a piece of code is written that puts it on the screen. The shape goes into the
| blitter's end masks, so that every line is a plain copy (0203) of its words: nothing has to be cut out first. One go of the
| blitter does the four planes of a line. The lines are sorted by words, FXSR and NFSR, as those need other settings.
| The code depends on the silhouette only, not on the colours: the same thing on another stage uses the same code.
|
| The code expects a0 = first plane of the picture, a1 = screen, a2 = end mask 1, a3 = source, a4 = destination, a5 = lines, a6 = control,
| d0 = 4, d2 = 160, d3 = bytes per line of the picture; steps of 10 and 8 between words and 0203 set. It changes d1, d6, a0, a1.
CSW = SCRBUF				| solid pixels, words + 1 per line
CSR = SCRBUF+4096			| pieces of line, 14 bytes each
| a0 = memory, d0 = bytes of it
CSPR:	movem.l %d0-%d7/%a0-%a6,-(%sp)
	move.l %a0,%d1
	addq.l #3,%d1
	and.b #0xfc,%d1
	movea.l %d1,%a2
	add.l %a0,%d0
	move.l %d0,CSE			| end
	move.l %a2,CSTAB
	move.w #(ACSN+CARN+1)*16-1,%d1	| where the code for each is: none yet
1:	clr.l (%a2)+
	dbra %d1,1b
	moveq #0,%d0			| the player's car first: it is always there. Its pictures are only made when a stage starts
	jbsr NCARM
	lea CARP,%a3
	movea.l CSTAB,%a4
	lea (ACSN+1)*64(%a4),%a4
	move.w #CARN-1,%d7
2:	movea.l (%a3)+,%a0
	bsr.s CSONE
	bne.s 9f
	dbra %d7,2b
	lea ACSL,%a3			| then the rest, small ones first
	movea.l CSTAB,%a4
	lea 64(%a4),%a4
3:	move.l (%a3)+,%d0
	beq.s 9f
	movea.l %d0,%a0
	bsr.s CSONE
	beq.s 3b
9:	move.l %a2,CSUSED
	movem.l (%sp)+,%d0-%d7/%a0-%a6
	rts
| one picture: a0 = width, lines, planes, data; a4 = its 16 entries (moved on); a2 = where the code goes. Not equal: no room left
CSONE:	movem.l %d7/%a3,-(%sp)
	move.w (%a0)+,%d0
	add.w #15,%d0
	lsr.w #4,%d0
	move.w %d0,CSWD			| words
	mulu #10,%d0
	move.w %d0,CSST			| bytes per line
	move.w (%a0)+,%d7
	move.w %d7,CSH
	addq.l #2,%a0
	lea CSW,%a1
	subq.w #1,%d7
1:	move.w CSWD,%d6
	subq.w #1,%d6
2:	move.w (%a0),%d0
	not.w %d0
	move.w %d0,(%a1)+
	lea 10(%a0),%a0
	dbra %d6,2b
	clr.w (%a1)+
	dbra %d7,1b
	clr.w CSS
	| ---- each shift
10:	bsr.s CSCAN
	move.l %a1,%d0			| room for the longest code this could give?
	sub.l #CSR,%d0
	move.l %d0,%d1
	add.l %d0,%d0
	add.l %d1,%d0
	add.l #1000,%d0
	add.l %a2,%d0
	cmp.l CSE,%d0
	bhi.s 90f
	move.l %a2,(%a4)+
	bsr CSEMIT
	lea CSW,%a0			| one pixel to the right
	move.w CSH,%d7
	subq.w #1,%d7
	move.w CSWD,%d0
3:	move.w %d0,%d6
	subq.w #1,%d6			| (before the shift: it changes X, dbra does not)
	lsr.w (%a0)+
4:	roxr.w (%a0)+
	dbra %d6,4b
	dbra %d7,3b
	addq.w #1,CSS
	cmp.w #16,CSS
	bne.s 10b
	moveq #0,%d0
	bra.s 91f
90:	moveq #1,%d0
91:	movem.l (%sp)+,%d7/%a3
	rts
| ---- find the pieces, in chains by kind (words * 16, + 8 without FXSR, + 4 without NFSR). -> a1 = end of the list. a2, a4 kept
| a piece: next one, screen offset, picture offset, masks 1, 2, 3
CSCAN:	movem.l %a2/%a4,-(%sp)
	lea CSTL,%a5			| where to hang the next piece of each kind
	lea CSHD,%a0
	movea.l %a5,%a1
	moveq #31,%d0
1:	move.l %a0,(%a1)+
	addq.l #4,%a0
	dbra %d0,1b
	lea CSW,%a0
	lea CSR,%a1
	moveq #-1,%d2
	move.w CSS,%d0
	lsr.w %d0,%d2			| pixels that come from the word itself; the others are from the one before
	move.w CSH,%d7
	suba.l %a2,%a2			| line on the screen
	suba.l %a4,%a4			| line of the picture
	movea.w CSST,%a6
	bra 80f
10:	move.w %a2,%d4
	move.w %a4,%d5
	move.w CSWD,%d3			| words left, less one
11:	move.w (%a0)+,%d0
	bne.s 20f
12:	addq.w #8,%d4
	add.w #10,%d5
	dbra %d3,11b
70:	lea 160(%a2),%a2
	adda.l %a6,%a4
80:	dbra %d7,10b
	movem.l (%sp)+,%a2/%a4
	rts
20:	addq.l #4,%a1			| a piece starts
	move.w %d4,(%a1)+
	move.w %d5,(%a1)+
	move.w %d0,(%a1)+
	moveq #16,%d6
	addq.w #8,%d4
	add.w #10,%d5
	subq.w #1,%d3
	bmi.s 30f
	move.w (%a0)+,%d1		| second word
	beq.s 30f
	move.w %d1,%d0
	moveq #32,%d6
	addq.w #8,%d4
	add.w #10,%d5
	subq.w #1,%d3
	bmi.s 30f
	move.w (%a0)+,%d1		| third: the second is one in the middle
	beq.s 30f
	move.w %d0,(%a1)
21:	move.w %d1,%d0
	add.w #16,%d6
	addq.w #8,%d4
	add.w #10,%d5
	subq.w #1,%d3
	bmi.s 30f
	move.w (%a0)+,%d1
	beq.s 30f
	cmp.w (%a1),%d0			| there is one mask for all words in the middle
	beq.s 21b
	bsr.s 40f			| another one: up to here, and start again
	move.w -2(%a0),%d0
	bra.s 20b
30:	bsr.s 40f
	tst.w %d3
	bpl.s 12b
	bra.s 70b
	| d6 = 16 x words, d0 = the last of them, a1 at mask 2: which kind?
40:	addq.l #2,%a1
	move.w %d0,(%a1)+
	and.w %d2,%d0
	bne.s 42f			| no NFSR
	cmp.w #16,%d6
	bne.s 43f
42:	addq.w #4,%d6
43:	move.w -6(%a1),%d1
	cmp.w %d2,%d1			| any of mask 1 to the left of the word's own pixels?
	bhi.s 44f
	addq.w #8,%d6
	bra.s 45f
44:	sub.w #10,-8(%a1)		| FXSR: starts a word earlier
45:	lea -14(%a1),%a1
	movea.l (%a5,%d6.w),%a3
	move.l %a1,(%a3)
	move.l %a1,(%a5,%d6.w)
	lea 14(%a1),%a1
	rts
| ---- write the code. a2 = where (moved on)
CSEMIT:	movem.l %a4,-(%sp)
	suba.l %a3,%a3			| masks as they are: unknown
	suba.l %a4,%a4
	suba.l %a5,%a5
	moveq #0,%d4			| a1 less the start
	moveq #0,%d5			| a0
	moveq #16,%d7			| kind x 4
	moveq #0,%d3			| words of the last one
1:	lea CSTL,%a0
	movea.l (%a0,%d7.w),%a0
	clr.l (%a0)			| end of the chain
	lea CSHD,%a0
	move.l (%a0,%d7.w),%d0
	bne.s 10f
2:	addq.w #4,%d7
	cmp.w #128,%d7
	bne.s 1b
	move.w #0x4e75,(%a2)+		| rts
	movea.l (%sp)+,%a4
	rts
10:	movea.l %d0,%a0
	move.w %d7,%d0			| settings of this kind
	lsr.w #4,%d0
	cmp.w %d0,%d3
	beq.s 11f
	move.w %d0,%d3
	move.w #0x31fc,(%a2)+		| move.w #words,XC
	move.w %d0,(%a2)+
	move.w #0x8a36,(%a2)+
	move.w %d0,%d1
	lsl.w #3,%d1
	neg.w %d1
	add.w #10,%d1
	move.w #0x31fc,(%a2)+		| move.w #back to the next plane,DYI
	move.w %d1,(%a2)+
	move.w #0x8a30,(%a2)+
11:	move.w #0xc000,%d1
	or.w CSS,%d1
	btst #3,%d7
	bne.s 12f
	or.w #0x80,%d1			| FXSR: one word read more
	addq.w #1,%d0
12:	btst #2,%d7
	bne.s 13f
	or.w #0x40,%d1			| NFSR: one less
	subq.w #1,%d0
13:	move.w #0x323c,(%a2)+		| move.w #control,d1
	move.w %d1,(%a2)+
	mulu #10,%d0
	neg.w %d0
	add.w #12,%d0
	move.w #0x31fc,(%a2)+		| move.w #back to the next plane,SYI
	move.w %d0,(%a2)+
	move.w #0x8a22,(%a2)+
20:	movem.w 4(%a0),%d0-%d2		| where it is, mask 1
	sub.w %d1,%d5
	beq.s 22f
	neg.w %d5
	move.w #0x41e8,(%a2)+		| lea n(a0),a0
	move.w %d5,(%a2)+
22:	move.w %d1,%d5
	sub.w %d0,%d4
	beq.s 23f
	neg.w %d4
	move.w #0x43e9,(%a2)+		| lea n(a1),a1
	move.w %d4,(%a2)+
23:	move.w %d0,%d4
	cmp.w #2,%d3			| masks
	bhi.s 26f
	cmp.w %a3,%d2
	beq.s 24f
	movea.w %d2,%a3
	move.w #0x34bc,(%a2)+		| move.w #mask 1,(a2)
	move.w %d2,(%a2)+
24:	cmp.w #1,%d3
	beq.s 30f
25:	move.w 12(%a0),%d2
	cmp.w %a5,%d2
	beq.s 30f
	movea.w %d2,%a5
	move.w #0x357c,(%a2)+		| move.w #mask 3,4(a2)
	move.w %d2,(%a2)+
	move.w #4,(%a2)+
	bra.s 30f
26:	move.w 10(%a0),%d1
	cmp.w %a4,%d1
	beq.s 28f
	movea.w %d1,%a4
	cmp.w %a3,%d2
	beq.s 27f
	movea.w %d2,%a3
	move.w #0x24bc,(%a2)+		| move.l #masks 1 and 2,(a2)
	move.w %d2,(%a2)+
	move.w %d1,(%a2)+
	bra.s 25b
27:	move.w #0x357c,(%a2)+		| move.w #mask 2,2(a2)
	move.w %d1,(%a2)+
	move.w #2,(%a2)+
	bra.s 25b
28:	cmp.w %a3,%d2
	beq.s 25b
	movea.w %d2,%a3
	move.w #0x34bc,(%a2)+
	move.w %d2,(%a2)+
	bra.s 25b
	| how many lines alike below each other?
30:	moveq #0,%d6
	movea.l %a0,%a1
31:	addq.w #1,%d6
	add.w #160,%d4
	add.w %a6,%d5
	move.l (%a0),%d0
	beq.s 33f
	movea.l %d0,%a0
	cmp.w 4(%a0),%d4
	bne.s 33f
	cmp.w 6(%a0),%d5
	bne.s 33f
	move.w 8(%a0),%d0
	cmp.w 8(%a1),%d0
	bne.s 33f
	cmp.w #2,%d3
	bcs.s 31b
	move.w 12(%a0),%d0
	cmp.w 12(%a1),%d0
	bne.s 33f
	cmp.w #2,%d3
	beq.s 31b
	move.w 10(%a0),%d0
	cmp.w 10(%a1),%d0
	beq.s 31b
33:	subq.w #1,%d6
	beq.s 41f
	cmp.w #1,%d6
	beq.s 40f
	move.w #0x3c3c,(%a2)+		| move.w #lines - 1,d6
	move.w %d6,(%a2)+
	bsr.s 50f
	move.l #0x51cefff2,(%a2)+	| dbra
	bra.s 42f
40:	bsr.s 50f
41:	bsr.s 50f
42:	tst.l %d0			| 0: that was the last one of the kind
	bne 20b
	bra 2b
50:	move.l #0x26882889,(%a2)+	| move.l a0,(a3); move.l a1,(a4)
	move.l #0x3a803c81,(%a2)+	| move.w d0,(a5); move.w d1,(a6)
	move.l #0xd0c3d2c2,(%a2)+	| adda.w d3,a0; adda.w d2,a1
	rts
