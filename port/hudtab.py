P=lambda v:((v>>7&1)|(v>>3&1)<<1|(v>>5&1)<<2|(v>>1&1)<<3,(v>>6&1)|(v>>2&1)<<1|(v>>4&1)<<2|(v&1)<<3)
def B(a,b):
    v=0
    for p,(x,y,z,w) in((a,(7,3,5,1)),(b,(6,2,4,0))):
        v|=(p&1)<<x|(p>>1&1)<<y|(p>>2&1)<<z|(p>>3&1)<<w
    return v
assert all(B(*P(v))==v for v in range(256))
def tab(trans,cmap):
    fg=[];co=[]
    for v in range(256):
        a,b=P(v);fg.append((0 if a in trans else 0xaa)|(0 if b in trans else 0x55));co.append(B(0 if a in trans else cmap.get(a,a),0 if b in trans else cmap.get(b,b)))
    return fg,co
o=[]
def by(n,l):
    o.append(n+':')
    for i in range(0,len(l),16):o.append('	.byte '+','.join('0x%x'%x for x in l[i:i+16]))
NP={1:0,10:5,11:6,12:11,13:6,14:1,15:10}
fg,co=tab((0,1),{**NP,9:2,8:9});by('HFG0',fg);by('HCO0',co)      # dashboard digits and labels: black is see-through
fg,co=tab((2,),{10:2,5:2,4:2,15:10});by('HFG1',fg);by('HCO1',co) # message font: white is see-through
by('HCOY',[B(*(0 if p==2 else 10 if p==15 else 7 for p in P(v))) for v in range(256)])
by('HCOP',tab((),NP)[1])
def ch(c):
    c&=127
    if c>=0x41:r=c-0x41
    else:r={0x2e:26,0x2c:27,0x21:28,0x27:29,0x20:30,0x2d:40,0x30:14}.get(c,(c-0x12)&255)
    return r
by('HCHM',[min(ch(c),63) for c in range(128)])
o.append('	.balign 2');o.append('HLAD:	.dc.w '+','.join('0x%x'%((y&7)*0x800+(y>>3)*64) for y in range(192)))
# blocks: first source byte, source line, bytes, lines, sample step, target column, target line, kind(0 digits,1 message), when(0 always,1 periodic,2 message changed), spill
T=[(12,8,16,16,2,2,10,0,3,0),(30,8,4,16,2,38,10,0,3,0),(36,8,6,16,2,72,10,0,3,0),(34,32,8,16,2,70,34,0,3,0),(28,38,4,6,2,38,35,0,0,0),
 (14,26,12,8,1,6,28,0,4,0),(14,36,12,8,1,2,38,0,1,1),(16,3,10,4,1,6,5,0,1,1),(28,3,8,4,1,36,5,0,1,1),(36,3,6,4,1,72,5,0,1,1),
 (26,27,8,4,1,36,29,0,1,1),(34,27,8,4,1,70,29,0,1,1),(1,52,62,8,1,10,52,1,2,1)]
o.append('HTAB:');tot=0
for sx,sy,w,h,st,dx,dy,k,wh,sp in T:
    n=(w//2)*(4 if wh==3 else h//st);o.append('	.dc.w %d,%d,%d,%d,%d,%d,%d,%d,%d,%d'%(wh,sx,sy*2,w//2,h//st,st*2,dy*80+dx,h,k,sp));tot+=n
o.append('	.dc.w -1');o.append('HSRCN = %d'%tot)
open('st/hudtab.s','w').write('\n'.join(o)+'\n')
