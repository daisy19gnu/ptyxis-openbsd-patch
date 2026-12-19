#!/bin/sh
#
# check-path-expand.sh - test ptyxis_path_expand() as changed by our patches
#
# Usage: tests/check-path-expand.sh <ptyxis-util.c of the upstream release>
#
#   Get the file, for example, from a Ptyxis checkout:
#     git -C <ptyxis> show <version>:src/ptyxis-util.c > /tmp/ptyxis-util.c
#   The version is the V = line of openbsd-port/Makefile.
#
# The function is extracted from the patched file and built with
# AddressSanitizer, so this runs on a host that has it (for example Linux
# with gcc or clang and glib).  wordexp(3) is made to fail to test the
# fallback, which reads path after ~ or $HOME expansion.
#
# Variants:
#   openbsd-port  patch-src_ptyxis-util_c, built with and without __OpenBSD__
#   upstream      upstream-patches/0002-fix-null-deref-in-ptyxis_path_expand.patch

set -u

ORIG=${1:?usage: $0 <ptyxis-util.c of the upstream release>}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
CC=${CC:-cc}
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

fails=0

extract () {
	# $1 patched ptyxis-util.c, $2 output
	{
		printf '#include <glib.h>\n#include <string.h>\n#include <wordexp.h>\n\nchar *\n'
		awk '/^ptyxis_path_expand \(const char \*path\)$/ { on = 1 }
		     on { print }
		     on && /^}$/ { exit }' "$1"
	} > "$2"
	grep -q '^}$' "$2"
}

run () {
	# $1 label, $2 function source, $3 extra cflags
	exe="$W/$1"
	if ! $CC -g -O1 -fsanitize=address -fno-omit-frame-pointer $3 \
	    "$ROOT/tests/path-expand-harness.c" "$2" -Wl,--wrap=wordexp \
	    $(pkg-config --cflags --libs glib-2.0) -o "$exe" 2> "$W/$1.cc.log"; then
		echo "FAIL: $1: build"; cat "$W/$1.cc.log"; fails=$((fails + 1)); return
	fi
	for mode in normal fail; do
		if [ $mode = fail ]; then
			FAIL_WORDEXP=1 ASAN_OPTIONS=exitcode=99 "$exe" > "$W/$1.$mode.log" 2>&1
		else
			ASAN_OPTIONS=exitcode=99 "$exe" > "$W/$1.$mode.log" 2>&1
		fi
		rc=$?
		if [ $rc -eq 0 ]; then
			echo "PASS: $1 (wordexp $mode)"
		else
			echo "FAIL: $1 (wordexp $mode) rc=$rc"
			grep -E '^(FAIL|PASS):|ERROR: AddressSanitizer|#[0-9] .*ptyxis_path_expand' "$W/$1.$mode.log" | head -8
			fails=$((fails + 1))
		fi
	done
}

# openbsd-port
mkdir -p "$W/obsd/src"
cp "$ORIG" "$W/obsd/src/ptyxis-util.c"
if (cd "$W/obsd" && patch -s -p0 < "$ROOT/openbsd-port/patches/patch-src_ptyxis-util_c") > "$W/obsd.patch.log" 2>&1 \
    && extract "$W/obsd/src/ptyxis-util.c" "$W/obsd-func.c"; then
	run openbsd-port-linux "$W/obsd-func.c" ""
	run openbsd-port-openbsd "$W/obsd-func.c" "-D__OpenBSD__"
else
	echo "FAIL: openbsd-port: patch"; cat "$W/obsd.patch.log"; fails=$((fails + 1))
fi

# upstream
mkdir -p "$W/up/src"
cp "$ORIG" "$W/up/src/ptyxis-util.c"
if (cd "$W/up" && patch -s -p1 < "$ROOT/upstream-patches/0002-fix-null-deref-in-ptyxis_path_expand.patch") > "$W/up.patch.log" 2>&1 \
    && extract "$W/up/src/ptyxis-util.c" "$W/up-func.c"; then
	run upstream "$W/up-func.c" ""
else
	echo "FAIL: upstream: patch"; cat "$W/up.patch.log"; fails=$((fails + 1))
fi

echo "fails=$fails"
[ $fails -eq 0 ]
