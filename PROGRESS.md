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

![Wide view, before the dashboard was removed](docs/wide-view.png)

## Speed

Average over about two minutes of play with recorded input, in frames per second:

| | Stage 1 | Stage 3 | Stage 5 |
|---|---|---|---|
| CPC original (estimated from Z80 timings) | 9.2 | 8.1 | 8.9 |
| Wide view | 8.8 | 7.5 | 8.4 |
| Open sky (current) | 8.1 | 7.0 | 7.7 |

The 256-pixel version without the limiter ran at about 10.

Where the time goes now, on stage 1: game logic and drawing about half, converting the road view from CPC to STE
screen format about 30%, side strips about 10%, sky and text about 8%.

## Verification

- 28,700 frames across all five stages and the ending match the original's memory on every frame (see the README
  for what the check leaves out).
- The display build plays through stages 4 and 5, the ending and the restart.
- The finished program starts, drives and quits cleanly with an emulated joystick.

## Next

- **Draw the road and sky straight into STE bitplanes**, so they skip the screen conversion, and measure the gain
  before deciding whether to do the same for the sprites.
- Test on a real STE.
