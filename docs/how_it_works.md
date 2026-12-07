# How the radar works

The same hardware runs two radars. Only the transmitted waveform and its range processing differ.

![Block diagram and the two modes](../media/how_it_works.png)

## Common to both

- **Transmit:** the Pluto SDR makes the signal at a 2.1 GHz intermediate frequency. The CN0566
  mixes it with a 12 GHz local oscillator (LO), giving **9.9 GHz**, sent from a horn antenna.
- **Receive:** an 8-element patch array picks up the echoes. Low-noise amplifiers and two ADAR1000
  beamformers set each element's gain and phase and combine them. The same 12 GHz LO brings the
  echo back to 2.1 GHz, and the Pluto digitises it.
- **Processing:** a Raspberry Pi 4 forms the range–Doppler map, compares it with an empty-scene
  map and runs a 2-D CA-CFAR detector.

## FMCW (the kit's standard mode)

- The Pluto sends a plain 100 kHz tone; the PLL sweeps the LO by 30 MHz in 50 µs, so the
  transmitted signal is a chirp.
- The echo is mixed with the chirp itself (dechirping). Each target becomes a **beat tone**:
  the farther the target, the higher the beat frequency.
- 256 chirps × 50 µs = 12.8 ms per frame, sampled at 5 MS/s. A hardware trigger starts each
  capture at the start of the ramp.
- A **Hann window** and an FFT turn beat frequency into range. The window is needed against the
  strong transmitter leakage, but it widens every echo to about 8 m.

## CM / PMCW (this project)

- The Pluto plays a **300-chip constant-modulus code** at 30 MS/s, repeated without gaps from its
  cyclic transmit buffer. The LO stays fixed.
- The echo is the code, delayed by the round trip. A **matched filter** (correlation with the
  stored code) turns the delay into range: one chip = 5 m.
- 1280 code periods × 10 µs = 12.8 ms per frame, the same as FMCW.
- No hardware trigger exists at a fixed LO, so the capture starts anywhere in the code. The strong
  **transmitter leakage** (range ≈ 0 m) is used as the timing reference: the Pi finds it and shifts
  the data so the leakage sits in range bin 0.
- The code has very low sidelobes, so **no range window is needed** and each echo stays within one
  5 m bin.

## Designing the code

We choose the 300 phases φₙ of the code x(n) = e^{jφₙ} to minimise the total sidelobe energy of
its periodic autocorrelation,

    minimise  ISL = Σ_{k=1}^{N−1} |r(k)|²   subject to  |x(n)| = 1,

where r(k) is the matched-filter output k bins away from a target. Every chip keeps amplitude 1,
so the transmitter runs at full power. The algorithm repeats two steps 200 times:

1. **Remove the sidelobes:** subtract the part of the code that resembles its own shifted copies.
2. **Back to the unit circle:** turn each chip part of the way (μ = 0.4) toward the result,
   keeping its amplitude at 1.

The peak sidelobe falls from about −17 dB (random start) to −51.6 dB. The code transmitted in the
field has a peak sidelobe of −48.8 dB.

## Processing chain

| Step | CM (PMCW) | FMCW |
|---|---|---|
| 1. Capture | 1280 × 300 samples at 30 MS/s | 256 × 250 samples at 5 MS/s |
| 2. Align | software sync on the leakage | hardware trigger; drop 25 settling samples |
| 3. Range | matched filter (FFT), no window | Hann window, 225-point FFT |
| 4. Doppler | Hann window, FFT over 1280 periods | Hann window, FFT over 256 chirps |
| 5. Background | change from a 20-frame empty-scene map, 4-frame average | same |
| 6. Detection | 2-D CA-CFAR, 25 × 25 window, 9 × 9 guard, α = 9.29 | same |

### Fast detection on the Pi

The CA-CFAR needs, for every cell, the mean of 544 training cells. Adding them cell by cell took
2.8 s per CM frame. Using running sums (a summed-area table: any rectangle sum in 4 look-ups) on
the displayed region brings this to 11 ms with identical decisions. The FMCW radar still uses the
original loop (about 0.4 s).

### Known issue: leakage between two samples

In our set-up the leakage falls between two range samples, so the live sync can pick either one
and some frames end up one bin (5 m) out of line with the background. The offline script fixes
this by shifting each CM frame to match the background (`align_to_background`); see
[offline_code_revision.md](offline_code_revision.md).
