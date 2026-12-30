#!/bin/bash
# Builds the live figures: tools/figures/build.sh man goblin ...   Two at a time at most. MPFB_USER is the Blender user folder that holds MPFB.
cd "$(dirname "$0")" || exit 1
MPFB_USER="${MPFB_USER:-$PWD/../../../devtools/mpfb/user}"; LOG="${LOG:-/tmp}"
one() { f=cast.py; case "$1" in warg|toad|drake|dragon|egg|wolf|stag|hart|tusker|moth|worm|statue|castellan) f=beasts.py;; esac
  BLENDER_USER_RESOURCES="$MPFB_USER" nice "${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}" -b --python-exit-code 1 --python "$f" -- "$1" > "$LOG/figure_$1.txt" 2>&1
  grep -E "^DONE|Error|line [0-9]+, in" "$LOG/figure_$1.txt" | tail -8 | sed "s/^/$1: /"; }
while [ $# -gt 0 ]; do one "$1" & [ -n "$2" ] && { one "$2" & shift; }; shift; wait; done
