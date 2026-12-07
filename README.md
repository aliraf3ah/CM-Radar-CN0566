# Real-Time Constant-Modulus Radar on a Low-Cost X-Band Kit

**Seeing two targets where FMCW sees one.**

EE497 Graduation Project, Electrical Engineering, King Saud University (2026)

![Two boards moving closer: FMCW (left) merges them from 10 m, CM (right) keeps them apart down to 9 m](media/separation_sweep.gif)

We designed a 300-chip **constant-modulus (CM) phase code** and ran it as a real-time
phase-modulated continuous-wave (**PMCW**) radar on the Analog Devices **CN0566 Phaser** kit, a
platform built for FMCW only. We then compared it outdoors with the kit's standard **FMCW** radar
on the same hardware.

| | FMCW (Hann window) | CM / PMCW |
|---|---|---|
| Range bin | 5.56 m | 5 m |
| Width of one echo | about 8 m | one 5 m bin |
| Smallest tested separation resolved in the field | **15 m** | **9 m** |
| Frame rate on a Raspberry Pi 4, with detection, no display | 2.1 fps¹ | 1.9 fps |

Two unequal boards were placed 15, 10, 9, 8, 7, 6 and 5 m apart. CM separated them in 10 of 10
frames at 9 m and 8 of 10 frames at 10 m; FMCW merged them at both. Both radars separated them at
15 m. Separations of 11–14 m were not tested.

¹ FMCW still uses the original, slower detector; with the same fast detector it would run at about 10.8 fps (estimate). CM costs more computation because it samples six times faster.

---

## Start here

| I want to… | Go to |
|---|---|
| Understand how the radar works | [docs/how_it_works.md](docs/how_it_works.md) |
| See the hardware and how it is connected | [docs/hardware.md](docs/hardware.md) |
| See all field results | [docs/results.md](docs/results.md) |
| Run the offline processing on our field data (MATLAB) | [offline_code/](offline_code/) |
| Reproduce every number and figure (Python) | [verification/](verification/) |
| Use the raw field captures | [data/](data/) |
| Run the radar live on the kit | [radar_code/](radar_code/) |

![How the radar works](media/how_it_works.png)

## Repository layout

```
README.md            this page
docs/                how it works, hardware, results, offline-code revision notes
offline_code/        Separation_RangeDoppler.m: range–Doppler maps + CA-CFAR from the captures
verification/        Python scripts that reproduce every measured number and figure
data/                18 field captures (.mat): 9 CM, 9 FMCW
radar_code/          live radar scripts for the Raspberry Pi
media/               figures, photos and the animation above
```

## Quick start (offline, no hardware needed)

1. Download the repository (**Code → Download ZIP**) and keep the folder structure.
2. **MATLAB:** open `offline_code/`, run `Separation_RangeDoppler.m`. One window opens per
   capture; press **Play** to step through the 10 frames.
3. **Python:** `pip install numpy scipy matplotlib`, then from `verification/` run
   `python counts.py` to print the per-frame results of every separation.

## Useful links

- **CN0566 Phaser** (circuit note, schematics, user guide): [analog.com/cn0566](https://www.analog.com/en/resources/reference-designs/circuits-from-the-lab/cn0566.html)
- **ADALM-Pluto SDR**: [analog.com/adalm-pluto](https://www.analog.com/en/resources/evaluation-hardware-and-software/evaluation-boards-kits/adalm-pluto.html)
- **pyadi-iio** (Python control of the Pluto and Phaser): [documentation](https://analogdevicesinc.github.io/documentation/software/pyadi-iio/index.html)
- **Using Python with the Pluto**: [installation guide](https://analogdevicesinc.github.io/documentation/solutions/platforms/pluto/software/python_install.html)
- **ADI Phaser radar examples** (FMCW reference code): [jonkraft/PhaserRadarLabs](https://github.com/jonkraft/PhaserRadarLabs)
- **Phased Array Exploration Workshop** (ADI lab manual): [PDF](https://wiki.analog.com/_media/resources/eval/user-guides/circuits-from-the-lab/cn0566/phaser_lab_instructions_june14_2022_no_title.pdf)
- **PySDR, Hands-on with Phaser**: [pysdr.org/content/phaser](https://pysdr.org/content/phaser)

## Team

- **Ali Abdulkhalig Alghamdi**
- **Abdulaziz Khalid Al-Rouita**

Supervised by **Prof. Saleh A. Alshebeili** (King Saud University) and
**Dr. Abdulrahman Alhamed** (KAUST).

## Licence and citation

- Code (`offline_code/`, `verification/`, `radar_code/`): [MIT](LICENSE)
- Data, figures and documentation: [CC BY 4.0](LICENSE-DATA.md)

If you use this work, please cite it as described in [CITATION.cff](CITATION.cff)
(GitHub shows a **Cite this repository** button on the right).
