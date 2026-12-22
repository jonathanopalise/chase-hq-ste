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

## How it fits together

| File (in `port/`) | Job |
|---|---|
| `import.sh` | Loads the game on a small emulated CPC, takes a snapshot, records its sounds, and traces it running |
| `z80an.py`, `xlat.py`, `gen.py` | Z80 decoder, program analysis and 68000 code generator |
| `ovr.py`, `hot.py` | Routines replaced by hand-written 68000, and hooks for the wider picture |
| `mkvid.py` | Generates the CPC-to-STE screen converter, palette and sound tables |
| `hudtab.py` | Layout and colours of the on-screen read-outs |
| `joy.py` | On-screen prompts for the joystick, and the missing roof on stage 3 |
| `st/main.s` | Start-up, interrupts, joystick, sound, exit |
| `st/wide.s` | The extra 32 pixels each side of the road |
| `st/hud.s` | The sky above the road, and the text drawn over it |

## Testing

`trace.c` runs the original Z80 code and records a checksum of the game's memory for every frame. The test build
replays the same input in Hatari and compares each frame. No Atari ROM is needed. Each input line is a name, input
script, number of polls, random seed and settings:

    cd port
    echo "a 1 900 4 X=1" | ./wmany.sh                               # exactness check
    ./shot.sh out1 1 900 4 "700 1500" X=1                           # screenshots at those VBLs (needs Pillow)
    ./fps.sh st 1 1500 4 X=1                                        # frame rate

The exactness check leaves out the caption drawing and the new roof, and the small touch-ups the wide view makes
inside the original picture area.

## Credits

The Z80 emulator (`z80.c`, `z80.h`) is by superzazu; see `port/LICENSE-z80-emulator.txt`.
