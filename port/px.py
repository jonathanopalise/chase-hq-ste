import sys,os,numpy as np
from PIL import Image
I=lambda d,f:np.array(Image.open('c_%s/v%d.png'%(d,f)).convert('RGB')).astype(int)
o=[]
for f in map(int,sys.argv[1].split()):
    if not(os.path.exists('c_st/v%d.png'%f) and os.path.exists('c_st_v34/v%d.png'%f)):o.append('%d:missing'%f);continue
    m=abs(I('st_v34',f)-I('st',f)).max(2)>17;r=np.where(m.any(1))[0];o.append('%d:%d%s'%(f,m.sum(),' rows %d-%d'%(r[0],r[-1]) if len(r) else ''))
print(' | '.join(o))
