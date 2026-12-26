import sys
from PIL import Image
a=[Image.open(f).convert('RGB') for f in sys.argv[3:]];c=int(sys.argv[2]);w=max(i.width for i in a);h=max(i.height for i in a)
o=Image.new('RGB',(w*c,h*((len(a)+c-1)//c)),(60,0,60))
for k,i in enumerate(a):o.paste(i,(k%c*w,k//c*h))
o.save(sys.argv[1]);print(o.size)
