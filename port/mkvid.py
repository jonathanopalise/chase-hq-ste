o=[]
def p(*l):o.extend(l)
p('| CPC mode 0 screen -> ST low res, 2 bytes at a time through two small tables',
'MKTAB:	lea NIBT,%a0','	moveq #0,%d0',
'1:	moveq #0,%d1',
'	| pixel 0: planes 0-3 = bits 7,3,5,1  pixel 1: bits 6,2,4,0')
for plane,(b0,b1) in enumerate(((7,6),(3,2),(5,4),(1,0))):
    sh=24-8*plane
    p('	btst #%d,%%d0'%b0,'	beq.s 2f','	or.l #0x%x,%%d1'%(0xc<<sh),'2:','	btst #%d,%%d0'%b1,'	beq.s 2f','	or.l #0x%x,%%d1'%(3<<sh),'2:')
p('	move.l %d1,(%a0)+','	addq.w #1,%d0','	cmp.w #256,%d0','	bne.w 1b',
'	lea NIBT,%a0','	lea SBT,%a1','	move.w #255,%d2',
'3:	move.l (%a0)+,%d3','	move.l %d3,(%a1)+','	lsl.l #4,%d3','	move.l %d3,1020(%a1)','	dbra %d2,3b','	rts')
p('PRESENT:','.ifdef NAT','	tst.b NDRV','	beq.s 1f','	move.l #NEND,NVEC','	trap #3','	rts','1:	jbsr NOLD','.endif','	movem.l %d0-%d7/%a0-%a6,-(%sp)','	| the previous frame must be on display before its predecessor is overwritten','.ifdef DEMO','	tst.l PEND','	beq.s 1f','	addq.l #1,STALLS','	move.w VBLC,%d0','.endif','1:	tst.l PEND','	bne.s 1b',
'	jbsr HUDUP','	tst.b SKYF','	bne.s 1f','	move.w #0xc0c0,%d0','	cmp.w TSCOL,%d0','	beq.s 1f','	jbsr TSETC','1:	clr.b SKYF','	clr.w CSTKN',
'	lea SBT+1024,%a2','	lea TPM,%a3','	lea LINE0,%a4','	move.l SCR0,%d0','	tst.w CUR','	beq.s 2f','	addq.l #4,%a3','	lea LINE1,%a4','	move.l SCR1,%d0',
'2:	move.l %d0,BACK','	movea.l %d0,%a1','	movem.l %a4-%a6,-(%sp)','	lea TS,%a0','	lea TSD,%a4','	moveq #SKL-1,%d6',
'TLN:	move.l (%a3),%d7','	move.l (%a4)+,%d5','	move.l %d5,(%a3)','	addq.l #8,%a3','	or.l %d5,%d7','	jbeq TLE','	movea.l %a0,%a5','	movea.l %a1,%a6','TLS:	cmp.l #0x01000000,%d7','	bcc.s TLT','	lsl.l #8,%d7','	lea 32(%a5),%a5','	lea 64(%a6),%a6','	jbra TLS',
'TLT:	btst #31,%d7','	jbne TGR','TGS:	addq.l #4,%a5','	addq.l #8,%a6','	add.l %d7,%d7','	bpl.s TGS','TGR:','	move.l (%a5),%d2','	and.l HM-TS(%a5),%d2','	or.l HC-TS(%a5),%d2',
'	moveq #0,%d0','	move.w %d2,%d0','	move.w %d0,%d1','	lsr.w #6,%d0','	and.w #0x3fc,%d0','	and.w #0xff,%d1','	add.w %d1,%d1','	add.w %d1,%d1','	sub.w #1024,%d1','	move.l (%a2,%d1.w),%d1','	or.l (%a2,%d0.w),%d1','	movep.l %d1,1(%a6)','	clr.w %d2','	swap %d2','	move.w %d2,%d1','	lsr.w #6,%d2','	and.w #0x3fc,%d2','	and.w #0xff,%d1','	add.w %d1,%d1','	add.w %d1,%d1','	sub.w #1024,%d1','	move.l (%a2,%d1.w),%d1','	or.l (%a2,%d2.w),%d1','	movep.l %d1,0(%a6)',
'	add.l %d7,%d7','	jbeq TLE','	addq.l #4,%a5','	addq.l #8,%a6','	btst #31,%d7','	jbne TGR','	jbra TLS','TLE:	lea 80(%a0),%a0','	lea 160(%a1),%a1','	dbra %d6,TLN',
'	| wipe the lines that had something in them','	lea TSD,%a4','	lea TS,%a0','	move.w TSCOL,%d1','	swap %d1','	move.w TSCOL,%d1','	moveq #SKL-1,%d6',
'1:	tst.l (%a4)+','	beq.s 3f','	clr.l -4(%a4)','	movea.l %a0,%a5','	moveq #4,%d0','2:	move.l %d1,(%a5)+','	move.l %d1,(%a5)+','	move.l %d1,(%a5)+','	move.l %d1,(%a5)+','	dbra %d0,2b','3:	lea 80(%a0),%a0','	dbra %d6,1b','	movem.l (%sp)+,%a4-%a6')
# ---- playfield, 320 pixels: 2 strip groups + 16 centre groups + 2 strip groups per line
p('	| playfield','	lea WS,%a3','	movea.l RAMB,%a0','	moveq #0,%d0','	move.b 0x1645-0x8000(%a5),%d0','	lsl.w #8,%d0','	adda.l %d0,%a0','	lea 8*64(%a0),%a0','	tst.b WDRAW','	bne.s 2f',
'	movea.l %a3,%a0','	move.w #511,%d0','1:	clr.l (%a0)+','	dbra %d0,1b',
'	lea WS,%a3','	movea.l RAMB,%a0','	moveq #0,%d0','	move.b 0x1645-0x8000(%a5),%d0','	lsl.w #8,%d0','	adda.l %d0,%a0','	lea 8*64(%a0),%a0',
'2:	clr.b WDRAW','	moveq #15,%d7','GROW:	moveq #7,%d6','GLINE:	move.l (%a0),%d2','	cmp.l (%a3),%d2','	bne.w GCONV','	cmp.l 60(%a0),%d2','	bne.w GCONV')
for n in(8,4,12,2,6,10,14,1,3,5,7,9,11,13):p('	cmp.l %d(%%a0),%%d2'%(n*4),'	bne.w GCONV')
for n in(12,4,8):p('	cmp.l %d(%%a3),%%d2'%n,'	bne.w GCONV')
p('	| one solid colour pattern','	tst.l (%a4)','	beq.s 1f','	cmp.l 4(%a4),%d2','	beq.w GSKIP','1:	moveq #1,%d0','	move.l %d0,(%a4)','	move.l %d2,4(%a4)',
'	moveq #0,%d0','	move.w (%a0),%d0','	move.w %d0,%d1','	lsr.w #6,%d0','	and.w #0x3fc,%d0','	and.w #0xff,%d1','	add.w %d1,%d1','	add.w %d1,%d1','	sub.w #1024,%d1','	move.l (%a2,%d1.w),%d1','	or.l (%a2,%d0.w),%d1','	movep.l %d1,0(%a1)','	moveq #0,%d0','	move.w 2(%a0),%d0','	move.w %d0,%d1','	lsr.w #6,%d0','	and.w #0x3fc,%d0','	and.w #0xff,%d1','	add.w %d1,%d1','	add.w %d1,%d1','	sub.w #1024,%d1','	move.l (%a2,%d1.w),%d1','	or.l (%a2,%d0.w),%d1','	movep.l %d1,1(%a1)',
'	move.l (%a1),%d3','	move.l 4(%a1),%d4','	lea 8(%a1),%a6','	.rept 19','	move.l %d3,(%a6)+','	move.l %d4,(%a6)+','	.endr',
'GSKIP:	lea 64(%a0),%a0','	lea 16(%a3),%a3','	lea 160(%a1),%a1','	bra.w GNEXT')
p('GCONV:	clr.l (%a4)')
S=lambda g:'(%a3)+' if g<2 or g>17 else '(%a0)+'
# state M: last group not held in registers; state R: d4/d5 hold the converted last group. d3 = last source long
for g in range(20):
    p('GM%d:	move.l %s,%%d2'%(g,S(g)))
    if g:p('	cmp.l %d3,%d2','	beq.w GH%d'%g)
    p('GX%d:	move.l %%d2,%%d3'%g,'	clr.w %d2','	swap %d2','	move.w %d2,%d1','	lsr.w #6,%d2','	and.w #0x3fc,%d2','	and.w #0xff,%d1','	add.w %d1,%d1','	add.w %d1,%d1','	sub.w #1024,%d1','	move.l (%a2,%d1.w),%d1','	or.l (%a2,%d2.w),%d1','	movep.l %d1,0(%a1)',
      '	moveq #0,%d0','	move.w %d3,%d0','	move.w %d0,%d1','	lsr.w #6,%d0','	and.w #0x3fc,%d0','	and.w #0xff,%d1','	add.w %d1,%d1','	add.w %d1,%d1','	sub.w #1024,%d1','	move.l (%a2,%d1.w),%d1','	or.l (%a2,%d0.w),%d1','	movep.l %d1,1(%a1)','	addq.l #8,%a1')
