#!/usr/bin/env bash
# Asks the server to stop, and ends its process if it does not. Nothing is lost either way.
set -u
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
if ! pid="$(running)"; then echo "It is not running."; rm -f "$PIDFILE"; exit 0; fi
touch "$DATA/stop"
for _ in $(seq 1 50); do
	if ! kill -0 "$pid" 2>/dev/null; then rm -f "$PIDFILE" "$DATA/stop"; echo "Stopped."; exit 0; fi
	sleep 0.1
done
kill -9 "$pid" 2>/dev/null
rm -f "$PIDFILE" "$DATA/stop"
echo "It did not answer and was ended."
