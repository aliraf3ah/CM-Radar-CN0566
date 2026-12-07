# Verification scripts (Python)

These scripts reproduce, from the raw captures, every measured number and figure in our final
report. They implement the same processing as the MATLAB script in
[`offline_code/`](../offline_code): CM alignment to the background, range compression, Hann Doppler FFT,
4-frame averaging, change relative to the background map (clipped -5...30 dB), 2-D CA-CFAR
(25x25 window, 9x9 guard, alpha = 9.29) on the live-radar region, and the two clean-up steps.

## Setup
Python 3 with numpy, scipy and matplotlib:

    pip install numpy scipy matplotlib
    cd verification
    python counts.py

The scripts read the captures from [`../data`](../data) (or from the folder in the environment
variable `EE497_DATA`). Figures go to `out/`.

## Scripts
| Script | Produces |
|---|---|
| `verify.py` | core processing (range-Doppler maps, CA-CFAR) |
| `run4.py` | `realign()`: shifts each CM frame so its leakage matches the background |
| `gen.py` | `offline()`: full chain with the live-radar CFAR region and clean-up |
| `counts.py` | per-frame pass counts of both resolution tests and dip ranges (results table of the report) |
| `check2.py` | cropped vs full-map CFAR agreement (1 232 010 identical decisions) and the empty-scene counts on 10-400 m, +-100 m/s (13 351 / 11 830 cells), noise statistics of the empty scene |
| `rect.py` | FMCW with a rectangular range window (no board detected in any capture) |
| `acf_field.py` | autocorrelation of the transmitted code (PSL -48.8 dB) |
| `figs.py` | CM range-Doppler maps and CM zero-velocity profile figure of the report |
| `figs_fmcw.py` | FMCW range-Doppler maps and FMCW zero-velocity profile figure of the report |
| `sweep_new.py` | range–velocity maps at 10–7 m, both radars |
