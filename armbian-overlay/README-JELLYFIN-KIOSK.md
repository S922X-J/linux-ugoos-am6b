# Ugoos AM6B+ Native Jellyfin Kiosk Scaffolding (Armbian Noble)

This overlay stages an opt-in, **zero-Dolby-Vision-userspace** Native Jellyfin
kiosk stack for Armbian Ubuntu 24.04 (Noble) on the Ugoos AM6B+:

- **Headless SSH first-boot safe:** `am6b-jellyfin-kiosk.service` is installed
  **disabled by default** and binds only to `tty1` (`Conflicts=getty@tty1.service`).
  `sshd` and `serial-getty@ttyAML0` are never touched.
- **Audio (PipeWire + WirePlumber + ALSA UCM2):** Uses the staged
  `UGOOS-AM6B-PLUS` UCM2 profile (`/usr/share/alsa/ucm2/Amlogic/ugoos-am6b-plus/`)
  with both WirePlumber 0.4 (`/etc/wireplumber/main.lua.d/51-am6b-ucm2.lua`) and
  0.5+ (`/etc/wireplumber/wireplumber.conf.d/51-am6b-ucm2.conf`) rules exposing
  `HDMI1` (LPCM), `HDMI2` (IEC958/8ch HBR bitstream), `SPDIF` (TOSLINK), and
  `Line` (ES8388 analog).
- **Zero-copy 10-bit Video (`mpv` + patched FFmpeg 6.1.1):** `/etc/mpv/mpv.conf`
  drives stock Ubuntu Noble `mpv` with `vo=gpu`, `gpu-context=drm`,
  `hwdec=v4l2m2m`, `drm-draw-plane=primary`, `drm-drmprime-video-plane=overlay`,
  and `audio-spdif=ac3,eac3,dts,dts-hd,truehd`.
- **Clean VT / DRM-master handoff:** `/usr/local/bin/am6b-jellyfin-launch.sh`
  runs `cage` (Wayland kiosk browser for Jellyfin Web/TV UI) + `jellyfin-mpv-shim`
  + UR-01 IR (`rc-khadas` NEC) + optional HDMI-CEC key bridge. When playback
  starts, `/usr/local/bin/am6b-mpv-drm-wrapper.sh` signals the supervisor to
  pause `cage`, acquires DRM master for zero-copy `mpv`, and restores `cage`
  on playback stop.

## Enablement Steps on Armbian Noble (AM6B+)

1. **Build and install the patched FFmpeg 6.1.1 packages** (staged in
   `/usr/local/src/am6b-ffmpeg/`):

   ```sh
   sudo bash /usr/local/src/am6b-ffmpeg/build-ffmpeg-noble.sh \
       --work-dir /var/tmp/ffmpeg-am6b \
       --install
   ```

2. **Install optional kiosk packages and create the `am6b` kiosk user:**

   ```sh
   sudo apt-get update
   sudo apt-get install -y --no-install-recommends \
       cage pipewire pipewire-alsa wireplumber libspa-0.2-modules \
       chromium cec-utils python3-pip
   sudo pip3 install --break-system-packages jellyfin-mpv-shim

   sudo useradd -m -s /bin/bash -G video,render,audio,input,tty am6b
   sudo loginctl enable-linger am6b
   ```

3. **Configure your Jellyfin server URL:**

   Edit `/etc/default/am6b-jellyfin-kiosk` and set `JELLYFIN_URL` (e.g.
   `http://10.11.0.10:8096/web/index.html#!/home.html`).

4. **Verify PipeWire + UCM2 audio profiles:**

   ```sh
   sudo -u am6b XDG_RUNTIME_DIR=/run/user/$(id -u am6b) wpctl status
   ```

   Confirm `UGOOS-AM6B-PLUS` exposes `HDMI1`, `HDMI2` (IEC958/HBR), `SPDIF`,
   and `Line`.

5. **Enable and start the kiosk service:**

   ```sh
   sudo systemctl daemon-reload
   sudo systemctl enable --now am6b-jellyfin-kiosk.service
   ```

   To disable and return to headless CLI on `tty1`:

   ```sh
   sudo systemctl disable --now am6b-jellyfin-kiosk.service
   ```
