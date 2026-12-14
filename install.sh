#!/bin/bash
# Install Xiaomi Pad 6 (pipa) speaker protection for the current user. No root needed.
set -euo pipefail
cd "$(dirname "$0")"
install -Dm644 wireplumber/60-pipa-speaker-protect.conf ~/.config/wireplumber/wireplumber.conf.d/60-pipa-speaker-protect.conf
install -Dm644 systemd/pipa-amp-ceiling.service ~/.config/systemd/user/pipa-amp-ceiling.service
systemctl --user daemon-reload
systemctl --user enable --now pipa-amp-ceiling.service
systemctl --user restart wireplumber
echo "Installed: use the 'Speaker (Protected)' output (the raw speaker is hidden)."
