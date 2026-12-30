# Shared by the scripts beside it. Settings, all optional:
#   GODOT         path of the Godot program
#   SERVER_DATA   folder of the accounts
#   SERVER_PORT   port on this computer
umask 077
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
if [ -z "${GODOT:-}" ]; then
	for g in "$(command -v godot || true)" "$REPO/../devtools/godot/Godot.app/Contents/MacOS/Godot" /Applications/Godot.app/Contents/MacOS/Godot; do
		if [ -n "$g" ] && [ -x "$g" ]; then GODOT="$g"; break; fi
	done
fi
if [ "$(uname)" = Darwin ]; then DEFAULT="$HOME/Library/Application Support/First Expedition Server"
else DEFAULT="${XDG_DATA_HOME:-$HOME/.local/share}/first-expedition-server"; fi
DATA="${SERVER_DATA:-$DEFAULT}"
PORT="${SERVER_PORT:-$(sed -n 's/.*"port": *\([0-9]*\).*/\1/p' "$REPO/data/server.json")}"
PIDFILE="$DATA/server.pid"
LOG="$DATA/server.log"

# The process id of the server of this data folder, or nothing. A number that belongs to another program by now does not count.
running() {
	local pid
	pid="$(cat "$PIDFILE" 2>/dev/null)" || return 1
	[ -n "$pid" ] && ps -p "$pid" -o command= 2>/dev/null | grep -q "net/ServerMain.gd" && echo "$pid"
}

need_godot() {
	if [ -z "${GODOT:-}" ]; then echo "Godot was not found. Set GODOT to its path."; exit 1; fi
}
