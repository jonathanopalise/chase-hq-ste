# Chase H.Q. for the Atari STE

A conversion of the Amstrad CPC version of Chase H.Q. to the Atari STE. The CPC game's Z80 code is translated
to 68000 ahead of time, the busiest loops are replaced with hand-written 68000, and a native layer handles
the screen, sound and joystick.

![Stages 3, 4 and 5](docs/open-sky.png)

See [PROGRESS.md](PROGRESS.md) for what has been done, what was measured and what is next.

## What is not in this repository

The original game belongs to its publishers, so none of it is here: no game image, level data, samples,
translated game code or finished program. The scripts rebuild all of that from your own copy.

## Building

Needs Linux with `gcc`, Python 3, `binutils-m68k-linux-gnu`, `mtools` and `unzip`.

    port/import.sh Chase-HQ_Amstrad-CPC_EN.zip    # once; takes several minutes
    port/build.sh                                 # makes port/dist/CHASEHQ.PRG and CHASEHQ.ST

The zip is the one holding `CHASEHQ` and `CHASEHQ1.BIN` to `CHASEHQ7.BIN`. The import checks its results
against `port/inputs.sha256`. Controls are in [port/dist/README.TXT](port/dist/README.TXT).

## Adding artwork

Replace `port/art/sheet.png`, set each drawing's box and height in `port/art/items.py`, and run `port/build.sh`.
Colours 0 to 10 are chosen again for each stage from the drawings used on it. Colour 11 belongs to the damage meter, whose cells
all turn from green to orange to red together (`DAMAGE` in `port/mkart.py`), and 12 to 15 belong to the road.
`port/art/preview.png` shows the result. This step also needs `numpy`, `opencv-python` and Pillow.

The player's car has its own settings in `port/art/car.py`: its width on screen (one number), and which cells of the
sheet `port/art/car.png` hold which view. That sheet is not in this repository; without it the CPC's car is used.
The cars to chase and the traffic are set in `port/art/foes.py`: where each car is on the sheet `port/art/foes.png`, which stage
it is chased on, and which two are that stage's traffic. The traffic is the same cars in other paint, picked from the colours the
stage already has, or chosen by hand in `PAINT`. This sheet is not in the repository either.

Backdrops are listed in `BACK` in `port/art/items.py`: 768 pixels wide, up to 48 lines high, sky in one colour. A stage with one
gets its colours chosen for scenery, cars and backdrop together, plus `BACKX` colours that only the backdrop uses. They are not
in this repository either; without them a stage keeps the CPC's hills.
The same goes for the read-outs' glyph sheet, `port/art/hud.png`: without it they use the CPC's font.

## Sky, ground and road colours

`port/art/light.py` holds them for each stage as (seconds, colours) entries: the sky with its 16-band gradient, and
ground, road and kerbs for normal, alternative and tunnel stretches. `port/readlight.py chart.png` turns a colour chart like
`port/art/light/default.png` into entries for it.

## Speech

Put 16-bit mono WAV files named as in `SAY` in `port/mkpack.py` into `port/smp/say/`; `port/st/say.s` says which message uses
which. They are converted to 8 bits at 12.5 kHz and packed into `SPEECH.DAT`. The game loads that file if the machine has 623K
left (2 MB and up) and then speaks its messages instead of writing them. The samples are not in this repository; without them there
are only captions.

## How it fits together

| File (in `port/`) | Job |
|---|---|
| `import.sh` | Loads the game on a small emulated CPC, takes a snapshot, records its sounds, and traces it running |
| `z80an.py`, `xlat.py`, `gen.py` | Z80 decoder, program analysis and 68000 code generator |
| `ovr.py`, `hot.py` | Routines replaced by hand-written 68000, and hooks for the wider picture |
| `mkvid.py` | Generates palettes, sound tables, and the CPC-to-STE converter still used for the title and briefing screens |
| `mkart.py`, `art/` | Turns the artwork sheet into STE sprites at ten sizes and picks a palette for each stage |
| `mkcar.py` | Turns the car sheet into STE sprites at the chosen width |
| `mklight.py` | Turns `art/light.py` into tables |
| `mkhud.py` | Turns the glyph sheet `art/hud.png` into column data for the read-outs |
| `mkpack.py`, `st/unp.s`, `st/inflate.s` | Pack the program and the speech for the disk (zlib's format), and unpack them on the STE |
| `st/say.s` | Which speech sample belongs to which message |
| `st/cspr.s` | Compiled sprites, after FASTER: writes drawing code at the end of loading if there is memory |
| `joy.py` | On-screen prompts for the joystick, removal of the French texts, and the missing roof on stage 3 |
| `st/main.s` | Start-up, interrupts, joystick, sound, exit |
| `st/nat.s` | Native drawing: two-plane road, Timer B colours, blitter sprites, background, dirty rectangles |
| `st/wide.s` | Finds the objects that are only visible in the extra 32 pixels each side |
| `st/hud.s` | Score, time, speed and other read-outs, radio messages and captions, drawn from the game's own numbers |

## Testing

`trace.c` runs the original Z80 code and records a checksum of the game's memory for every frame. The test build
replays the same input in Hatari and compares each frame. No Atari ROM is needed. Each input line is a name, input
script, number of polls, random seed and settings:

    cd port
    echo "a 1 900 4 X=1" | ./nmany.sh                               # exactness check
    ./shot.sh out1 1 900 4 "700 1500" X=1                           # screenshots at those VBLs (needs Pillow)
    ./fps.sh st 1 1500 4 X=1                                        # frame rate

    ./saytest.sh 3 5000 4 5000 STAGE=1                              # what is spoken when, and is it in the sound output

The exactness check covers everything the game keeps in memory except the picture itself, which the STE now draws
its own way. `cmpv.sh` puts the same game frames from two builds side by side for checking by eye.

## Credits

The Z80 emulator (`z80.c`, `z80.h`) is by superzazu; see `port/LICENSE-z80-emulator.txt`.
