#!/bin/sh
#
# check-pty-size.sh - the terminal must not be left with 0 columns when the
#                     shell opens the pty on OpenBSD.
#
# Builds tests/pty-size-harness.c on the OpenBSD host against the installed
# GTK and VTE and runs it twice under Xvfb; see that file for the steps
# and the checks.
#
#   control  GTK and VTE only.  Expected to FAIL (0 columns after the
#            measure): this shows that the check detects the problem.  It
#            stops there without feeding the text.
#            If it passes, VTE or the kernel has changed and the Ptyxis
#            patch may no longer be needed; this is reported.
#   ptyxis   With src/ptyxis-pty-size.c, taken by applying
#            openbsd-port/patches/patch-src_ptyxis-pty-size_c to an empty
#            directory.  Must PASS, with no GTK critical or warning on
#            stderr.
#
# Usage: ./tests/check-pty-size.sh
#   OPENBSD_HOST   Build host (default: openbsd77)
# Exit:  0 = the patched run passes, 1 = a check failed, 3 = could not run

OPENBSD_HOST="${OPENBSD_HOST:-openbsd77}"
HERE=$(cd "$(dirname "$0")" && pwd)
PATCH="$HERE/../openbsd-port/patches/patch-src_ptyxis-pty-size_c"
D=ptyxis-tests/pty-size

[ -f "$PATCH" ] || { printf 'ERROR: %s not found\n' "$PATCH" >&2; exit 3; }

if ! ssh -q -o BatchMode=yes -o ConnectTimeout=10 "$OPENBSD_HOST" true; then
    printf 'ERROR: cannot connect to %s\n' "$OPENBSD_HOST" >&2
    exit 3
fi

ssh "$OPENBSD_HOST" "mkdir -p '$D'" || exit 3
scp -q "$HERE/pty-size-harness.c" "$PATCH" "$OPENBSD_HOST:$D/" || exit 3

ssh "$OPENBSD_HOST" "/bin/sh -s '$D'" <<'REMOTE'
cd "$HOME/$1" || exit 3

FLAGS="$(pkg-config --cflags --libs gtk4 vte-2.91-gtk4)" || exit 3
printf 'INFO:  OpenBSD %s, GTK %s, VTE %s\n' "$(uname -r)" \
    "$(pkg-config --modversion gtk4)" "$(pkg-config --modversion vte-2.91-gtk4)"

rm -rf fix && mkdir fix || exit 3
(cd fix && patch -s -p0 < ../patch-src_ptyxis-pty-size_c) || exit 3
[ -f fix/src/ptyxis-pty-size.c ] || { echo 'ERROR: the patch did not create the file'; exit 3; }

cc -Wall -o harness-control pty-size-harness.c $FLAGS || exit 3
cc -Wall -DWITH_PTYXIS_PTY_SIZE -Ifix/src -o harness-ptyxis \
    pty-size-harness.c fix/src/ptyxis-pty-size.c $FLAGS || exit 3

# A display of its own, so that nothing appears on the screen.
DPY=:97
Xvfb $DPY -screen 0 1280x800x24 -nolisten tcp >xvfb.log 2>&1 &
XVFB=$!
trap 'kill $XVFB 2>/dev/null' EXIT
sleep 2
kill -0 $XVFB 2>/dev/null || { echo 'ERROR: Xvfb did not start'; cat xvfb.log; exit 3; }
export DISPLAY=$DPY GDK_BACKEND=x11

for run in control ptyxis; do
    printf '\n=== %s ===\n' "$run"
    timeout 60 "./harness-$run" 2>"stderr-$run.log"
    rc=$?
    eval "rc_$run=$rc"
done

printf '\n'
case "$rc_control" in
    1) printf 'INFO:  control failed as expected: the check detects the problem\n' ;;
    0) printf 'NOTE:  control passed: VTE no longer keeps 0 columns without the Ptyxis patch\n' ;;
    *) printf 'ERROR: control could not run (rc=%s)\n' "$rc_control"; exit 3 ;;
esac

# Xvfb has no GPU: GTK reports that Vulkan is unavailable on every run.
if grep -E 'CRITICAL|WARNING' stderr-ptyxis.log | grep -v -E 'Vulkan|vkEnumeratePhysicalDevices'; then
    printf 'FAIL:  GTK critical or warning with the Ptyxis patch (above)\n'
    exit 1
fi
case "$rc_ptyxis" in
    0) printf 'PASS:  with the Ptyxis patch\n'; exit 0 ;;
    1) printf 'FAIL:  with the Ptyxis patch\n'; exit 1 ;;
    *) printf 'ERROR: the patched run could not run (rc=%s)\n' "$rc_ptyxis"; exit 3 ;;
esac
REMOTE
