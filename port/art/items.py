# Which drawing on sheet.png is which item. Boxes are x0,y0,x1,y1; transparent = the colour of the bottom right pixel.
# height: STE pixels when the CPC's own item is at its "nearest size". Add or move entries here when the sheet changes.
# thin: keep solid colours when scaling (poles, rails). mirror: also make a left-right flipped copy.
SHEET='sheet.png'
ITEMS={
 # name        box                   height  notes
 'post':     dict(box=(330,430,370,562), h=38, thin=True),
 'tree':     dict(box=(150,8,286,268),   h=98),
 'bush':     dict(box=(0,4,132,112),     h=48),
 'pole':     dict(box=(436,288,508,546), h=99),
 'left':     dict(box=(168,426,304,562), h=44),
 'right':    dict(box=(8,426,146,562),   h=44),
 'pillar':   dict(box=(300,2,432,266),   h=98),
 'palm':     dict(box=(436,8,560,262),   h=84),
 'fern':     dict(box=(6,328,140,414),   h=26),
 'dlamp':    dict(box=(522,288,624,546), h=93, thin=True),
 'rock':     dict(box=(6,120,138,206),   h=32),
 'cactus':   dict(box=(10,218,60,306),   h=42),
 'barrier':  dict(box=(290,290,424,376), h=22, thin=True),
 'shrub':    dict(box=(146,282,196,346), h=18),
 'box':      dict(box=(208,284,266,338), h=20),
 'tower':    dict(special='tower',       h=150),
 'lamp':     dict(special='lamp',        h=92, thin=True, mirror=True),   # the arm points at the road on both sides
}
# item number on roadside-items.png -> drawing. Numbers not listed keep the CPC graphics.
USE={2:'post',3:'tree',4:'bush',5:'lamp',6:'pole',7:'left',8:'right',9:'pillar',10:'palm',11:'fern',12:'dlamp',14:'tower',15:'pillar',16:'rock',17:'cactus',
 'A':'barrier','B':'shrub','C':'box'}
# where the game keeps each item: (stage, type in its table) or, for things in the road, (stage, address)
WHERE={2:[(1,3),(2,3),(3,3),(4,3),(5,3)],3:[(1,4)],4:[(1,5)],5:[(1,6),(5,5)],6:[(1,7),(3,5),(3,6),(5,7)],7:[(1,8),(4,8)],8:[(1,9),(4,9)],9:[(2,4),(5,6)],
 10:[(2,5)],11:[(2,6)],12:[(2,7),(4,7)],14:[(3,4)],15:[(4,4),(4,5)],16:[(4,6)],17:[(5,4)]}
ROAD={'A':[(s,0x56a1) for s in (1,2,3,4,5)],'B':[(1,0x6ded),(3,0x7666)],'C':[(4,0x7450)]}
# backdrops: stage -> picture, 768 pixels wide and up to 48 lines high; SKYC in it is see-through. BACKX = colours it has to
# itself, besides the stage's shared ones (up to 4: 12 to 15, which the road and the read-outs do not need there).
# A stage without one, or whose picture is missing, keeps the CPC's hills
BACK={1:'backdrop1.png'}
SKYC=(148,214,247)
BACKX=3
