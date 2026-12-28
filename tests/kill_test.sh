#!/usr/bin/env bash
# Kills the game with SIGKILL at random moments and checks that nothing can be undone that way.
#   tests/kill_test.sh [kills per run] [seed]        GODOT=/path/to/godot if it is not on the PATH
#
# What it proves: after any number of kills, a run that goes on from its save ends in exactly the same
# state (heroes, deaths, pulls, random numbers, stores) as one that was never touched.
# The third run is a cheat: every time the game is dead, the save file from before the first death is copied
# back over the real one. The same end is wanted, with the same people in it.
# What it does not prove: anything about a power cut, where the disk itself may lose the last write.
# A fight is saved once a second and at every death. A real player's orders from the last second before
# a kill are lost; this script gives its orders at fixed steps, so it repeats them.
set -u
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
KILLS=${1:-8}
SEED=${2:-4812}
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT
# exec, so that the process id we kill is the game itself and not a shell around it
play() { exec "$GODOT" --headless --path . --script res://tests/KillRun.gd -- "$@"; }

one() {
	local mode=$1 seed=$2 cheat=${3:-} out="$DIR/$1${3:-}" killed=0 tries=0 tries_seen=0
	: >"$out.log"
	(play "$mode" "$seed" "$out.clean.sav" "$out.clean.bin") >"$out.clean.log" 2>&1
	[ -s "$out.clean.bin" ] || { echo "FAIL $mode: the untouched run did not finish"; cat "$out.clean.log"; return 1; }
	while [ "$killed" -lt "$KILLS" ] && [ "$tries" -lt $((KILLS * 6)) ]; do
		tries=$((tries + 1))
		play "$mode" "$seed" "$out.sav" "$out.bin" slow >>"$out.log" 2>&1 &
		local pid=$!
		# Wait until it is playing, then let it play for a random moment
		local before=$tries_seen n=0
		while [ "$(grep -cE 'started|resumed' "$out.log")" -le "$before" ] && [ $n -lt 200 ] && kill -0 "$pid" 2>/dev/null; do sleep 0.02; n=$((n + 1)); done
		tries_seen=$(grep -cE 'started|resumed' "$out.log")
		sleep "$(awk -v r=$RANDOM 'BEGIN { print r / 32767 * 0.9 }')"
		if kill -9 "$pid" 2>/dev/null; then killed=$((killed + 1)); fi
		wait "$pid" 2>/dev/null
		if [ -n "$cheat" ] && [ -s "$out.sav" ]; then
			if [ -s "$out.early" ]; then cp "$out.early" "$out.sav"; else cp "$out.sav" "$out.early"; fi
		fi
		[ -s "$out.bin" ] && break
	done
	[ -s "$out.bin" ] || (play "$mode" "$seed" "$out.sav" "$out.bin") >>"$out.log" 2>&1
	if grep -qE "SCRIPT ERROR|^ERROR" "$out.log" "$out.clean.log"; then echo "FAIL $mode: errors in the log"; grep -hE "SCRIPT ERROR|^ERROR" "$out.log" "$out.clean.log" | sort | uniq -c; return 1; fi
	grep -h resumed "$out.log" | sed "s/^/   $mode$cheat: /"
	if [ "$(grep -c resumed "$out.log")" -lt 2 ]; then echo "FAIL $mode: too few kills landed in the middle to mean anything"; return 1; fi
	if cmp -s "$out.clean.bin" "$out.bin"; then echo "ok   $mode$cheat, seed $seed: killed $killed times, final state identical ($(stat -c %s "$out.bin") bytes)"
	else echo "FAIL $mode$cheat, seed $seed: the killed run ended differently"; return 1; fi
}

one raid "$SEED" & a=$!
one pulls "$SEED" & b=$!
one raid "$SEED" _copied_back & c=$!
bad=0
wait $a || bad=1
wait $b || bad=1
wait $c || bad=1
exit $bad
