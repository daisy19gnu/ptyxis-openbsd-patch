#!/bin/sh
#
# check-session.sh - the installed Ptyxis must keep a shell running and give
#                    it the terminal size on OpenBSD.
#
# Runs /usr/local/bin/ptyxis --standalone under Xvfb (and a D-Bus session
# of its own) with a script that, once a second for 6 seconds, appends the
# time and "stty size" to a file.  Checks:
#   - the script ran all 6 times: the shell was not ended early
#     (ptyxis-agent ending ends the shells it started);
#   - ptyxis did not report that the agent was killed by a signal, and no
#     core file was written (a pledge(2) violation kills the agent with
#     SIGABRT);
#   - the first "stty size" is not "0 0": the shell sees the terminal size
#     from its first command (OpenBSD clears the size when the pty is
#     opened; the agent sets it again);
#   - the last one is not "0 0" either.
#
# Usage: ./tests/check-session.sh     (after ./build-ptyxis.sh)
#   OPENBSD_HOST   Build host (default: openbsd77)
# Exit:  0 = all checks pass, 1 = a check failed, 3 = could not run

OPENBSD_HOST="${OPENBSD_HOST:-openbsd77}"

if ! ssh -q -o BatchMode=yes -o ConnectTimeout=10 "$OPENBSD_HOST" true; then
    printf 'ERROR: cannot connect to %s\n' "$OPENBSD_HOST" >&2
    exit 3
fi

ssh "$OPENBSD_HOST" /bin/sh -s <<'REMOTE'
[ -x /usr/local/bin/ptyxis ] || { echo 'ERROR: /usr/local/bin/ptyxis is not installed'; exit 3; }
printf 'INFO:  %s, ptyxis-agent built %s\n' "$(/usr/local/bin/ptyxis --version 2>/dev/null | head -1)" \
    "$(ls -l /usr/local/libexec/ptyxis-agent | awk '{print $6, $7, $8}')"

W=$(mktemp -d /tmp/check-session.XXXXXX) || exit 3
cat > "$W/run.sh" <<EOF
for i in 1 2 3 4 5 6; do
    echo "\$i \$(stty size)" >> "$W/sizes.txt"
    sleep 1
done
echo done >> "$W/sizes.txt"
EOF

DPY=:97
Xvfb $DPY -screen 0 1280x800x24 -nolisten tcp >"$W/xvfb.log" 2>&1 &
XVFB=$!
trap 'kill $XVFB 2>/dev/null; rm -rf "$W"' EXIT
sleep 2
kill -0 $XVFB 2>/dev/null || { echo 'ERROR: Xvfb did not start'; exit 3; }

# Core files are written to the working directory of the process.
cd "$W" || exit 3
DISPLAY=$DPY GDK_BACKEND=x11 timeout 60 dbus-run-session -- \
    /usr/local/bin/ptyxis --standalone -x "/bin/sh $W/run.sh" >"$W/stderr.log" 2>&1
rc=$?

fail=0
pass() { printf 'PASS %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; fail=1; }

printf '  ptyxis exited with %s; the script wrote:\n' "$rc"
sed 's/^/    /' "$W/sizes.txt" 2>/dev/null

if grep -q '^done$' "$W/sizes.txt" 2>/dev/null; then
    pass "the shell ran for 6 seconds"
else
    fail "the shell ended after $(grep -c '^[0-9]' "$W/sizes.txt" 2>/dev/null || echo 0) of 6 seconds"
fi

if grep 'Client exited' "$W/stderr.log"; then
    fail "ptyxis reported that the agent ended (above)"
else
    pass "the agent was not killed"
fi
cores=$(ls "$W"/*.core 2>/dev/null)
if [ -n "$cores" ]; then
    fail "core file written: $(basename $cores)"
else
    pass "no core file"
fi

first=$(grep '^1 ' "$W/sizes.txt" 2>/dev/null | cut -d' ' -f2-)
last=$(grep '^[0-9]' "$W/sizes.txt" 2>/dev/null | tail -1 | cut -d' ' -f2-)
printf '  stty size: first "%s", last "%s"\n' "$first" "$last"
case "$first" in
    ''|'0 0') fail "the shell does not see the terminal size at its first command" ;;
    *) pass "the shell sees the terminal size at its first command ($first)" ;;
esac
case "$last" in
    ''|'0 0') fail "the shell does not see the terminal size at the end" ;;
    *) pass "the shell sees the terminal size at the end ($last)" ;;
esac

exit $fail
REMOTE
