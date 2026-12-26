| Compiled sprites, after Jonathan Thomas's FASTER (github.com/jonathanopalise/le-mans-minigame, src/sprite_spans.php): for each
| silhouette and each of the 16 places in a word a piece of code is written that puts it on the screen. The shape goes into the
| blitter's end masks, so that every line is a plain copy (0203) of its words: nothing has to be cut out first. One go of the
| blitter does the four planes of a line.
|
| So that there is little to do between two lines, every picture also gets a copy of its colours in the order the blitter reads
| them: line by line, from the first word with something in it to the last, plane by plane. Whatever the place in a word, the source
| address is then right for the next line by itself; the screen address needs 152 added. The code depends on the silhouette only:
| the same thing in other colours uses the same code, with a copy of its own.
|
| The code expects a1 = end mask 3, a2 = end mask 1, a3, a4 = lower halves of source and destination (neither may cross a 64K border),
| a5 = lines, a6 = control, d0 = 4, d2 = 152; both step lengths and SYI set. It changes d1, d3, d4, d5 (values for control).
| In front of every picture: address of the table of its silhouette (16 pieces of code), address of its copy. 0 = none.
CSR = SCRBUF				| pieces of line, 20 bytes each
CSWMAX = 4096				| solid pixels, words + 1 per line
CSLEFT = 60000				| with less it is not worth it
CSRMAX = 200*10			| lines, those alike below each other as one: offset in the copy, first word, words, how many, screen offset
| a0 = memory, d0 = bytes of it
CSPR:	movem.l %d0-%d7/%a0-%a6,-(%sp)
	movea.l %a0,%a2
	add.l %a0,%d0
	| ---- first the screens: none may cross a 64K border, for the code changes only the lower half of the address. The one in
	| front of or behind the CPC's memory never does (main.s). The two others take 96256 bytes from the end at most
	move.l #SCRBUF+0xff,%d1
	clr.b %d1
	bsr CSSCR
	move.l %d1,SCR0A
	move.l SCR2A,%d1
	beq.s 1f
	bsr CSSCR
	move.l %d1,SCR2A
1:	move.l %d0,CSE
	sub.l %a2,%d0			| enough left?
	cmp.l #CSLEFT,%d0
	jblt 99f
	moveq #0,%d0			| the car's pictures are only made when a stage starts; the shapes are the same
	jbsr NCARM
	move.l %a2,CSWP
	lea CSWMAX(%a2),%a2
	move.l %a2,CSRP
	lea CSRMAX(%a2),%a2
	move.l %a2,CSCT
	lea CARN*4(%a2),%a2
	move.l %a2,CSTAB
	move.w #(ACSN+CARN)*16+CARN-1,%d1
	movea.l CSCT,%a0
1:	clr.l (%a0)+
	dbra %d1,1b
	movea.l %a0,%a2
	movea.l CSTAB,%a4
	| ---- the player's car first: it is always there
	lea CARP,%a3
	moveq #0,%d7
2:	movea.l (%a3)+,%a0
	bsr CSONE
	bne 9f
	bsr CSROOM			| only the place for the copy
	bne 9f
	movea.l CSCT,%a0
	move.l %a2,(%a0,%d7.w)
	adda.l %d0,%a2
	addq.w #4,%d7
	cmp.w #CARN*4,%d7
	bne.s 2b
	| ---- then the rest, small ones first: all pictures of a silhouette, 0
	lea ACSL,%a3
3:	move.l (%a3),%d0
	beq.s 9f
	movea.l %d0,%a0
	move.l %a4,%d7
	bsr CSONE
	bne.s 9f
4:	move.l (%a3)+,%d1
	beq.s 3b
	bsr CSROOM
	bne.s 9f
	movea.l %d1,%a0
	move.l %d7,-8(%a0)
	move.l %a2,-4(%a0)
	movea.l %a2,%a1
	bsr CSCOPY
	movea.l %a1,%a2
	bra.s 4b
9:	move.l %a2,CSUSED		| (for the tests)
99:	movem.l (%sp)+,%d0-%d7/%a0-%a6
	rts
| place for a copy at a2 without a 64K border in it: d0 = bytes. Not equal: no room. d0, a2
CSROOM:	move.l CSSZ,%d0
	move.l %a2,%d2
	add.l %d0,%d2
	subq.l #1,%d2
	move.l %a2,%d3
	eor.l %d2,%d3
	swap %d3
	tst.w %d3
	beq.s 1f
	clr.w %d2
	movea.l %d2,%a2
