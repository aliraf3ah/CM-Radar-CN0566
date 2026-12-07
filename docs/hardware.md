# Hardware

![CN0566 Phaser](../media/cn0566_photo.jpg)

| Part | Role | Link |
|---|---|---|
| Analog Devices **CN0566 Phaser** (EVAL-CN0566-RPIZ) | X-band front end: ADF4159 PLL + HMC735 VCO (LO), 8-element receive array, 2 × ADAR1000 beamformers, LNAs, transmit amplifier | [Circuit note and design files](https://www.analog.com/en/resources/reference-designs/circuits-from-the-lab/cn0566.html) |
| **ADALM-Pluto** SDR | Transmits the code or tone at a 2.1 GHz IF; records two receive channels | [Product page](https://www.analog.com/en/resources/evaluation-hardware-and-software/evaluation-boards-kits/adalm-pluto.html) |
| **Raspberry Pi 4** | Controls the Pluto and the CN0566; runs the whole radar chain live | — |
| Horn antenna | Transmit antenna | — |

Total kit cost: about $2,900 (CN0566 kit with Pluto and Raspberry Pi, plus antenna and cables).

## Connections

Raspberry Pi —USB 2.0→ Pluto —2.1 GHz IF→ CN0566 → horn (TX) / 8-element array (RX).
The CN0566 sits on the Pi's header; the Pi configures the PLL and beamformers over SPI.

## Settings used in the field test

| Parameter | FMCW | CM (PMCW) |
|---|---|---|
| Carrier | 9.9 GHz | 9.9 GHz |
| Sweep / chip rate | 30 MHz in 50 µs | 30 Mchip/s |
| Sampling rate | 5 MS/s | 30 MS/s |
| One repetition | 50 µs chirp (225 samples used) | 300-chip code, 10 µs |
| Repetitions per frame | 256 | 1280 |
| Frame (CPI) | 12.8 ms | 12.8 ms |
| Range bin | 5.56 m | 5 m |
| Velocity bin | 1.18 m/s | 1.18 m/s |
| Range window | Hann | none |
| Doppler window | Hann | Hann |
| Detector | 2-D CA-CFAR, α = 9.29 | 2-D CA-CFAR, α = 9.29 |
| RX / TX gain | 40 dB / 0 dB | 40 dB / 0 dB |

## Further reading

- [Phased Array Exploration Workshop (ADI lab manual, PDF)](https://wiki.analog.com/_media/resources/eval/user-guides/circuits-from-the-lab/cn0566/phaser_lab_instructions_june14_2022_no_title.pdf)
- [ADI Phaser radar examples](https://github.com/jonkraft/PhaserRadarLabs)
- [PySDR: Hands-on with Phaser](https://pysdr.org/content/phaser)
- [pyadi-iio documentation](https://analogdevicesinc.github.io/documentation/software/pyadi-iio/index.html)
