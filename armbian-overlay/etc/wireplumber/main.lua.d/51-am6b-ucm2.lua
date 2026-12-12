-- WirePlumber 0.4 (Ubuntu 24.04 Noble) ALSA UCM2 & IEC958/HBR passthrough
-- rule for Ugoos AM6B+ (axg-sound-card / UGOOS-AM6B-PLUS).
-- Works with /usr/share/alsa/ucm2/Amlogic/ugoos-am6b-plus/{ugoos-am6b-plus,HiFi}.conf:
--   HDMI1 (hw:0,0) : multi-channel LPCM
--   HDMI2 (hw:0,1) : IEC958 / 8-channel HBR bitstream passthrough
--   SPDIF (hw:0,1) : optical TOSLINK S/PDIF
--   Line  (hw:0,2) : ES8388 3.5 mm analog line out

table.insert(alsa_monitor.rules, {
  matches = {
    {
      { "device.name", "matches", "alsa_card.*" },
      { "alsa.card_name", "matches", "*UGOOS*AM6B*" },
    },
    {
      { "device.name", "matches", "alsa_card.*" },
      { "alsa.long_card_name", "matches", "*UGOOS-AM6B-PLUS*" },
    },
  },
  apply_properties = {
    ["api.alsa.use-ucm"] = true,
    ["device.profile-set"] = "default.conf",
  },
})

table.insert(alsa_monitor.rules, {
  matches = {
    {
      { "node.name", "matches", "alsa_output.*UGOOS*AM6B*" },
    },
    {
      { "node.name", "matches", "alsa_output.*axg-sound-card*" },
    },
  },
  apply_properties = {
    ["iec958.codecs"] = "[ \"pcm\", \"ac3\", \"eac3\", \"dts\", \"dtshd\", \"truehd\" ]",
    ["audio.allowed-rates"] = "[ 32000, 44100, 48000, 88200, 96000, 176400, 192000 ]",
  },
})
