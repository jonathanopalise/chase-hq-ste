# Progress

All results come from the Hatari emulator set up as a 1 MB STE. **Nothing has been run on a real STE or with a
real TOS ROM yet.** The program start-up was tested against a small stand-in for TOS.

## Done (22 December 2026)

1. **First working conversion.** All five stages and the ending. Speech and effects play as DMA samples in the
   background; on the CPC the game stops while they play. All levels stay in memory.
2. **Speed limiter removed.** Early builds held the game to CPC pace. Game speed follows the frame rate, as on the
   CPC, so a faster frame rate means a faster game.
3. **Joystick only.** Tap fire for gears (also starts the game), hold fire for turbo. The first two builds never
   enabled the joystick properly; that was fixed here.
4. **Wide view.** The road is drawn across 320 pixels instead of 256, using the game's own positions, so there is
   more to see rather than a stretched picture.
5. **Open sky.** The dashboard is gone. The sky fills the top of the screen, with score, time, speed, gear,
   distance, messages and captions drawn over it. Buildings, trees and the helicopter are no longer cut off. The
   biggest tower on stage 3 needed a new roof, because the original's pointer leads to junk data.

6. **Native drawing.** The road view no longer goes through CPC screen format.
   - The ground and road use bitplanes 0 and 1 (colours 12 to 15). Timer B changes those four colours down the
     screen to make the stripes. Colour 0 never changes, so the border stays black.
   - Objects are drawn by the blitter: a mask pass and a colour pass per plane, up to 8 passes.
   - Each screen buffer keeps a list of dirty rectangles. Over the ground, only planes 2 and 3 are wiped.
   - The hills are a 768-pixel-wide scrolling bitmap.
   - Sprites and background are converted from the CPC's as placeholders until the new art is ready.

7. **New roadside artwork, first draft.** Fifteen of the seventeen roadside items and the three road obstacles come from
   `port/art/sheet.png`. Each is stored at ten sizes, and each stage has its own palette, worked out from the sheet at
   build time. The tunnel lamp and overhead gantry are still the CPC's, as are the cars and background.

8. **Changing light.** A 16-band sky gradient rises from the horizon, and the sky, ground, road and kerb colours move through
   eight sets during the first minute of a stage. It costs about 4 to 6% of the speed: stages 1 to 5 now run at 8.9,
   8.6, 8.5, 8.7 and 8.1 in the test above.

![Ground, road and kerb colours over stage 1](docs/ground.png)

9. **Native player's car.** Three turning angles on three slopes, shadow, roof light and the hand that puts it there.
   The car is stored once and turned into each stage's palette, both ways round, when the stage starts, so nothing is
   mirrored while driving. Its width is a single setting. Smoke, sparks and debris are still the CPC's.

![Stages 1, 3, 4 and 5 with the new artwork](docs/new-scenery.png)

![Wide view, before the dashboard was removed](docs/wide-view.png)

## Speed

Average over about two minutes of play with recorded input, in frames per second:

| | Stage 1 | Stage 3 | Stage 5 |
|---|---|---|---|
| CPC original (estimated from Z80 timings) | 9.2 | 8.1 | 8.9 |
| Wide view | 8.8 | 7.5 | 8.4 |
| Open sky | 8.1 | 7.0 | 7.7 |
| Native drawing | 8.8 | 7.4 | 8.4 |

The new artwork is one sprite per object instead of several pieces. On a shorter test (about 50 seconds of play per
stage) stages 1 to 5 run at 9.4, 8.9, 8.7, 9.2 and 8.4. The flicker fixes below cost about 5% of the speed.

The 256-pixel version without the limiter ran at about 10.

On stage 1 the largest single cost is now the sprite blits, at about a fifth of each frame.

At a fork the original routine still filled in the CPC's picture of the split road, which nobody saw. With that gone, and
both branches drawn by the same routine as the ordinary road, forks went from about 4.5 to 6.8 frames a second. Stages 1 to 5
now run at 9.2, 8.9, 8.6, 8.9 and 8.4 in the shorter test.

## Verification

- 28,700 frames across all five stages and the ending match the original's game state on every frame (the
  picture itself is not part of the comparison).
- The display build plays through stages 4 and 5, the ending and the restart.
- The finished program starts, drives and quits cleanly with an emulated joystick.
- `flick.sh` records the emulator's real output frame by frame. It found two faults that memory dumps had hidden: the
  old screen was reused one frame too early, and up to 38% of frames had a stripe edge coloured late. After the fixes,
  about 23,000 frames on the title screen and all five stages show neither.
