#!/usr/bin/env bash
# Starts the game server on this computer, on 127.0.0.1 only. See docs/SERVER.md.
set -u
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
need_godot
if pid="$(running)"; then echo "It is running already, process $pid."; exit 0; fi
mkdir -p "$DATA"
rm -f "$DATA/stop" "$PIDFILE"
if [ -f "$LOG" ] && [ "$(wc -c <"$LOG")" -gt 5000000 ]; then mv "$LOG" "$LOG.old"; fi
if ! "$GODOT" --headless --path "$REPO" --import >"$DATA/import.log" 2>&1; then echo "The project could not be prepared, see $DATA/import.log"; exit 1; fi
touch "$LOG"
from=$(($(wc -l <"$LOG" 2>/dev/null || echo 0) + 1))
nohup "$GODOT" --headless --path "$REPO" --script res://net/ServerMain.gd -- "$DATA" "$PORT" >>"$LOG" 2>&1 </dev/null &
pid=$!
echo "$pid" >"$PIDFILE"
for _ in $(seq 1 150); do
	if tail -n "+$from" "$LOG" | grep -q "^Listening on"; then
		echo "The server runs on 127.0.0.1:$PORT, process $pid."
		echo "Accounts: $DATA"
		exit 0
	fi
	kill -0 "$pid" 2>/dev/null || break
	sleep 0.1
done
echo "It did not start. The end of $LOG:"
tail -n 5 "$LOG"
kill "$pid" 2>/dev/null
rm -f "$PIDFILE"
exit 1