1:	move.l %a2,%d2
	add.l %d0,%d2
	cmp.l CSE,%d2
	bhi.s 2f
	moveq #0,%d2
	rts
2:	moveq #1,%d2
	rts
| a stage starts, its car pictures are made: copies of them
CSCARS:	tst.l CSTAB
	beq.s 9f
	movem.l %d0-%d7/%a0-%a6,-(%sp)
	lea CARP,%a3
	movea.l CSCT,%a4
	movea.l CSTAB,%a5
	moveq #CARN-1,%d7
1:	movea.l (%a3)+,%a0
	move.l (%a4)+,%d0
	beq.s 2f
	move.l %a5,-8(%a0)
	move.l %d0,-4(%a0)
	move.l %d0,-(%sp)
	movem.l %d7/%a0,-(%sp)
	bsr CSEXP
	movem.l (%sp)+,%d7/%a0
	movea.l (%sp)+,%a1
	bsr CSCOPY
2:	lea 64(%a5),%a5
	dbra %d7,1b
	movem.l (%sp)+,%d0-%d7/%a0-%a6
9:	rts
| d1 = a screen: another place for it if it crosses a 64K border, at the end of the memory, d0 (then lower). d2
CSSCR:	move.l %d1,%d2
	bsr CSCROS
	beq.s 9f
	move.l %d0,%d2
	sub.l #32000,%d2
	clr.b %d2
	bsr CSCROS
	beq.s 1f
	add.l #31999,%d2		| right below the border in it
	clr.w %d2
	sub.l #32000,%d2
1:	move.l %d2,%d1
	move.l %d2,%d0
9:	rts
| does a screen at d2 cross a 64K border? Not equal: yes
CSCROS:	move.l %d2,-(%sp)
	move.l %d2,-(%sp)
	add.l #31999,(%sp)
	move.w 4(%sp),%d2
	cmp.w (%sp),%d2
	movem.l (%sp)+,%d2		| (flags stay)
	movem.l (%sp)+,%d2
	rts
| ---- a0 = picture (width, lines, planes, data): solid pixels to CSW and table of lines, CSD = how many different ones, CSSZ = size of
| the copy. a2-a5 kept
CSEXP:	movem.l %a2-%a3,-(%sp)
	move.w (%a0)+,%d0
	add.w #15,%d0
	lsr.w #4,%d0
	move.w %d0,CSWD			| words
	move.w (%a0)+,%d7
	move.w %d7,CSH
	addq.l #2,%a0
	movea.l CSRP,%a1
	movea.l CSWP,%a2
	moveq #0,%d5			| offset
	moveq #0,%d6			| line on the screen
	clr.w CSD
	subq.w #1,%d7
1:	moveq #0,%d1			| word
	moveq #0,%d2			| first
	moveq #0,%d3			| last + 1
	movea.l %a2,%a3
2:	move.w (%a0),%d4
	lea 10(%a0),%a0
	not.w %d4
	move.w %d4,(%a2)+
	beq.s 4f
	tst.w %d3
	bne.s 3f
	move.w %d1,%d2
3:	move.w %d1,%d3
	addq.w #1,%d3
4:	addq.w #1,%d1
	cmp.w %d0,%d1
	bne.s 2b
	clr.w (%a2)+
	sub.w %d2,%d3
	tst.w CSD			| the same as the one above?
	beq.s 6f
	move.l %a3,-(%sp)
	suba.w %d0,%a3
	suba.w %d0,%a3
	subq.l #2,%a3
	move.w %d0,%d4
	movea.l (%sp),%a2
5:	cmpm.w (%a2)+,(%a3)+
	dbne %d4,5b
	movea.l (%sp)+,%a3
	bne.s 55f
	movea.l %a3,%a2			| yes: one more of that
	addq.w #1,-4(%a1)
	bra.s 7f
55:	movea.l %a3,%a2
	adda.w %d0,%a2
	adda.w %d0,%a2
	addq.l #2,%a2
6:	addq.w #1,CSD
	move.w %d5,(%a1)+
	move.w %d2,(%a1)+
	move.w %d3,(%a1)+
	move.w #1,(%a1)+
	move.w %d6,(%a1)+
7:	add.w #160,%d6
	lsl.w #3,%d3
	add.w %d3,%d5
	dbra %d7,1b
	move.l %d5,CSSZ
	movem.l (%sp)+,%a2-%a3
	rts
