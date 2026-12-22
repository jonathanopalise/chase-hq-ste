import sys
from PIL import Image
out,cols=sys.argv[1],int(sys.argv[2]);im=[Image.open(x) for x in sys.argv[3:]]
w=max(i.size[0] for i in im);h=max(i.size[1] for i in im)
o=Image.new('RGB',(cols*(w+6),((len(im)+cols-1)//cols)*(h+6)),(90,0,90))
for k,i in enumerate(im):o.paste(i,((k%cols)*(w+6),(k//cols)*(h+6)))
o.save(out)
