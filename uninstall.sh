#!/bin/bash
# Remove pipa speaker protection: raw speaker output back, amps at full gain.
set -euo pipefail
systemctl --user disable --now pipa-amp-ceiling.service 2>/dev/null || true
rm -f ~/.config/systemd/user/pipa-amp-ceiling.service \
      ~/.config/wireplumber/wireplumber.conf.d/60-pipa-speaker-protect.conf
systemctl --user daemon-reload
for c in 0 1 2 3; do amixer -c X6 -q cset name="PCM Playback Volume-ch$c" 0 || true; done
systemctl --user restart wireplumber
echo "Removed: raw speaker output is back, amps at full gain."