p('	bra.w GNEXT')
for g in range(1,20):
    p('	bra.s GS%d'%g if 0 else '')
    p('GR%d:	move.l %s,%%d2'%(g,S(g)),'	cmp.l %d3,%d2','	bne.w GX%d'%g,'GS%d:	move.l %%d4,(%%a1)+'%g,'	move.l %d5,(%a1)+')
p('	bra.w GNEXT')
for g in range(1,20):p('GH%d:	move.l -8(%%a1),%%d4'%g,'	move.l -4(%a1),%d5','	bra.w GS%d'%g)
p('GNEXT:	addq.l #8,%a4','	lea 0x800-64(%a0),%a0','	dbra %d6,GLINE','	lea -0x3fc0(%a0),%a0','	dbra %d7,GROW')
p('	| ask the VBL to flip','	move.l BACK,PEND','	eor.w #1,CUR','	addq.l #1,FLIPS','PRESX:	movem.l (%sp)+,%d0-%d7/%a0-%a6','	rts')
src='\n'.join(o)+'\n'
src=src.replace('lea -0x3fc0(%a0),%a0','lea 64-0x4000(%a0),%a0')
open('st/video.s','w').write(src)
# tables
import os
t=['SMPTAB:'];names=['fx%d'%i for i in range(1,12)]+['sp%d'%i for i in range(1,6)];tot=0
for n in names:
    l=os.path.getsize('smp/%s.raw'%n)&~1;t.append('\t.long SM_%s\n\t.word %d'%(n,l))
