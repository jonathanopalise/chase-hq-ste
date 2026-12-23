"""Sky, ground and road colours over the course of a stage. Rebuild with build.sh after a change.

Every list holds (seconds into the stage, colours) entries, up to 8 of them; the last one stays until the stage ends.
  sky       17 colours: the plain sky at the top, then the 16 bands of 4 lines from the top one down to the horizon
  ground    2 colours: dark stripe, light stripe
  tarmac    2 colours: the road beside the dark ground stripe, the road beside the light one
  kerb      2 colours: the red blocks, the white blocks (the lane markings are always white)
  alt_*     the same for the alternative stretches (flag $C1 in the road data)
  tunnel_*  the same inside tunnels
readlight.py turns a picture like art/light/default.png into 'sky', 'ground' and 'tarmac' entries.

DEFAULT holds for all stages; put anything that differs for a stage in STAGE[number].
Special values: 'cpc' = the CPC's own colours for that stage, 'same' = whatever the normal stretch has."""
DEFAULT={
    'sky': [
        ( 0.0, '0073e7 0075e9 007bef 0081f5 0486f7 108cf7 1c92f7 2796f7 399cf7 4ba2f7 56a9f7 60b3f7 65b7f7 6fc1f7 77caf7 86d6f7 8cd6f7'),
        ( 8.0, '0073d6 0475d8 107bde 1c81e4 2386e9 298cef 2f92f5 3796f7 4a9cf7 5ca2f7 63a9f7 63b3f7 67b7f7 7bc1f7 88caf7 96d6f7 9cd6f7'),
        (16.0, '2173c6 2375c8 297bce 2f81d4 3386d8 398cde 3f92e4 4696e9 529cef 5ea2f5 67a9f7 71b3f7 75b7f7 7fc1f7 88caf7 96d6f7 9cd6f7'),
        (24.0, '3173b5 3375b7 397bbd 3f81c3 4486c8 4a8cce 5092d4 5696d8 629cde 6ea2e4 73a9e7 73b3e7 77b7e7 8bc1e7 9ccae7 b5d6e9 b5d6ef'),
        (32.0, '4273a5 4475a7 4a7bad 5081b3 5486b7 5a8cbd 6092c3 6796c8 739cce 7fa2d4 84a9da 84b3e4 86b7e7 90c1e7 9ccae7 b5d8e7 b5dee7'),
        (40.0, '527394 547596 5a7b9c 6081a2 6586a7 6b8cad 7192b3 7796b7 839cbd 8fa2c3 94a9ca 94b3d4 96b7d6 a0c1d6 adcada c6d8e7 c6dee7'),
        (48.0, '637384 657586 6b7b8c 718192 758696 7b8c9c 8192a2 8696a7 8c9cad 92a2b3 98a9b9 a2b3c3 a7b7c8 b1c1d2 b9cad6 c8d8d8 cedede'),
        (56.0, '737373 757575 7b7b7b 818181 868686 8c8c8c 929292 969696 9c9c9c a2a2a2 a9a9a9 b3b3b3 b7b7b7 c1c1c1 cacaca d8d8d8 dedede'),
    ],
    'ground': [
        ( 0.0, '398c39 5aad42'),
        ( 8.0, '5a7b5a 5aad42'),
        (16.0, '5a735a 5a9c42'),     # hidden in the chart: estimated
        (24.0, '5a6b5a 5a8c4a'),
        (32.0, '4a6b4a 5a8c39'),
        (40.0, '4a5a4a 5a7b39'),
        (48.0, '4a5a4a 4a7b39'),
        (56.0, '4a5a4a 4a6b39'),
    ],
    'tarmac': [
        ( 0.0, '949494 848484'),
        ( 8.0, '94948c 84847b'),
        (16.0, '94948c 84847b'),
        (24.0, '7b7b6b 84847b'),
        (32.0, '6b6b6b 7b7b7b'),
        (40.0, '6b6b5a 7b7b6b'),
        (48.0, '5a5a5a 6b6b6b'),
        (56.0, '5a4a4a 6b6b5a'),
    ],
    'kerb': [                        # stand-ins until the real ones arrive
        ( 0.0, '630a00 ffffff'),
        ( 8.0, '630a00 ffffff'),
        (16.0, '630a00 eeeeee'),
        (24.0, '550a00 eeeeee'),
        (32.0, '550a00 dddddd'),
        (40.0, '550a00 dddddd'),
        (48.0, '440a00 cccccc'),
        (56.0, '440a00 cccccc'),
    ],
    'alt_ground': 'cpc',
    'alt_tarmac': 'same',
    'alt_kerb': 'same',
    'tunnel_ground': 'cpc',
    'tunnel_tarmac': 'cpc',
    'tunnel_kerb': 'same',
}
STAGE={
    1: {},
    2: {},
    3: {},
    4: {},
    5: {},
}
