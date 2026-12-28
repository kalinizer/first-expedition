#!/bin/bash
# shot.sh plan.txt outdir [WxH]
cd ${G:-$(cd "$(dirname "$0")/../.." && pwd)}; S=${3:-1280x720}
timeout ${T:-110} xvfb-run -a -s "-screen 0 ${S}x24" godot --path . --resolution $S --audio-driver Dummy --script res://tests/Drive.gd -- $1 $2 2>&1 | grep -vE '^$|\[0m$|cclusion|^Vulkan|^Godot Engine'