- The program needs about 802K of free memory. The CPC's memory is moved into place over its own starting copy, and the
  gaps its 64K alignment leaves hold the second screen and converted sprites. `ltest.sh` checks nine load positions. It has not been tried on a 1 MB machine with a real TOS.

## Damage meter

Redrawn natively from a supplied design: 16 x 85 pixels, 8 pixels from the left, 20 cells for the 20 hits the target takes. The
cells share one reserved colour: green up to 6 hits, orange from 7, red from 14. That leaves the scenery one colour fewer per stage.

## Read-outs

Redrawn natively to a supplied layout and glyph sheet. Until now the game's own dashboard was still drawn into hidden CPC
memory, and its digits were lifted out of that picture. Now `st/hud.s` reads the numbers themselves and only touches the
characters that change; the hidden dashboard, the faces on the radio and the static between them are gone. The glyphs' yellow, red
and orange cost no palette entries: they use the road's colours 12 to 14, which are free above the horizon. At the bottom,
"STAGE" is red because Timer B changes the damage meter's colour below the meter.

The CPC game has no high score. This one keeps the best score until the program ends.

On the short test stages 1 to 5 went from 9.2, 8.9, 8.6, 8.9 and 8.4 to 10.3, 9.7, 9.0, 9.9 and 9.0 frames a second, and the
program needs 690K instead of 725K.

## Backdrops

Stage 1 has a drawn backdrop of 768 x 48 pixels; the other stages still have the CPC's hills. The game stops drawing its 24 lines
of hills once a crest hides them, so a taller backdrop takes its place from the horizon instead (`NBGTL` in `st/nat.s`). It has
three colours to itself: 12 to 14 are yellow, red and orange for the read-outs down to line 47, the backdrop's own from line 48,
and the road's below the horizon. Stage 1 went from 10.3 to 9.9 frames a second on the short test. The program needs 723K.

## Other cars

The five cars to chase are drawn from a supplied sheet, matched to the stages by what the briefings call them. The traffic (two kinds a
stage) is the same cars repainted: the light and shade of the paint is carried over to three colours the stage's palette already has,
so traffic costs no colours. The game's own smoke, flames and arrow still go on top of the car being chased. The program needs 810K.

## Where the time goes

Measured with the emulator's profiler over 100 seconds of driving on each stage, before the change to the mid-screen colours described
below. One picture took about 98 ms: drawing the road 25%, sprites 22%, mid-screen colour changes 15%, working out the road's shape 12%,
the HUD 7%, wiping the last picture 7%, tunnels 3%, backdrop 2%, waiting for the display 2%, game logic 2%, controls and sound under 1% each.

The mid-screen colour changes now take about 5%. The Timer B interrupt no longer waits for the end of a line: it copies one ready-made entry
of the list (all six colours that ever change) and leaves. The price is that a change can come part of the way along its line when the
blitter has the bus: about two lines in each displayed frame, never by a whole line (`late2.py` measures this from `flick.sh`'s
recording). The list is quicker to make too: the CPC's ground patterns mostly alternate between two, and those lines are now skipped.
On stages 1 to 5 that took test runs from 10.9, 10.7, 8.8, 10.4 and 10.6 to 11.8, 11.7, 9.3, 11.6 and 11.5 frames a second
(other stretches of road than the figures below, so not to be compared with those).

The road's lines are no longer put together by the CPU. At start-up `NMKRL` draws one line for each width from 17 to 296 pixels: the
surface, and the kerbs with 0, 1, 2 or 3 lane markings at equal distances (41K with its table). In the game the width of each line picks
one, and the blitter shifts both planes into place in one go. A log of 600,000 road lines from all stages showed that this covers
about 99% of them; forks and lanes on the move still go through the old code. Markings may sit one or two pixels from where the CPC's numbers
put them. Test runs on stages 1 to 5 went from 11.4, 11.7, 9.3, 11.5 and 11.5 to 12.4, 12.7, 9.7, 12.4 and 12.5 frames a second.
The blitter now being busy more often, colour changes that land part of the way along a line went from about two to between two and three
in each displayed frame.

