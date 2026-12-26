#!/bin/bash
# build.sh: makes dist/CHASEHQ.PRG and dist/CHASEHQ.ST (run import.sh once first)
# new artwork: replace art/sheet.png, say what is where in art/items.py, then run this. Needs numpy, OpenCV and Pillow.
set -e
cd "$(dirname "$0")"
python3 mkart.py; python3 mkhud.py; python3 mkvid.py; python3 mklight.py; python3 mkmus.py; python3 joy.py > /dev/null; cp widebss.s st/
python3 build.py | tail -1
(cd st; python3 mkp.py main.s CHASEHQ.PRG 2>&1 | grep text)
mkdir -p dist; python3 mkpack.py st/CHASEHQ.PRG dist; rm -f dist/RADIO.DAT; python3 mkradio.py dist/RADIO.DAT; cd dist; sed 's/$/\r/' README.TXT > /tmp/README.$$
rm -f CHASEHQ.ST; mformat -C -f 720 -i CHASEHQ.ST ::; mmd -i CHASEHQ.ST ::/AUTO
mcopy -i CHASEHQ.ST CHASEHQ.PRG ::/AUTO/; [ ! -f SPEECH.DAT ] || mcopy -i CHASEHQ.ST SPEECH.DAT ::/; [ ! -f RADIO.DAT ] || mcopy -i CHASEHQ.ST RADIO.DAT ::/; mcopy -i CHASEHQ.ST /tmp/README.$$ ::/README.TXT; rm /tmp/README.$$
ls -l CHASEHQ.PRG CHASEHQ.ST
