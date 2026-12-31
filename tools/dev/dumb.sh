#!/bin/bash
# dumb.sh OUT [COUNT] [SEED]: what looks stupid in fights, over eight floors at once, and the sum of it (see tests/DumbRun.gd). About a minute.
cd "$(dirname "$0")/../.." || exit 2
out="${1:?a folder for the results}"; mkdir -p "$out"; n="${2:-6}"; seed="${3:-4000}"
for f in "2 6 1" "4 10 1" "7 17 2" "10 23 2" "13 29 3" "17 35 3" "22 44 4" "28 55 4"; do echo "$f"; done | xargs -P "${J:-8}" -L1 bash -c \
	'"${GODOT:-godot}" --headless --path . --script res://tests/Dumb.gd -- $1 $2 $3 '"$seed $n"' > "'"$out"'/$1.txt" 2>&1' _
python3 tools/dev/dumb.py "$out"