km=[0x80]*128
def k(sc,cpc):km[sc]=cpc
for sc,c in {0x01:66,0x19:27,0x3b:13,0x3c:14}.items():k(sc,c)   # ESC, P, F1, F2 only: driving is on the joystick
t.append('KEYMAP: .byte '+','.join('0x%x'%v for v in km));t.append('\t.balign 2')
for n in names:t+=['SM_%s:	.incbin "../smp/%s.raw"'%(n,n),'\t.balign 2']
hw=[(1,1,1),(1,1,1),(0,2,1),(2,2,1),(0,0,1),(2,0,1),(0,1,1),(2,1,1),(2,0,1),(2,2,1),(2,2,0),(2,2,2),(2,0,0),(2,0,2),(2,1,0),(2,1,2),(0,0,1),(0,2,1),(0,2,0),(0,2,2),(0,0,0),(0,0,2),(0,1,0),(0,1,2),(1,0,1),(1,2,1),(1,2,0),(1,2,2),(1,0,0),(1,0,2),(1,1,0),(1,1,2)]
s=open('snap.bin','rb').read();pal=open('snap64.bin','rb').read()[131072:131072+16]
ste=lambda v:((v>>1)|((v&1)<<3))
for i,c in enumerate(pal):
    r,g,b=[ste((0,8,15)[x]) for x in hw[c&31]];t.insert(0,'PAL%d = 0x%x'%(i,r<<8|g<<4|b))
C=[(lambda x:[(0,8,15)[k] for k in x])(hw[c&31]) for c in pal]
C[0]=C[1]=[0,0,0]
P2=lambda v:((v>>7&1)|(v>>3&1)<<1|(v>>5&1)<<2|(v>>1&1)<<3,(v>>6&1)|(v>>2&1)<<1|(v>>4&1)<<2|(v&1)<<3)
S=lambda r,g,b:ste(r)<<8|ste(g)<<4|ste(b)
t.append('NMIX:	.dc.w '+','.join('0x%x'%S(*[(a+b+1)//2 for a,b in zip(C[P2(v)[0]],C[P2(v)[1]])]) for v in range(256)))
N=[0,14,2,3,4,5,6,7,8,9,15,12];t.append('NPAL:	.dc.w '+','.join('0x%x'%S(*C[k]) for k in N))
O=[0,1,2,3,4,5,6,7,8,9,15,12,12,13,14,15];t.append('NPALO:	.dc.w '+','.join('0x%x'%S(*C[k]) for k in O))
open('st/tables.s','w').write('\n'.join(t)+'\n')
bss=[('POOL2',65536),('OLDSSP',4),('SAVE',64),('BSS0',0),('PEND',4),('BACK',4),('SCR0',4),('SCR1',4),('RAMB',4),('NARN',28),('NARP',4),('LEVPTR',4),('FLIPS',4),('STALLS',4),('KEYP',4),('VBLC',2),('CUR',2),('SMPQ',2),('SPKT',2),('YMD',2),('YMS',6),('JOY',2),('JOYN',2),('QUIT',2),('FIRET',2),('GEARL',2),('TURBL',2),('KMAT',12),('NIBT',1024),('LINE0',1024),('LINE1',1024),('BSS1',0),('SCRBUF',32000+256),('',2048),('SSTK',0),('',1024),('USTK',4)]
q=['\t.bss','\t.balign 4'];off=0
for n,l in bss:
    if n:q.append(n+':')
    if l:q.append('\t.space %d'%l)
k=q.index('SCRBUF:');q[k:k]=open('widebss.s').read().replace('.long 0','.space 4').splitlines()
open('st/bss.s','w').write('\n'.join(q)+'\n')
