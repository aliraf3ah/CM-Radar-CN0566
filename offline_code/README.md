# Offline processing (MATLAB)

`Separation_RangeDoppler.m` turns the field captures in [`../data`](../data) into range–Doppler maps with CA-CFAR detection, exactly as in the report.

## Quick start

1. Keep the folder structure as it is (the script finds the data through relative paths).
2. Open MATLAB, set the current folder to `offline_code/`.
3. Run `Separation_RangeDoppler.m`.
4. One window opens per capture. Press **Play** to step through the 10 frames, or drag the slider.
   The title of every window is the capture name.

Requirements: MATLAB R2019b or later with the Signal Processing Toolbox (for `hann`/`hamming`).
The script needs no other files: the CFAR and the colour map are included as local functions.

---

## How it works

`Separation_RangeDoppler.m` processes every capture listed at the top of the script.
The waveform is recognised automatically (`tx_code` → PMCW, `signal_freq` → FMCW). For each frame:

0. **Alignment check (PMCW)** — the leakage lies between two samples, so the live software sync
   sometimes put it one range bin early. Each PMCW frame is shifted (−2…+2 samples) so its leakage
   sits in the same bins as in `bg_power`; the shifts applied are printed (`ALIGN_TO_BG`).
1. **Range compression** — PMCW: matched filter with the stored code (FFT); FMCW: Hann window and
   225-point FFT of each chirp.
2. **Doppler FFT** — Hann window across the 1280 code periods or 256 chirps, FFT.
3. **Background comparison** — power averaged over the last 4 frames, compared with the saved
   empty scene: Δ = 10·log10(P / bg_power), clipped to −5…30 dB.
4. **CA-CFAR** — on the linear ratio 10^(Δ/10), on the same region as the live radars
   (`CFAR_REGION = 'live'`): the 256 central velocity bins (±151 m/s) and, for PMCW, range bins
   0–595 m with the last 12 bins placed in front of 0 m; guard 4 and training 8 cells on each side,
   P_fa = 10⁻⁴ (threshold factor 9.29, i.e. 9.7 dB). `'display'` restores the old behaviour (CFAR
   only inside the plotted window, edges wrapping between 0 and 400 m).
5. **Clean-up** — detections closer than 10 m (transmitter leakage) and cells more than 30 dB below
   the strongest cell at the same range (Doppler sidelobes) are removed.
6. **Display** — cells that do not pass CFAR are blanked, so only detections keep their colour.

The full chain, including the hardware side and the online (live) branch, is described in
[`docs/how_it_works.md`](../docs/how_it_works.md).

### Main options (top of the script)

| Option | Default | Effect |
|---|---|---|
| `PLOT_MODE` | `'animate'` | `'animate'`: Play/Pause per capture; `'frames'`: all 10 frames in a grid; `'average'`: one map from the average of all frames |
| `BG_SOURCE` | `'file'` | `'file'`: compare with the saved empty scene; `'none'`: plain RD map, log10(power) |
| `BG_MODE` | `'ratio_db'` | `'ratio_db'`: change in dB (as the radar); `'subtract'`: power − background |
| `CFAR_ON` | `true` | `false` shows the change map without detection |
| `CFAR_PFA`, `CFAR_GUARD_*`, `CFAR_TRAIN_*` | 1e-4, 4, 8 | detector settings |
| `CFAR_MIN_RANGE`, `CFAR_SIDELOBE_DB` | 10 m, 30 dB | clean-up steps (`Inf` disables the sidelobe step) |
| `CFAR_REGION` | `'live'` | `'live'`: CFAR on the live radars' region; `'display'`: inside the plotted window only |
| `ALIGN_TO_BG` | `true` | PMCW: shift each frame so its leakage matches `bg_power` |
| `PRINT_SUMMARY` | `true` | print the zero-velocity detections of every frame |
| `PLOT_MODE = 'none'` | | no figures (use with `PRINT_SUMMARY`) |
| `range_max_m`, `vel_min_mps`, `vel_max_mps` | 400, −100, 100 | displayed region |
| `FMCW_RANGE_WINDOW` | `'hann'` | `'none'` shows FMCW without the range window (the background is then rebuilt from `FMCW_empty_scene`) |
| `MTI_FILTER` | `false` | only used when `BG_SOURCE = 'none'` |

To process only some captures, delete or comment out (`%`) lines in the `files` list.

---

## How to read the results

- A stationary target appears as a bright cell at its range and **0 m/s**.
- The empty-scene captures should show no detections (the background comparison removes the
  leakage and fixed clutter).
- Two boards count as **resolved** when CFAR gives two separate detections, one per board.
- PMCW responses stay within about one 5 m bin; FMCW responses are wider (about 8 m at −3 dB)
  because of the Hann range window.


What changed in the revised script (CM alignment to the background, CFAR region): [docs/offline_code_revision.md](../docs/offline_code_revision.md).
