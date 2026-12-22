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

![Wide view, before the dashboard was removed](docs/wide-view.png)

## Speed

Average over about two minutes of play with recorded input, in frames per second:

| | Stage 1 | Stage 3 | Stage 5 |
|---|---|---|---|
| CPC original (estimated from Z80 timings) | 9.2 | 8.1 | 8.9 |
| Wide view | 8.8 | 7.5 | 8.4 |
| Open sky | 8.1 | 7.0 | 7.7 |
| Native drawing (current) | 8.8 | 7.4 | 8.4 |

The 256-pixel version without the limiter ran at about 10.

On stage 1 the largest single cost is now the sprite blits, at about a fifth of each frame.

## Verification

- 28,700 frames across all five stages and the ending match the original's game state on every frame (the
  picture itself is not part of the comparison).
- The display build plays through stages 4 and 5, the ending and the restart.
- The finished program starts, drives and quits cleanly with an emulated joystick.
- In 900 screens of emulator output, 0.5% of the stripe colour changes landed late.
- The program needs about 860K of free memory. It has not been tried on a 1 MB machine with a real TOS.

## Next

- Replace the placeholder sprites and background with new STE artwork.
- Reduce the cost of the sprite blits.
- Test on a real STE.
