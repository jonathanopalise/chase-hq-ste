# the cars you chase and the traffic. SHEET holds one picture of each, from behind, on a flat background
FOES='foes.png'
# where each one is on the sheet, and its width on screen in the units of the player's car (WIDTH in car.py)
# body = its paint, from which the traffic's recoloured versions are made; keep = boxes (within the picture) never repainted
CARS={
 'blue':   dict(box=(16,28,111,86),  w=50, body=[(66,115,247),(66,49,165),(66,49,132),(99,66,247),(115,181,247)]),
 'pickup': dict(box=(126,18,223,93), w=52, body=[(214,66,66),(115,0,0),(181,33,33),(247,82,82),(247,165,165)]),
 'white':  dict(box=(243,26,339,86), w=50, body=[(181,181,181),(231,231,231),(247,247,247),(198,198,198),(115,115,115)], keep=[(37,27,58,36)]),
 'porsche':dict(box=(358,25,446,88), w=47, body=[(198,198,198),(165,165,165),(165,165,148),(247,247,247),(231,231,231),(148,148,148)], keep=[(34,48,54,57)]),
 'gold':   dict(box=(469,39,565,87), w=50, body=[(247,231,115),(165,132,99),(231,181,33),(132,99,49),(99,82,49)]),
}
# stage -> the car to chase (as the briefings describe them), then the two kinds of traffic
STAGES={1:('white','pickup','blue'),2:('gold','white','pickup'),3:('porsche','gold','white'),4:('blue','porsche','pickup'),5:('pickup','blue','porsche')}
# where the game keeps them: chased, traffic, traffic
FOEAT={1:(0x6366,0x632a,0x6348),2:(0x63de,0x641a,0x63fc),3:(0x63c9,0x6405,0x63e7),4:(0x62e9,0x6325,0x6307),5:(0x63bf,0x63fb,0x63dd)}
# paint for the traffic. The program picks what stands out best from each stage's colours. To choose for it, give (stage, 1 or 2)
# three colours from dark to light; the nearest ones the stage has are used
PAINT={(1,2):('c11','c11','ddc'),(2,2):('333','584','ba8'),(5,1):('882','ee4','fff'),(5,2):('776','ba8','fff')}
