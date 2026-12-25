# st_x = st with the old stretch routine (nsegold.s) run beside the new one
import os,re,shutil
os.makedirs('st_x',exist_ok=True)
for f in os.listdir('st'):
    if f.endswith(('.s','.py','.ld')):shutil.copy('st/'+f,'st_x/'+f)
o=open('nsegold.s').read().replace('NSEG:','NSEGO:').replace('RLD2','CKD2')
if os.environ.get('BAD'):o=o.replace('sub.b %d1,%d3','sub.b %d1,%d3\n\taddq.b #2,%d3')
chk=r'''
CKVARS='''+"'x'"+r'''
CKD2:	.dc.w 0
CKF:	.dc.w 0
CKRN:	.dc.w 0
CKI:	.space 32
CKO:	.space 40
CKV:	.space 24
CKW:	.space 24
	.globl DBN
DBN:	.dc.l 0
DBT:	.dc.l 0
	.macro CKSV p			| what goes on from stretch to stretch
	move.w NY,\p
	move.w NYMIN,\p+2
	move.l NLAD,\p+4
	move.w RLSTD,\p+8
	.endm
	.macro CKLD p
	move.w \p,NY
	move.w \p+2,NYMIN
	move.l \p+4,NLAD
	move.w \p+8,RLSTD
	.endm
| d5 = checksum of the lines drawn (d6: also cleared); NY = line above the topmost, CKI+3 lines
CKSUM:	moveq #0,%d7
	move.b CKI+3,%d7
	move.w NY,%d0
	addq.w #1,%d0
	move.w %d0,%d1
	lsl.w #2,%d1
	lea NKEY,%a1
	adda.w %d1,%a1
	add.w #SKYL,%d0
	mulu #160,%d0
	movea.l NSCR,%a0
	adda.l %d0,%a0
	moveq #0,%d5
	subq.w #1,%d7
1:	add.l (%a1),%d5
	rol.l #1,%d5
	addq.l #4,%a1
	moveq #19,%d1
2:	add.l (%a0),%d5
	rol.l #1,%d5
	tst.w %d6
	beq.s 3f
	clr.l (%a0)
3:	addq.l #8,%a0
	dbra %d1,2b
	dbra %d7,1b
	rts
CKBEG:	movem.l %d1-%d3,CKI
	move.w 6(%a6),CKI+12
	move.w 8(%a6),CKI+14
	CKSV CKV
	move.w RLNEXT,CKRN+0
	move.w CKRNO,RLNEXT
	tst.w CKRN			| new one starts afresh: so does the old one
	bne.s 1f
	clr.w RLNEXT
1:	tst.w RLNEXT
	beq.s 1f
	CKLD CKW
1:	jbsr NSEGO
	movem.l %d0-%d3/%a2-%a3,CKO
	move.w 6(%a6),CKO+24
	move.w 8(%a6),CKO+26
	CKSV CKW
	move.w RLNEXT,CKRNO
	tst.w %d0
	beq.s 2f
	moveq #1,%d6
	jbsr CKSUM
	move.l %d5,CKO+28
	addq.l #1,DBN
2:	CKLD CKV
	move.w CKRN,RLNEXT
	move.w CKI+12,6(%a6)
	move.w CKI+14,8(%a6)
	movem.l CKI,%d1-%d3
	move.l %a5,%d5
	move.l %a5,%d6
	move.l %a5,%d7
	st CKF
	jbra NSEG
CKRNO:	.dc.w 0
CKBAD:	move.w %d7,TRAPINF
	move.w CKI+2,TRAPINF+2
	jmp TRAP
CKMAR:	tst.b CKF
	beq.s 1f
	clr.b CKF
	tst.l CKO
	beq.s 1f
	move.w #0xbad1,%d7
	jbra CKBAD
1:	rts
CKEND:	tst.b CKF
	jbeq 9f
	clr.b CKF
	movem.l %d0-%d7/%a0-%a3,-(%sp)
	move.w #0xbad2,%d7
	tst.l CKO
	jbeq CKBAD
	move.w #0xbad3,%d7
	cmp.l CKO+4,%d1
	jbne CKBAD
	move.w #0xbad4,%d7
	cmp.l CKO+8,%d2
	jbne CKBAD
	move.w #0xbad5,%d7
	cmp.l CKO+12,%d3
	jbne CKBAD
	move.w #0xbad6,%d7
	cmpa.l CKO+16,%a2
	jbne CKBAD
	cmpa.l CKO+20,%a3
	jbne CKBAD
	move.w #0xbad7,%d7
	move.w 6(%a6),%d0
	cmp.w CKO+24,%d0
	jbne CKBAD
	move.b 8(%a6),%d0
	cmp.b CKO+26,%d0
	jbne CKBAD
	move.w #0xbad8,%d7
	move.w NY,%d0
	cmp.w CKW,%d0
	jbne CKBAD
	move.w NYMIN,%d0
	cmp.w CKW+2,%d0
	jbne CKBAD
	move.l NLAD,%d0
	cmp.l CKW+4,%d0
	jbne CKBAD
	moveq #0,%d6
	jbsr CKSUM
	move.w #0xbad9,%d7
	cmp.l CKO+28,%d5
	jbne CKBAD
	addq.l #1,DBT
	movem.l (%sp)+,%d0-%d7/%a0-%a3
9:	rts
'''.replace("CKVARS='x'\n",'')
n=open('st_x/nat.s').read();i=n.index('NSEG:	move.b 8');n=n[:i]+o+chk+n[i:];open('st_x/nat.s','w').write(n)
z=open('st_x/z80.s').read()
assert z.count('	jbra NSEG	')==1
z=z.replace('	jbra NSEG	','	jbra CKBEG	').replace('\nMARST:','\nMARST:\n.ifndef NATS\n	jbsr CKMAR\n.endif\n',1).replace('\nL4b68:','\nL4b68:\n.ifndef NATS\n	jbsr CKEND\n.endif\n',1)
open('st_x/z80.s','w').write(z)