If there are 33K to spare after the speech has been loaded, a third screen means that drawing never has to wait for the display (that wait
was 3 to 4% of the time). Each screen has its own lists of what to wipe, which read-outs changed and which colours it needs. Test runs on
stages 1 to 5 go from 12.4, 12.7, 9.7, 12.4 and 12.5 to 12.9, 13.2, 9.9, 12.9 and 12.9 frames a second.
Working out the road's shape is now done by rewritten routines instead of the CPC's translated ones: bends (5146), edges (51d9), hills (528f)
and the loop that goes up the road line by line (49f2, `NSEG` in nat.s), which does a whole stretch at a time. The places of the lane
markings are only worked out for the lines that need them, that is where lanes come and go, at forks and at unusual widths (`LANES` and
`LROWS` in lib.s); everywhere else the ready-made lines have them already. The numbers are the CPC's own: the exactness check passes on
all five stages with every lane place computed (`LFULL`), and again with junk in the ones that are left out (`POISON`). The new line loop
was also run beside the old one on all five stages (about 120,000 stretches of road): same pixels, same colours, same state afterwards.
Stage 1 went from 665,000 to 610,000 processor cycles a picture. Test runs on stages 1 to 5 went from 12.9, 13.2, 9.9, 12.9 and 12.9 to
14.4, 14.6, 11.0, 14.2 and 14.4 frames a second with three screens. With two, stage 1 went from 12.4 to 13.5 and stage 3 from 9.7 to 10.4.

Stage 3 was the slowest because of what stands beside its road: tower blocks, and a row of gantries. What helped:

- Sprites are cut into rectangles when the artwork is built (`bands.py`). Solid ones are copied, one blitter pass a plane; only the rest
  is cut out and laid over (`NBANDS`). Tower blocks take about half the time; most other things gain little.
- The gantries' legs are stacks of small CPC tiles. They were drawn a tile at a time, and are now one sprite, tiled in advance (`TALL`).
- Gantry bars and tunnel walls are filled as rectangles by the blitter, not line by line by the CPU (`NHR`).
- The scan for things beside the road (23bd) goes straight to the next segment that has any, and the table of edges by segment (2c18) was
  rewritten. In tunnels the CPC's own drawing, which nobody sees, is skipped.

Test runs on stages 1 to 5 went from 14.4, 14.6, 11.0, 14.2 and 14.4 to 15.7, 15.6, 13.2, 15.0 and 15.5 frames a second with three
screens. With two, stage 1 went from 13.5 to 14.7 and stage 3 from 10.4 to 12.4. The program needs 824K, 13K more than before.

## Compiled sprites (2 MB and up)

After Jonathan Thomas's FASTER (le-mans-minigame, `src/sprite_spans.php`). There, PHP writes the code when the game is built; here `cspr.s`
does it on the STE at the end of loading. For each silhouette and each of the 16 places in a word it writes 68000 code that puts the shape
into the blitter's end masks, so that every line is a plain 0203 copy, all four planes in one go, with nothing to cut out first. As in
FASTER, lines are sorted by words, FXSR and NFSR. Different here:

- All 16 places instead of the 8 even ones, as things move by single pixels.
- The code depends on the silhouette only, so stages share it: 502 pictures have 220 silhouettes.
- Every picture gets a copy of its colours in the order the blitter reads them: line by line from the first word used to the last, plane
  by plane. With FXSR and NFSR set as needed it reads the same words at all 16 places, so its source address is right for the next line
  by itself. The screen address needs 152 added, straight in the blitter's register (only the lower half is written: copies are placed so
  that they cross no 64K border, and so are the screens if there is memory). A line costs three instructions, and its masks if they change.
- Lines are not looped but written out, one blit a line: long blits that hold the bus would delay the mid-screen colour changes.
- 63% of all lines have the shape of the line above them. Those are worked out once.
- All-black pictures (shadows) are drawn without reading anything.
- What fits is what is made, the player's car first and then small things before large ones. All of it takes 1454K, which 4 MB has room
  for; 2 MB (with speech) has about 550K. Sprites that are partly off the screen or behind a crest, or have no code, are drawn as before
  (`NBANDS`).

Cycles a picture for drawing on stage 4, calls included: about 90,000 without, 60,000 with the first version, 45,000 now. 21,000 of that
is the blitter moving data. Frames a second between the same two points of the test runs, with three screens:

| Stage | without | first version | now | now, 2 MB |
|---|---|---|---|---|
| 1 | 15.4 | 16.1 | 16.6 | 16.3 |
| 2 | 15.3 | 16.1 | 16.6 | |
| 3 | 12.9 | 13.3 | 13.7 | 13.4 |
| 4 | 15.1 | 16.0 | 16.6 | 16.1 |
| 5 | 15.4 | 16.1 | 16.7 | |

