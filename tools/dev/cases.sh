#!/bin/bash
# cases.sh [-j N] [case...]: runs cases of the suite side by side, each with a home of its own. No names: all of them.
# Uses $GODOT, or `godot` from the PATH. Logs in .godot/cases/. Exit code 0 only when every case passed.
cd "$(dirname "$0")/../.." || exit 2
export GODOT="${GODOT:-godot}" LOGS="$PWD/.godot/cases"; jobs=3
command -v "$GODOT" >/dev/null || { echo "Godot 4.8 not found. Set GODOT to its program file."; exit 2; }
if [ "$1" = "-j" ]; then jobs=$2; shift 2; fi
mkdir -p "$LOGS"
"$GODOT" --headless --path . --import > "$LOGS/import.log" 2>&1 || { tail -20 "$LOGS/import.log"; exit 1; }
# The whole suite also loads every script once: the tools beside the cases can break without any case noticing.
[ $# -eq 0 ] && { "$GODOT" --headless --path . --script res://tests/CheckScripts.gd > "$LOGS/scripts.log" 2>&1 || { grep -E "BROKEN|checked" "$LOGS/scripts.log"; exit 1; }; }
if [ $# -eq 0 ]; then set -- $(ls tests/cases/*.gd | xargs -n1 basename | sed 's/\.gd$//' | grep -vx TestCase); fi
# The longest first, so that nothing long is left alone at the end.
long="s1_systems x_dimensions x_accounts x_screens x_depth x_server x_mornings x_parley x_surprise"
[ $# -gt 8 ] && set -- $(for c in $long; do printf '%s\n' "$@" | grep -x "$c"; done) $(printf '%s\n' "$@" | grep -vxF "$(printf '%s\n' $long)")
out="$LOGS/last.txt"
printf '%s\n' "$@" | xargs -P "$jobs" -I{} bash -c 'mkdir -p "$LOGS/home-$1"; HOME="$LOGS/home-$1" perl -e "alarm 300; exec @ARGV" "$GODOT" --headless --path . --script res://tests/HeadlessSuite.gd -- "$1" > "$LOGS/$1.log" 2>&1; echo "$1 exit $? | $(grep -E "^[0-9]+ passed" "$LOGS/$1.log")"' _ {} > "$out"
grep -v 'exit 0 | .* 0 failed' "$out"
awk '{for(i=1;i<=NF;i++) if($i=="passed,") s+=$(i-1); if($0 !~ /exit 0 \| .* 0 failed/) bad++} END{print NR" cases, "s" passed, "bad+0" cases with a problem"; exit bad>0}' "$out"