| ---- a0 = picture, a1 = where to: the copy, by the table of lines. a1 moved on; a2-a5, d7 kept
CSCOPY:	movem.l %d7/%a2-%a4,-(%sp)
	move.w (%a0)+,%d0
	add.w #15,%d0
	lsr.w #4,%d0
	mulu #10,%d0			| bytes a line
	addq.l #6,%a0			| first plane
	move.w CSD,%d7
	movea.l CSRP,%a2
	bra.s 8f
1:	addq.l #2,%a2
	move.w (%a2)+,%d1
	move.w (%a2)+,%d2
	move.w (%a2)+,%d5
	addq.l #2,%a2
	add.w %d1,%d1
	move.w %d1,%d3
	lsl.w #2,%d1
	add.w %d3,%d1			| words x 10
	subq.w #1,%d5
	subq.w #1,%d2
	bpl.s 2f
	moveq #0,%d2			| (empty)
	move.w %d5,%d3
	addq.w #1,%d3
	mulu %d0,%d3
	adda.w %d3,%a0
	bra.s 8f
2:	lea (%a0,%d1.w),%a3
	moveq #3,%d3
3:	movea.l %a3,%a4
	move.w %d2,%d4
4:	move.w (%a4),(%a1)+
	lea 10(%a4),%a4
	dbra %d4,4b
	addq.l #2,%a3
	dbra %d3,3b
	adda.w %d0,%a0
	dbra %d5,2b
8:	dbra %d7,1b
	movem.l (%sp)+,%d7/%a2-%a4
	rts
| one silhouette: a0 = picture; a4 = its 16 entries (moved on); a2 = where the code goes. Not equal: no room left. d7, a3 kept
CSONE:	movem.l %d7/%a3,-(%sp)
	bsr CSEXP
	clr.w CSS
	| ---- each shift
10:	bsr CSCAN
	move.l %a1,%d0			| room for the longest code this could give?
	sub.l #CSR,%d0
	add.l %d0,%d0
	move.w CSH,%d1
	mulu #18,%d1
	add.l %d1,%d0
	add.l #2000,%d0
	add.l %a2,%d0
	cmp.l CSE,%d0
	bhi.s 90f
	move.l %a2,(%a4)+
	bsr CSEMIT
	movea.l CSWP,%a0		| one pixel to the right
	move.w CSD,%d7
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
| ---- find the pieces, in chains by kind: words * 8 + words of the line that it does not read + 1. (One read too many can happen, hence
| the 1.) -> a1 = end of the list. a2, a4 kept
| a piece: next one, screen offset, offset in the copy, masks 1, 2, 3, 2 x number of its control value, offset in the copy afterwards,
| lines
CSCAN:	movem.l %a2/%a4,-(%sp)
	lea CSTL,%a5			| where to hang the next piece of each kind
	lea CSHD,%a0
	movea.l %a5,%a1
	move.w CSWD,%d0
	addq.w #2,%d0
	lsl.w #3,%d0
	subq.w #1,%d0
1:	move.l %a0,(%a1)+
	addq.l #4,%a0
	dbra %d0,1b
	movea.l CSWP,%a0
	lea CSR,%a1
	moveq #-1,%d2
	move.w CSS,%d0
	lsr.w %d0,%d2			| pixels that come from the word itself; the others are from the one before
	move.w CSD,%d7
	movea.l CSRP,%a4		| line of the table
	movea.w CSWD,%a6
	bra.s 80f
10:	move.w %a6,%d3			| words left, less one
11:	move.w (%a0)+,%d0
	bne.s 20f
12:	dbra %d3,11b
70:	lea 10(%a4),%a4
80:	dbra %d7,10b
	movem.l (%sp)+,%a2/%a4
	rts
20:	addq.l #4,%a1			| a piece starts
	move.w %a6,%d1
	sub.w %d3,%d1
	move.w %d1,%d4
	lsl.w #3,%d1
	add.w 8(%a4),%d1
	move.w %d1,(%a1)+
	move.w %d4,(%a1)+		| (word, for the moment)
	move.w %d0,(%a1)+
	moveq #1,%d6
	subq.w #1,%d3
	bmi.s 30f
	move.w (%a0)+,%d1		| second word
	beq.s 30f
	move.w %d1,%d0
	moveq #2,%d6
	subq.w #1,%d3
	bmi.s 30f
	move.w (%a0)+,%d1		| third: the second is one in the middle
	beq.s 30f
	move.w %d0,(%a1)