Writing the code takes 11 seconds for all of it (16 with the first version), 5 on 2 MB. `cscheck.py` runs all routines on all pictures,
8448 cases, through a model of the blitter and compares the results.

Looked into and left out: masks kept in registers (no gain, they change too often), runs of lines plane by plane (0.2 to 0.4%, and long
blits), making the code only when it is first needed (about one new routine a picture; at 20,000 to 30,000 cycles each that eats up the gain
the first time round).

## Wiping, and holding the bus

The sprites of the picture before are now wiped by one tight loop in `NBEGIN` (it was a general routine with several hundred cycles of
set-up a rectangle). In the sky, planes 0 and 2 of all columns are four bytes apart, and so are 1 and 3, so that two blits do instead of four.
Blits of up to some 320 cycles hold the bus; longer ones share it as before. Measured both ways: the loop that restarts a sharing blitter
gives it nearly all of the bus already, so cutting long blits into slices that hold it gains nothing. Slices of 400 cycles were too long:
now and then a colour change was lost, and the ground had the wrong colour for one refresh.

Stages 1 to 5, frames a second between the same two points of the test runs:

| | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| 4 MB, before | 16.6 | 16.6 | 13.7 | 16.6 | 16.7 |
| 4 MB, now | 16.9 | 16.9 | 14.0 | 16.9 | 17.0 |
| three screens, no compiled sprites, now | 15.7 | 15.5 | 13.1 | 15.3 | 15.6 |
| two screens, before | 14.5 | | 12.3 | | |
| two screens, now | 14.7 | | 12.5 | | |

Looked into and left out: a loop for the road's ready-made lines that stays in supervisor mode (no gain), and leaving the skyline alone while
it stands still (only 22 to 36% of pictures, and it has to be repaired where sprites were). What is left is mostly data being moved.

### Road variables

The road is about 20 stretches a picture, and each cost some 1,500 cycles besides its lines: setting up colours, edges and markings from bytes
of the CPC's program, and leaving the CPC's variables as they were. Now
- the settings are kept in two records, one for each stripe colour. The translated code marks them invalid wherever it writes one of
  the 13 bytes they are made from (`road_writes` in `hot.py`), so they are made again for a third of the stretches only
- the CPC screen address of the last line comes from a table, and what goes on from stretch to stretch is carried, not worked out again
- the variables sit behind the state block, within short reach of a6
- the way from one stretch to the next is written directly for the 68000 (`4b68` and `4bff` in `hot.py`)

| | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| 4 MB, before | 16.9 | 16.9 | 14.0 | 16.9 | 17.0 |
| 4 MB, now | 17.1 | 17.1 | 14.2 | 17.3 | 17.3 |
| three screens, no compiled sprites, now | 15.9 | 15.7 | 13.3 | 15.6 | 15.9 |
| two screens, now | 14.8 | | 12.6 | | |

Checks: `chk.sh` runs the old routine (`nsegold.s`) beside the new one and compares registers, variables, line colours and pixels (300,000
stretches, all the same); `exact.sh` compares finished pictures with those of an older build, bit for bit, at the moment they are handed over.

The HUD took 12% before its update path was rewritten: changes now go on a short list for each screen, and digits are stored by rows, ready to write.
On the short test stages 1 to 5 went from 9.9, 9.7, 9.0, 9.9 and 9.0 to 10.7, 10.4, 9.2, 10.5 and 9.6 frames a second.
Changed digits now go to the screen by blitter: the HUD's copy in memory has sky colour in its gaps, so a 16-pixel group is one
0203 blit for all four planes. That gives another 0.05 to 0.1 frames a second. In tunnels (black background) the CPU still does it.

## Speech and packing

On machines with 2 MB or more the radio messages are spoken by 29 supplied samples (49.7 s, 623K at 12.5 kHz). The game's own message
player still decides what is said and which message may cut another off; it just waits for the sample instead of typing text.
The CPC's five speech clips are gone, so setting off now has a caption (or a sample) as on the 64K CPC.
The program packs from 562K to 185K and the speech from 623K to 310K, so both fit on one 720K floppy. Unpacking takes 9.3 and
13.5 seconds on the emulated 8 MHz machine.

The French texts, the language keys on the title screen and the code choosing between the two are gone.

The exactness check had not been building since the HUD rewrite (a missing variable), and its script did not make that clear.
Both are fixed, and all five stages pass again.

