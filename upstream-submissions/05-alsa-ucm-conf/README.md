# Upstream Submission Kit — `alsa-ucm-conf` (`UGOOS-AM6B-PLUS`)

Target repository: `https://github.com/alsa-project/alsa-ucm-conf` (PR) or
`alsa-devel@alsa-project.org` (Cc: `Jaroslav Kysela <perex@perex.cz>`).

## Included Files (Upstream Layout)

- `ucm2/Amlogic/ugoos-am6b-plus/ugoos-am6b-plus.conf` (`Syntax 4`, `BSD-3-Clause`)
- `ucm2/Amlogic/ugoos-am6b-plus/HiFi.conf` (`Syntax 4`, `BSD-3-Clause`)
- `ucm2/conf.d/axg-sound-card/UGOOS-AM6B-PLUS.conf` -> symlink `../../Amlogic/ugoos-am6b-plus/ugoos-am6b-plus.conf`

## Hardware Routing & Verified Mixer Controls

Verified directly against `amixer -c 0 controls` and `amixer -c 0 contents` on
Ugoos AM6B+ running mainline Linux `v7.2.11` (`DRIVER=axg-sound-card`,
card ID `UGOOSAM6BPLUS`, long name `UGOOS-AM6B-PLUS`):

- **`HDMI1` (`hw:${CardId},0`, `FRDDR_A` -> `TDMOUT_C` -> `TOHDMITX I2S C`):**
  HDMI LPCM (up to 8ch; conflicts with `HDMI2`).
- **`HDMI2` (`hw:${CardId},1`, `FRDDR_B` -> `SPDIFOUT_B` -> `TOHDMITX SPDIF B`):**
  HDMI IEC958 / 8ch 192 kHz HBR passthrough (AC-3/E-AC-3/DTS/TrueHD/DTS-HD MA;
  conflicts with `HDMI1` and `SPDIF`).
- **`SPDIF` (`hw:${CardId},1`, `FRDDR_B` -> `SPDIFOUT_A`):**
  Optical TOSLINK (conflicts with `HDMI2`).
- **`Line` (`hw:${CardId},2`, `FRDDR_C` -> `TDMOUT_B` -> Everest `ES8388`):**
  3.5 mm analog line out (`PlaybackMixerElem "PCM"`); `BootSequence` raises
  ES8388 out of `-96 dB` / `-30 dB` hardware reset mute (`PCM Volume = 192,192`,
  `Output 1/2 Playback Volume = 30,30`). Independent of HDMI/TOSLINK.

## Pre-Submission Test Commands on AM6B+ (Armbian Noble)

```sh
sudo apt-get install -y alsa-ucm-conf pipewire wireplumber
sudo cp -a ucm2/. /usr/share/alsa/ucm2/
alsaucm -c hw:0 reload
alsaucm -c hw:0 list _verbs
alsaucm -c hw:0 set _verb HiFi list _devices
alsaucm -c hw:0 set _verb HiFi set _enadev Line
amixer -c 0 sget PCM; amixer -c 0 sget 'Output 1'; amixer -c 0 sget 'Output 2'
```
