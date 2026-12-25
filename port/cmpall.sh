# cmpall.sh "stages": pictures of the same game frames, old (cmp2.sh says which) against new
F="60 100 150 200 250 300 350 400 500 600 700 800 840 900 950 1000 1050 1080"
A=("" "1 1500 4 X=1" "1 6000 12 CHEAT=1 STAGE=2" "1 5000 13 CHEAT=1 STAGE=3" "1 6000 14 CHEAT=1 ONEHIT=1 STAGE=4 TURBO=1" "1 5000 15 CHEAT=1 ONEHIT=1 STAGE=5 TURBO=1")
for i in $1; do rm -f c_st*/v*.png; bash cmp2.sh "$F" ${A[$i]} > /dev/null; echo "stage $i: $(python3 px.py "$F")"; for d in st st_v34; do mkdir -p /tmp/cp$i/$d; rm -f /tmp/cp$i/$d/*; cp c_$d/v*.png /tmp/cp$i/$d/; done; done
