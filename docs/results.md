# Field results

![Test site](../media/site_front.jpg)

**Set-up.** Outdoors on a straight road. Far board: lexan, about 100 × 150 cm, fixed at 45 m.
Near board: steel, about 80 × 120 cm, placed 15, 10, 9, 8, 7, 6 and 5 m in front of it. Both
radars recorded at every position (10 frames each), plus an empty scene and the far board alone.

**Resolution tests.** A separation passes when (1) the CFAR gives two separate detections, one per
board, and (2) the zero-velocity profile has a separate peak at each board with a dip of at least
3 dB between them.

![Boards 9 m apart](../media/result_9m.png)

| Separation | Near board | CM: frames passing (CFAR, profile) | CM dip | FMCW: frames passing (CFAR, profile) |
|---|---|---|---|---|
| 15 m | 30 m | 10, 10 | 17.4–17.6 dB | 10, 10 |
| 10 m | 35 m | 8, 10 | 11.7 dB | 0, 0 |
| 9 m | 36 m | 10, 10 | ≥ 13.0 dB | 0, 0 |
| 8 m | 37 m | 0, 0 | – | 0, 0 |
| 7 m | 38 m | 0, 0 | – | 0, 0 |
| 6 m | 39 m | 0, 0 | – | 0, 0 |
| 5 m | 40 m | 0, 0 | – | 0, 0 |

At 10 m, CM frames 1–2 average fewer than four frames: their profiles pass, but the CFAR also
detects the cell between the boards.

**Smallest tested separation that passed:** 9 m for CM, 15 m for FMCW. Separations of 11–14 m were
not tested. The simulation predicted about 8 m and 15 m.

![Simulated profiles at 15, 10 and 8 m](../media/simulated_profiles.png)

## Other checks

- **Empty scene:** over 10–400 m and ±100 m/s, CM gave no detection in any of the 10 frames; FMCW
  gave 2 cells in frame 1 only (an average of a single frame).
- **Single board at 45 m:** CM reports one detection, one cell tall, at 45 m. FMCW reports a block
  from about 42 to 69 m around an echo peak at 46.7 m.
- **FMCW without the Hann window:** the range sidelobes of the transmitter leakage hide the boards,
  and no board is detected in any capture. The Hann-windowed FMCW is the practical baseline.
- **Fast vs original CFAR:** identical decisions in all 1,232,010 cells tested.

## Real-time performance (Raspberry Pi 4, no display)

| | Frame rate |
|---|---|
| CM with detection | 1.89 fps (0.30 fps before the CFAR speed-up) |
| FMCW with detection | 2.08 fps (original CFAR) |
| CM detection step | 2.8 s → 11 ms |

## Limitations

- One capture of 10 frames per separation; 11–14 m not tested.
- The 9.9 GHz carrier is just below the 10.0–10.5 GHz band specified for the CN0566 array (same for
  both radars).
- The occupied RF bandwidth of the CM signal was not measured; FMCW processes 27 MHz of its 30 MHz
  sweep.
- The comparison is between two complete configurations; it does not isolate the benefit of the
  optimised code over a conventional periodic code such as a Chu sequence.
