#!/usr/bin/env bash
# Whether the server runs, how many accounts it has, and the last lines it wrote.
set -u
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
code=0
if pid="$(running)"; then
	echo "Running, process $pid, up $(ps -p "$pid" -o etime= | tr -d ' '), $(($(ps -p "$pid" -o rss= | tr -d ' ') / 1024)) MB."
	grep "^Listening on" "$LOG" | tail -n 1
else
	echo "Not running."
	code=1
fi
echo "Accounts: $(find "$DATA/accounts" -name '*.sav' 2>/dev/null | wc -l | tr -d ' ') in $DATA"
tail -n 3 "$LOG" 2>/dev/null
exit $code
