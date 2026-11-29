#!/bin/bash
# Point the player's ALSA output at PipeWire through the Pulse plugin.
# The PipeWire ALSA plugin crashes this player, so it is not used.
# If the Pulse plugin crashes the player too, the headphone output is
# restored and the player is started again.

set -u
export DEBIAN_FRONTEND=noninteractive

restore() {
  rm -f /etc/alsa/conf.d/99-djusb-pulse.conf
  systemctl reset-failed djusb.service || true
  systemctl start djusb.service || true
}

systemctl stop djusb.service

apt-get update
apt-get install -y alsa-utils libasound2-plugins

loginctl enable-linger admin || true
usermod -aG bluetooth admin || true
systemctl restart user@1000.service || systemctl start user@1000.service || true
sleep 2
sudo -u admin XDG_RUNTIME_DIR=/run/user/1000 systemctl --user start pipewire.service wireplumber.service pipewire-pulse.service || true

if ! sudo -u admin XDG_RUNTIME_DIR=/run/user/1000 timeout 5 aplay -D pulse -d 1 -f S16_LE -r 44100 -c 2 -t raw /dev/zero; then
  echo "The Pulse output did not open. The player stays on the headphone output."
  restore
  exit 1
fi

mkdir -p /etc/alsa/conf.d /etc/systemd/system/djusb.service.d
cat > /etc/alsa/conf.d/99-djusb-pulse.conf <<'EOF'
pcm.!default {
    type pulse
}
ctl.!default {
    type pulse
}
EOF
cat > /etc/systemd/system/djusb.service.d/runtime.conf <<'EOF'
[Service]
Environment=XDG_RUNTIME_DIR=/run/user/1000
EOF
systemctl daemon-reload
systemctl reset-failed djusb.service || true
systemctl start djusb.service
sleep 5

if ! systemctl is-active --quiet djusb.service; then
  echo "The player did not stay up. Restoring the headphone output."
  systemctl stop djusb.service || true
  restore
  exit 1
fi

echo "The player is up and audio goes through PipeWire. Connect the speaker, then play a track."
