#!/bin/bash
# shot.sh plan.txt outdir [WxH]. Without a screen it uses xvfb-run, where that exists.
P="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; mkdir -p "$2"; O="$(cd "$2" && pwd)"
cd "${G:-$(cd "$(dirname "$0")/../.." && pwd)}" || exit 2; S=${3:-1280x720}; X=""
[ -z "$DISPLAY$WAYLAND_DISPLAY" ] && command -v xvfb-run >/dev/null && X="xvfb-run -a -s '-screen 0 ${S}x24'"
eval "$X" perl -e "'alarm shift; exec @ARGV'" "${T:-110}" "'${GODOT:-godot}'" --path . --resolution "$S" --audio-driver Dummy --script res://tests/Drive.gd -- "'$P'" "'$O'" 2>&1 | grep -vE '^$|\[0m$|cclusion|^Vulkan|^Godot Engine'
