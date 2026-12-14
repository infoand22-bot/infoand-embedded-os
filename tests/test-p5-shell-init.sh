#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
LAUNCHER="$ROOT/board/p5/rootfs-overlay/etc/init.d/S99infoand-shell"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

[ -x "$LAUNCHER" ] || { echo "launcher must be executable in Git" >&2; exit 1; }

mkdir -p "$TMP/bin"
printf '#!/bin/sh\necho shell-output >&2\n' > "$TMP/shell"
chmod +x "$TMP/shell"
cat > "$TMP/bin/start-stop-daemon" <<'MOCK'
#!/bin/sh
printf '%s\n' "$*" >> "$MOCK_CALLS"
# Like the real -b option, run the command with stdio sent to /dev/null.
case " $* " in *" -S "*) ;; *) exit 0 ;; esac
while [ "$1" != "-x" ]; do shift; done
program="$2"
shift 3
"$program" "$@" >/dev/null 2>&1
MOCK
chmod +x "$TMP/bin/start-stop-daemon"
export PATH="$TMP/bin:$PATH"
export MOCK_CALLS="$TMP/calls"
export INFOAND_SHELL_BIN="$TMP/shell"
export INFOAND_SHELL_PIDFILE="$TMP/pid"
export INFOAND_SHELL_LOGFILE="$TMP/log"
export INFOAND_FBDEV_WAIT_SECONDS=0
export INFOAND_FBDEV_DEVICE="$TMP/no-framebuffer"

# Missing framebuffer must not block/fail the system boot.
"$LAUNCHER" start
[ ! -e "$MOCK_CALLS" ]

# A detected framebuffer starts the shell through start-stop-daemon.
: > "$INFOAND_FBDEV_DEVICE"
"$LAUNCHER" start
grep -q -- '-S -b -m' "$MOCK_CALLS"
grep -q -- "$INFOAND_SHELL_BIN" "$MOCK_CALLS"
# The shell output must reach the log even though the daemon drops stdio.
grep -q 'shell-output' "$INFOAND_SHELL_LOGFILE"

# Stop requests termination and removes the PID file.
printf '%s\n' "$$" > "$INFOAND_SHELL_PIDFILE"
"$LAUNCHER" stop
grep -q -- '-K' "$MOCK_CALLS"
[ ! -e "$INFOAND_SHELL_PIDFILE" ]

# Invalid timeout is rejected explicitly.
if INFOAND_FBDEV_WAIT_SECONDS=invalid "$LAUNCHER" start >/dev/null 2>&1; then
    echo "invalid timeout unexpectedly accepted" >&2
    exit 1
fi

echo "P5 shell init tests: PASS"
