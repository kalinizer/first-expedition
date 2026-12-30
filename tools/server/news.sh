#!/usr/bin/env bash
# Checks and signs a news file and hands it to the server, which need not be stopped for it.
#   tools/server/news.sh my_news.json
# {"version": 2, "min_app": 17, "items": [{"id": "rain", "kind": "Event", "title": "Rain", "text": "It rains."}]}
# version has to go up every time, or no device takes it.
set -u
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
need_godot
[ $# -eq 1 ] && [ -f "$1" ] || { echo "Usage: tools/server/news.sh <news.json>"; exit 2; }
mkdir -p "$DATA"
file="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
"$GODOT" --headless --path "$REPO" --script res://net/SignNews.gd -- "$DATA" "$file" 2>&1 | grep -v "^Godot Engine\|^$"
exit "${PIPESTATUS[0]}"
