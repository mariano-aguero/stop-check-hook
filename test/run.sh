#!/bin/bash
# Proves the exit codes: pass exits 0, fail exits 2, the try limit lets it stop,
# and a clean tree skips the check.
set -u
hook="$(cd "$(dirname "$0")/.." && pwd)/hook/on-stop.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work" || exit 1
git init -q
git -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
echo change >file.txt
export CLAUDE_PROJECT_DIR="$work" TMPDIR="$work" STOP_CHECK_BASE=HEAD

fail=0
expect() {
  if [ "$2" = "$1" ]; then echo "ok   $3"; else echo "FAIL $3: expected $1, got $2"; fail=1; fi
}

STOP_CHECK_CMD=true bash "$hook" >/dev/null 2>&1; expect 0 $? "passing check lets it stop"
STOP_CHECK_CMD=false bash "$hook" >/dev/null 2>&1; expect 2 $? "failing check sends it back"
STOP_CHECK_CMD=false bash "$hook" >/dev/null 2>&1
STOP_CHECK_CMD=false bash "$hook" >/dev/null 2>&1
STOP_CHECK_CMD=false bash "$hook" >/dev/null 2>&1; expect 0 $? "stops after the try limit"

git add -A
git -c user.name=t -c user.email=t@t commit -q -m change
STOP_CHECK_CMD=false bash "$hook" >/dev/null 2>&1; expect 0 $? "skips when nothing changed"

exit $fail
