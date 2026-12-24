# reads the sprites logged by splog back from the built program: planes used, constant planes, empty share
import sys,re,numpy as np
from collections import Counter
from PIL import Image
def spr(a,w,h):
    g=(w+15)//16;A=np.frombuffer(b[a:a+g*10*h],'>u2').reshape(h,g,5)
    bit=lambda k:np.unpackbits(A[:,:,k].astype('>u2').view(np.uint8).reshape(h,-1),axis=1)[:,:g*16]
    return 1-bit(0),sum(bit(1+k)<<k for k in range(4))
if __name__=="__main__":
    b=open(sys.argv[1]+"/r3000.bin","rb").read()
    ims=[]
    for a,w,h in((0x3c8a4,83,170),(0x40c44,57,118),(0x4435e,17,34)):
        m,c=spr(a,w,h);print('%x'%a,w,h,'solid %.2f'%m[:,:w].mean(),'colours',Counter(c[m>0].tolist()).most_common())
        g=(w+15)//16;ww=m.reshape(h,g,16).any(2);print('  words with anything %.2f'%ww.mean(),'by row span %.2f'%np.mean([(np.nonzero(r)[0].max()-np.nonzero(r)[0].min()+1)/g if r.any() else 0 for r in ww]))
        print(''.join(str(int(r.sum())) for r in ww))
        ims.append((m*(c+1)))
    o=np.zeros((175,300),np.uint8);x=0
    for i in ims:o[:i.shape[0],x:x+i.shape[1]]=i*15;x+=i.shape[1]+8
    Image.fromarray(o).resize((900,525),0).save('/tmp/v.png')
