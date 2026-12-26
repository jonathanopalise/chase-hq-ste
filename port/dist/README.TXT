CHASE H.Q. - Amstrad CPC version, recompiled for the Atari STE
==============================================================

Needs:  Atari STE, 1 MB RAM (852K free), colour/TV display (50 Hz).
        With 2 MB or more the radio messages are spoken.

Running it
  CHASEHQ.PRG   copy to a hard disk or floppy and double-click it
  SPEECH.DAT    the speech; keep it next to CHASEHQ.PRG
  RADIO.DAT     the radio before each stage; keep it there too, and leave the
                disk in the drive. Without it the CPC's briefing is shown
  CHASEHQ.ST    720K floppy image; starts by itself from the AUTO folder

Controls (joystick in port 1, the normal joystick port)
  Up / Down     accelerate / brake
  Left / Right  steer
  Tap fire      change gear; also starts the game and skips the briefing
  Hold fire     turbo (after about a third of a second; one per hold)

Keyboard (not needed for driving)
  P             pause (tap fire, then let go of everything, to resume)
  ESC           end the current game
  F10           quit to the desktop

Differences from the CPC
  - The picture fills the whole 320 x 200 screen; the CPC shows 256 x 192.
    The dashboard is gone: the sky reaches the top, and the high score,
    score, time, distance, speed, radio messages and captions are drawn
    over it. The faces on the radio are gone, and the gear is not shown.
    Tall buildings, trees and the helicopter are no longer cut off.
  - The biggest tower block on stage 3 has a new roof. The original has no
    picture for it, because the dashboard always covered it.
  - The picture is now drawn by STE code: the road uses two bitplanes, with
    its stripes made by Timer B colour changes, and the blitter draws the
    objects. The roadside scenery and all the cars are new;
    gantry, tunnel lamps, smoke, helicopter and the backgrounds of
    stages 2 to 5 are still the CPC's, as stand-ins.
  - Stage 1 has a new city skyline instead of the CPC's hills.
  - The damage meter is new: one cell per hit, and the whole strip turns
    from green to orange to red.
  - The sky is a gradient, and the colours of sky, ground and road change
    during the first minute of each stage.
  - There is no speed limiter. Game speed follows the frame rate, which
    averages about 13 to 16 frames a second depending on the stage.
    With 33K more memory a third screen makes it a little faster.
  - With 2 MB or more, memory that is left over is filled with ready-made
    code for drawing the sprites, which makes the game about 4 to 10 percent
    faster. Writing it takes up to 11 seconds after loading ("Preparing
    sprites..."); with 4 MB there is room for all of it.
  - All levels are in memory, so there is no loading between stages.
  - Crash and turbo effects play as DMA samples in the background; on the
    CPC the game froze while they played. The CPC's own speech is gone.
  - With 2 MB or more the radio messages during the game are spoken instead
    of written. On 1 MB, or without SPEECH.DAT, they are captions.
  - English only: the French texts are gone.
  - Both files are packed. After loading, unpacking takes about 9 seconds
    for the game and 13 for the speech.
  - Driving is on the joystick only, so the key redefinition screen is gone.