21:	move.w %d1,%d0
	addq.w #1,%d6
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
	| d6 words, d0 = the last of them, a1 at mask 2
40:	addq.l #2,%a1
	move.w %d0,(%a1)+
	moveq #0,%d4
	move.w %d6,%d5			| words read
	and.w %d2,%d0
	bne.s 42f
	cmp.w #1,%d6
	beq.s 42f
	moveq #2,%d4			| NFSR: one less
	subq.w #1,%d5
42:	cmp.w -6(%a1),%d2		| any of mask 1 to the left of the word's own pixels?
	bcc.s 44f
	addq.w #4,%d4			| FXSR: one more, starts a word earlier
	addq.w #1,%d5
	subq.w #1,-8(%a1)
44:	move.w %d4,(%a1)+
	move.w -10(%a1),%d1		| word -> offset in the copy
	sub.w 2(%a4),%d1
	add.w %d1,%d1
	add.w (%a4),%d1
	move.w %d1,-10(%a1)
	move.w 4(%a4),%d0
	addq.w #1,%d0
	sub.w %d5,%d0			| words not read, + 1
	lsl.w #3,%d6
	add.w %d0,%d6
	add.w %d6,%d6
	add.w %d6,%d6
	move.w 6(%a4),%d5
	move.w 4(%a4),%d0
	lsl.w #3,%d0
	mulu %d5,%d0
	add.w %d0,%d1
	move.w %d1,(%a1)+
	move.w %d5,(%a1)+
	lea -20(%a1),%a1
	movea.l (%a5,%d6.w),%a3
	move.l %a1,(%a3)
	move.l %a1,(%a5,%d6.w)
	lea 20(%a1),%a1
	rts
| ---- write the code. a2 = where (moved on)
CSEMIT:	move.l %a4,-(%sp)
	suba.l %a3,%a3			| masks as they are: unknown
	suba.l %a4,%a4
	suba.l %a5,%a5
	moveq #0,%d4			| screen address less the start
	moveq #0,%d5			| source address
	moveq #0,%d6			| control values that are in their registers
	moveq #32,%d7			| kind x 4
	moveq #0,%d3			| words of the last one
	movea.w #1,%a6			| words not read + 1: caller sets SYI for 1
1:	move.w CSWD,%d2			| next kind that there is any of
	addq.w #2,%d2
	lsl.w #5,%d2
	cmp.w %d2,%d7
	bcc.s 5f
	lea CSTL,%a1
	adda.w %d7,%a1
	move.l #CSHD,%d1
	ext.l %d7
	add.l %d7,%d1
3:	cmp.l (%a1)+,%d1		| its chain still hangs on its hook: empty
	bne.s 4f
	addq.l #4,%d1
	addq.w #4,%d7
	cmp.w %d2,%d7
	bcs.s 3b
5:	move.w #0x4e75,(%a2)+		| rts
	movea.l (%sp)+,%a4
	rts
4:	movea.l -(%a1),%a0
	clr.l (%a0)			| end of the chain
	movea.l %d1,%a0
	move.l (%a0),%d0
10:	movea.l %d0,%a0
	move.w %d7,%d0			| settings of this kind
	lsr.w #5,%d0
	cmp.w %d0,%d3
	beq.s 11f
	move.w %d0,%d3
	move.w #0x31fc,(%a2)+		| move.w #words,XC
	move.w %d0,(%a2)+
	move.w #0x8a36,(%a2)+
	lsl.w #3,%d0
	neg.w %d0
	add.w #10,%d0
	move.w #0x31fc,(%a2)+		| move.w #back to the next plane,DYI
	move.w %d0,(%a2)+
	move.w #0x8a30,(%a2)+
11:	move.w %d7,%d0
	lsr.w #2,%d0
	and.w #7,%d0
	cmp.w %a6,%d0
	beq.s 20f
	movea.w %d0,%a6
	add.w %d0,%d0
	move.w #0x31fc,(%a2)+		| move.w #on to the next plane,SYI
	move.w %d0,(%a2)+
	move.w #0x8a22,(%a2)+
20:	movem.w 4(%a0),%d0-%d2		| where it is, mask 1
	cmp.w %d1,%d5
	beq.s 22f
	sub.w %d5,%d1
	move.w #0x0653,(%a2)+		| addi.w #n,(a3)
	move.w %d1,(%a2)+
