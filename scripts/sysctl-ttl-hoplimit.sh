#!/bin/sh
set -eu

# dotdrop runs this whenever an install changes something, so it must be a no-op
# (and must not ask for sudo) once the file is in place.
conf=/etc/sysctl.d/99-ttl-hoplimit.conf
want='net.ipv4.ip_default_ttl = 65
net.ipv6.conf.all.hop_limit = 65
net.ipv6.conf.default.hop_limit = 65'

if [ "$(cat "$conf" 2>/dev/null)" = "$want" ]; then
    exit 0
fi

echo "installing $conf (sudo)"
printf '%s\n' "$want" | sudo tee "$conf" >/dev/null

# load just this file now (optional)
sudo sysctl -p "$conf"
