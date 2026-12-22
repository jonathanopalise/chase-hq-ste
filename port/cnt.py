import re,sys
sy={}
for l in open('sp/t.sym'):
    p=l.split()
    if len(p)==3:sy.setdefault(int(p[0],16),p[2])
want=['HCELL','HCOMP','HDIG','HBLK','HUDUP','TSETC','TSPR','TCLIP','TROW','TFADE','TGR','TGS','TLN','TLE','CAPT','PRESENT','GMASK','TTUN','TROWS','MDIRTY']
c={}
for l in open('sp/prof.txt'):
    m=re.match(r'^([0-9a-f]{8}) .*% \((\d+), (\d+),',l)
    if m and sy.get(int(m[1],16)) in want:c[sy[int(m[1],16)]]=int(m[2])
f=c['PRESENT'];print({k:round(v/f,2) for k,v in c.items()},'frames',f)
