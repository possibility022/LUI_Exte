#!/usr/bin/env bash
# Run LUI's offline checks from any directory:
#   1. Lua syntax of every tracked .lua file (luac5.1 -p)
#   2. every file listed in the .toc files and in XML <Script>/<Include> tags exists
#   3. luacheck (optional; advisory unless LUACHECK_STRICT=1)
#   4. the tests in tests/*.lua (Lua 5.1, no game client)
#
# Requirements: lua5.1 and luac5.1 (Debian/Ubuntu: apt-get install lua5.1), git.
# Optional: luacheck (apt-get install lua-check, or luarocks install luacheck).
# Two tests need unmodified Ace3 files. They are cloned once into $ACE3_DIR
# (default: ~/.cache/lui-tests/ace3). Set ACE3_DIR to reuse an existing checkout.
#
# Usage: tests/run.sh [test-name ...]   e.g. tests/run.sh bags colors
set -u

ROOT=$(git -C "$(dirname "$0")" rev-parse --show-toplevel) || exit 1
cd "$ROOT" || exit 1

LUA=${LUA:-lua5.1}
LUAC=${LUAC:-luac5.1}
ACE3_DIR=${ACE3_DIR:-$HOME/.cache/lui-tests/ace3}
ACE3_URL=https://github.com/WoWUIDev/Ace3.git

for tool in "$LUA" "$LUAC"; do
	command -v "$tool" >/dev/null || { echo "Missing $tool (apt-get install lua5.1)" >&2; exit 1; }
done

failures=0
fail() { echo "FAIL: $*"; failures=$((failures + 1)); }

# 1. Syntax ---------------------------------------------------------------------
echo "== Lua syntax"
count=0
while IFS= read -r -d '' file; do
	count=$((count + 1))
	"$LUAC" -p -o /dev/null "$file" 2>&1 || fail "syntax: $file"
done < <(git ls-files -z '*.lua')
echo "   $count files checked"

# 2. File references --------------------------------------------------------------
# libs\ entries are fetched by the packager (.pkgmeta) and aren't in git.
echo "== TOC and XML file references"
count=0
check_path() { # <referencing file> <entry relative to it>
	local entry=${2//\\//}
	count=$((count + 1))
	[ -e "$(dirname "$1")/$entry" ] || fail "$1 lists missing file: $2"
}
while IFS= read -r -d '' toc; do
	while IFS= read -r line; do
		line=${line%$'\r'}
		line=$(sed -E 's/[[:space:]]*\[[^]]*\][[:space:]]*$//; s/^[[:space:]]+//; s/[[:space:]]+$//' <<<"$line")
		case "$line" in ""|\#*|libs\\*|libs/*) continue ;; esac
		check_path "$toc" "$line"
	done <"$toc"
done < <(git ls-files -z '*.toc')
while IFS= read -r -d '' xml; do
	while IFS= read -r entry; do
		check_path "$xml" "$entry"
	done < <(grep -oE '<(Script|Include)[^>]*file="[^"]+"' "$xml" | sed -E 's/.*file="([^"]+)"/\1/')
done < <(git ls-files -z '*.xml' ':!:libs/*')
echo "   $count references checked"

# 3. Lint -----------------------------------------------------------------------------
# Advisory by default: the existing code still has known warnings. Set
# LUACHECK_STRICT=1 to fail on any warning (e.g. once the backlog is cleaned up).
echo "== luacheck"
if command -v luacheck >/dev/null; then
	if lint=$(luacheck . -q --codes --no-color 2>&1); then
		echo "   no warnings"
	elif [ "${LUACHECK_STRICT:-0}" = 1 ]; then
		echo "$lint" | sed 's/^/   /'
		fail "luacheck reported warnings"
	else
		echo "$lint" | grep -E '^Total:' | sed 's/^/   advisory: /'
		echo "   details: luacheck . -q --codes"
	fi
else
	echo "   skipped (luacheck not installed)"
fi

# 4. Tests --------------------------------------------------------------------------
echo "== Tests"
if [ ! -f "$ACE3_DIR/AceDB-3.0/AceDB-3.0.lua" ]; then
	echo "   cloning Ace3 into $ACE3_DIR"
	git clone -q --depth 1 "$ACE3_URL" "$ACE3_DIR" || { fail "could not clone Ace3"; ACE3_DIR=""; }
fi
# The tests expect a flat directory: <dir>/LibStub.lua, <dir>/AceDB-3.0.lua, ...
ACE3_FLAT=$(mktemp -d)
trap 'rm -rf "$ACE3_FLAT"' EXIT
if [ -n "$ACE3_DIR" ]; then
	for lib in LibStub/LibStub CallbackHandler-1.0/CallbackHandler-1.0 AceDB-3.0/AceDB-3.0 AceSerializer-3.0/AceSerializer-3.0; do
		cp "$ACE3_DIR/$lib.lua" "$ACE3_FLAT/" || fail "Ace3 file missing: $lib.lua"
	done
fi

if [ $# -gt 0 ]; then
	tests=()
	for name in "$@"; do tests+=("tests/${name%.lua}.lua"); done
else
	tests=(tests/*.lua)
fi
for test in "${tests[@]}"; do
	[ -f "$test" ] || { fail "no such test: $test"; continue; }
	if output=$("$LUA" "$test" "$ACE3_FLAT" 2>&1); then
		printf '   %-34s %s\n' "$(basename "$test")" "$(tail -n 1 <<<"$output")"
	else
		fail "$test"
		sed 's/^/      /' <<<"$output"
	fi
done

echo
if [ "$failures" -gt 0 ]; then
	echo "$failures check(s) failed"
	exit 1
fi
echo "All checks passed"