### Backdrop moves by single pixels

In a bend the original waits 1 to 4 pictures and then moves its hills by one byte (4 pixels) or two. The STE's backdrop followed those steps. It
now has its own place in thirds of a pixel, moved at `3e46` (`hot.py`) in every picture by its share of the same speed: 1, 1 1/3, 2, 4 or 8 pixels
a picture. The game's own counter is as before. `bgtrace.sh` compares both, and measures the movement in the finished pictures.

### Screens within one 64K piece

Compiled sprites change only the lower half of the blitter's screen address, so no screen may cross a 64K border. This used to be tested for
every sprite, as moving a screen at the start could fail. The screens are now placed before the sprites are compiled (`CSSCR` in
`cspr.s`): the one beside the CPC's memory never crosses a border, the other two move to the end of the free memory if they do (at most 95,998 bytes
of the 100,000 needed at least; without 60,000 left nothing is compiled). The test is gone. Memory is only taken if a screen moves: with
2 MB there is now code for 159 instead of 146 silhouettes in the test build.

### Tune until the chase begins

A tune for the sound chip (`music/stage1.ym`, not in the repository) starts with every stage at "setting off" (`035f`) and ends when the target
is sighted (`3c5c`). It repeats, waits while the game keeps the chip silent, and goes on afterwards. The engine keeps channel C to itself, as before.
The tune has three voices, so `mkmus.py` fits it to A and B: bass, kick and melody as written, snares and toms in place of the bass for up to 4 (toms 7)
frames, or in place of the melody where that only holds a fading note, cymbals as noise with the bass. The quiet chords are left out. The chip
has one noise pitch: skids have precedence. Player: `mus.s`, 50 Hz in the VBL, about 5K with the data and 0.1 frames a second.

`psg.sh` records every write to the chip in a drive, `psgcheck.py` compares it with the tune and with the engine of an older build, `psgwav.c`
makes it audible.

### Tune for the pursuit

`music/pursuit.ym` (not in the repository) takes over when the target is sighted and ends when both cars have stopped after the arrest (`10f8`),
so that the bonus is counted without it. It goes through `mkmus.py` like the first one; where its melody rests, the third voice is heard
there. 10K more memory. The logic check leaves the tunes' data out (`NOMUS`): there is no room for it.

### The radio: 320 x 240 with both borders open, from disk

First version, a still picture. At the start of a stage (`04f3`) the game loads `RADIO.DAT` (5.7K; made by `mkradio.py` from `art/radio.png`,
which is not in the repository) and shows it instead of the CPC's briefing. That goes on underneath, so its length and its end are as before.
If the file cannot be read, the CPC's briefing is shown.

- **Memory** (`radio.s`): only about 1K of code. The 79K from `NBG` to `RLEND` (backdrop, list of converted sprites, ready-made road lines) are
  borrowed and made again afterwards: 44K screen, the packed file at the end, 4K stack for TOS.
- **Loading**: the interrupts and MFP go back to TOS (`TOSON`), then the game's again (`HWON`). The joystick is followed through TOS's `joyvec` meanwhile;
  `etv_critic` answers without a box. The drive's light is put out by the VBL once the motor has stopped. About 3 seconds from a real-speed floppy.
- **Top border**: the VBL lets a waiting HBL pass, counts 33 of them with `stop`, then 60 Hz from cycle 456 of line 33 to cycle 12 of line 34.
- **Bottom border**: Timer B two lines early, then waits for the end of line 262's pixels; 60 Hz from cycle 456 to cycle 12 of line 263.
- Keyboard and joystick interrupts are off for the last lines of the frame and the two before line 33. No blitter while the radio is on.
- 276 lines are on display; the picture begins at the 10th, so its middle is that of a normal screen.

Tests: `radt2.sh` + `radck.sh` (every frame's switches in the emulator's trace), `radpic.sh` (picture and borrowed memory).
`realtos/live.sh` runs the disk image under EmuTOS with emulated floppy timing and real key presses, on 1 or 4 MB, also without the file or
the disk. EmuTOS has to be built with an m68k-elf gcc (Ubuntu's m68k-linux one miscompiles it). Not yet run on a real STE.

## Next

- Replace the remaining placeholders (gantry, tunnel lamp, smoke and flames, helicopter, backgrounds of stages 2 to 5) with new STE artwork.
- Reduce the cost of wiping the last picture's sprites, and of the sprites themselves.
- Test on a real STE.
