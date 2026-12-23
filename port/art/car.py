"""The player's car. Change WIDTH and rebuild with build.sh: everything else follows from it."""
WIDTH=50            # width on screen, in pixels, of the car seen straight from behind (78 = as drawn; the CPC's is 46)
DETAIL=0.8          # size of the hand and the roof light, 1 = as drawn; they get lost if they shrink as much as the car
SHEET='car.png'
CELL=(132,144)      # the sheet is a grid of numbered cells, 14 to a row
FIRST,PER_ROW=472,14
# numbers on the sheet:   straight, slight turn, full turn (nose to the left; the game gets mirrored copies)
LEVEL   =(516,510,522)
UPHILL  =(536,554,565)
DOWNHILL=(476,474,487)
SHADOW  =(594,592,596)
HAND    =(517,518,519)          # putting the light on the roof
LIGHT   =520
WAVE    =605                    # arm out of the driver's window when the target has been stopped
KEEP=('333','776')              # its two main greys, kept in every stage's palette so that it looks the same everywhere