22:	move.w 16(%a0),%d5
	cmp.w %d0,%d4
	beq.s 23f
	neg.w %d4
	add.w %d0,%d4
	cmp.w #152,%d4
	bne.s 21f
	move.w #0xd554,(%a2)+		| add.w d2,(a4)
	bra.s 23f
21:	move.w #0x0654,(%a2)+		| addi.w #n,(a4)
	move.w %d4,(%a2)+
23:	move.w %d0,%d4
	addq.w #8,%d4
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
	move.w #0x32bc,(%a2)+		| move.w #mask 3,(a1)
	move.w %d2,(%a2)+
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
30:	move.w 14(%a0),%d0		| which control value
	bset %d0,%d6
	bne.s 31f
	move.w CSKL(%pc,%d0.w),(%a2)+	| move.w #control,its register
	move.w CSKV(%pc,%d0.w),%d1
	or.w CSS,%d1
	move.w %d1,(%a2)+
31:	move.w #0x3a80,(%a2)+		| move.w d0,(a5)
	move.w CSKG(%pc,%d0.w),%d0
	move.w %d0,(%a2)+		| move.w control,(a6)
	move.w 18(%a0),%d1
	subq.w #1,%d1
	beq.s 33f
	move.w %d1,%d2			| the same again, one line down
	mulu #160,%d2
	add.w %d2,%d4
	subq.w #1,%d1
32:	move.l #0xd5543a80,(%a2)+
	move.w %d0,(%a2)+
	dbra %d1,32b
33:
	move.l (%a0),%d0
	movea.l %d0,%a0
	bne 20b
	addq.w #4,%d7
	bra 1b
CSKL:	.dc.w 0x323c,0x363c,0x383c,0x3a3c	| move.w #,d1 d3 d4 d5
CSKV:	.dc.w 0xc000,0xc040,0xc080,0xc0c0	| nothing, NFSR, FXSR, both
CSKG:	.dc.w 0x3c81,0x3c83,0x3c84,0x3c85	| move.w d1 d3 d4 d5,(a6)
| ---------------------------------------------------------------- draw one: a0 = picture, NS_X, NS_B, NS_C. Not equal: it has been
| drawn. Equal: there is no code for it, or it is not all in view. Changes everything but a0 and a6
NCSPR:	move.l -4(%a0),%d1
	beq 9f
	movea.l %d1,%a3
	move.w NS_X,%d0
	bmi 8f
	move.w (%a0)+,%d1
	add.w %d0,%d1
	cmp.w #320,%d1
	bgt 7f
	move.w NS_B,%d2
	cmp.w NS_C,%d2
	bgt 7f
	move.w (%a0)+,%d3
	sub.w %d3,%d2
	addq.w #1,%d2			| top line
	bmi 6f
	movea.l -12(%a0),%a1
	moveq #15,%d5
	and.w %d0,%d5
	add.w %d5,%d5
	add.w %d5,%d5
	move.l (%a1,%d5.w),%d5
	move.w %d2,%d4			| where on the screen (in one piece of 64K)
	add.w %d4,%d4
	add.w %d4,%d4
	add.w %d2,%d4
	lsl.w #5,%d4
	movea.l NSCR,%a1
	adda.w %d4,%a1
	lsr.w #4,%d0
	move.w %d0,%d4
	lsl.w #3,%d4
	adda.w %d4,%a1
	subq.w #1,%d1
	lsr.w #4,%d1
	sub.w %d0,%d1
	addq.w #1,%d1
	jbsr NRECT
	move.l %a3,B_SRC.w
	move.l %a1,B_DST.w
	move.l #0x00020002,B_SXI.w	| and SYI
	move.w #8,B_DXI.w
	move.w #0x0203,%d0
	moveq #15,%d1
	and.w (%a0),%d1
	bne.s 1f
	moveq #0,%d0			| all black: nothing to read
1:	move.w %d0,B_HOP.w
	lea B_EM3.w,%a1
	lea B_EM1.w,%a2
	lea B_SRC+2.w,%a3
	lea B_DST+2.w,%a4
	lea B_YC.w,%a5
	move.l %a6,%d6
	lea B_CTL.w,%a6
	moveq #4,%d0
	move.w #152,%d2
	pea 2f(%pc)
	move.l %d5,-(%sp)
	rts
2:	movea.l %d6,%a6
	subq.l #4,%a0
	moveq #1,%d0
	rts
6:	subq.l #2,%a0
7:	subq.l #2,%a0
8:	moveq #0,%d0
9:	rts
