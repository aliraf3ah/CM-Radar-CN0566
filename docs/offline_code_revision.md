# Revision of `Separation_RangeDoppler.m` — what was changed and why

EE497 — CM (PMCW) and FMCW radar on the CN0566. Revision of 27 November 2026.

This note describes the changes made to the offline script, now in
[`offline_code/Separation_RangeDoppler.m`](../offline_code/Separation_RangeDoppler.m), and their effect on the results.

---

## 1. Summary

| # | Problem in the original script | Correction | Effect on the results |
|---|---|---|---|
| 1 | Some CM frames were one range bin (5 m) out of line with the empty-scene background | New step `align_to_background` shifts every CM frame so that its leakage matches `bg_power` | Background cancels properly; 15 m near board at its true range; false detections removed |
| 2 | The CFAR ran only inside the plotted window, so its edges wrapped from 0 m to 400 m | `CFAR_REGION = 'live'` (default): same region as the live radar | Same detections at the boards; fewer edge effects |
| 3 | No easy way to check the detections frame by frame | `PRINT_SUMMARY` prints the zero-velocity detections of every frame; `PLOT_MODE = 'none'` | Results can be checked without opening figures |

**The main conclusion does not change.** CM resolves the two boards at 15, 10 and 9 m; FMCW resolves
them only at 15 m.

---

## 2. Correction 1 — CM alignment (the main fix)

### The problem
The live radar aligns each CM frame in software. It correlates the first code period with the
stored code, finds the strongest peak (the transmitter leakage) and shifts every period so that this
peak falls in range bin 0.

In this set-up, the leakage falls **exactly between two samples**, so two neighbouring range bins
carry the same power (about 106 dB each). The software then picks one of them almost at random:

| Leakage in bins | Meaning | Captures |
|---|---|---|
| (0, 1) | same position as in the empty-scene background — correct | 10 m, 9 m, 5 m, empty scene |
| (299, 0) | shifted one bin (5 m) early | 1 target, 15 m, 7 m (all frames); 8 m and 6 m (8 of 10 frames) |

In a shifted frame, every target appears 5 m too close, and the comparison with the background
`Δ = 10·log10(P / P_bg)` is made against a map whose leakage and clutter sit in other bins. This
caused:

- the near board at 15 m to appear at 20–25 m instead of 30 m;
- false detections, e.g. at 25 m and 135 m;
- a regular pattern of +10 / −5 dB in Δ every other range bin (the "leakage residue").

### The fix
A new local function, `align_to_background`, runs before the range–Doppler processing of every CM
file (option `ALIGN_TO_BG = true`):

1. For each frame, compute the zero-velocity range profile near 0 m (matched filter, averaged over
   the 1280 code periods).
2. Take the same profile from the background `bg_power`.
3. Try circular shifts of −2 … +2 samples and keep the one whose leakage profile best matches the
   background (normalised correlation).
4. Shift the raw samples of the frame by that amount. A circular shift of the input shifts the
   matched-filter output by the same number of bins, so the whole frame moves into line.

The script prints the shifts it applies, for example:

```
PMCW_2_targets_15m: frames shifted to match the background: [1 1 1 1 1 1 1 1 1 1]
```

### Effect
- Empty scene: Δ ≈ 0 ± 0.5 dB everywhere (before: ±10 dB pattern in shifted captures).
- 1 target: one detection at 45 m.
- 15 m: near board detected at 25–30 m (taped 30 m), far board at 40–45 m.
- The 10 m and 9 m captures were already aligned, so their results are unchanged.

**Recommendation for the live radar:** apply the same rule in the Python sync — when two bins have
almost equal power, choose the shift that puts the leakage in the same bins as in the background.

---

## 3. Correction 2 — CFAR region

### The problem
The original CFAR ran only on the plotted window (0–400 m, ±100 m/s), with wrap-around edges. A cell
near 0 m therefore took part of its training cells from around 400 m, and a cell at −100 m/s from
+100 m/s: unrelated regions.

### The fix
New option `CFAR_REGION`:

| Value | CFAR region |
|---|---|
| `'live'` (default) | same as the live radars: the 256 central velocity bins (±151 m/s) and, for CM, range bins 0–595 m with the last 12 range bins of the full map placed in front of 0 m (FMCW: all range bins) |
| `'display'` | previous behaviour (plotted window only) |

The detector itself is unchanged: 25 × 25 window, 9 × 9 guard (544 training cells),
P_fa = 10⁻⁴, α = 9.29. The two clean-up steps (no detections closer than 10 m; Doppler sidelobes more
than 30 dB below the strongest cell of the same range removed) are kept.

---

## 4. Correction 3 — summary output

- `PRINT_SUMMARY = true` prints, for every capture and frame, the ranges detected at zero velocity
  (0–80 m).
- `PLOT_MODE = 'none'` skips all figures, for a fast check.

---

## 5. New options at the top of the script

| Option | Default | Meaning |
|---|---|---|
| `ALIGN_TO_BG` | `true` | CM: align each frame to the background before processing |
| `CFAR_REGION` | `'live'` | `'live'` or `'display'` (see section 3) |
| `PRINT_SUMMARY` | `true` | print zero-velocity detections per frame |
| `PLOT_MODE` | `'animate'` | now also accepts `'none'` |

All other options are unchanged.

---

## 6. Results of the revised script (zero-velocity detections, all 10 frames)

| Capture | CM (PMCW) | FMCW |
|---|---|---|
| Empty scene | none | none |
| 1 target (45 m) | 45 m | 41.7–69.4 m (one block) |
| 15 m apart | 25–30 m and 40–45 m → **resolved** | 30.6 m and 47.2–69.4 m → **resolved** |
| 10 m apart | 35 m and 45 m → **resolved** (frames 3–10; frames 1–2 merge, see note) | 36.1–69.4 m → one block |
| 9 m apart | 35 m and 45 m → **resolved** (all frames) | 36.1–69.4 m → one block |
| 8 m apart | 40–45 m → one block | 36.1–69.4 m → one block |
| 7 m apart | 35–45 m → one block | 30.6–58.3 m → one block |
| 6 m apart | 40–45 m or 45 m → one target | 36.1–69.4 m → one block |
| 5 m apart | 45 m | 30.6–58.3 m → one block |

Note: each displayed frame is the average of the last four frames. Frames 1–3 average fewer frames
and are therefore noisier; frames 4–10 are the reliable ones.

**Smallest resolved separation: CM 9 m, FMCW 15 m (40 % reduction).**

---

## 7. Testing

The revised script was tested in GNU Octave with `PLOT_MODE = 'none'`; the interactive `'animate'`
viewer (Play/Pause buttons) needs MATLAB.
