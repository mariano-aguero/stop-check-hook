#!/bin/bash
# Stop hook: run quick checks when the agent tries to finish.
# Exit 0 lets it stop. Exit 2 sends the failure back so it keeps working.
# Any other exit code counts as a broken hook and the agent stops anyway.

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 2

# Command that runs lint, types and the tests for what changed.
check_cmd="${STOP_CHECK_CMD:-./scripts/check.sh}"
max_tries="${STOP_CHECK_MAX_TRIES:-3}"
base="${STOP_CHECK_BASE:-origin/HEAD}"

# Nothing changed against the base branch or in the working tree: skip.
if git rev-parse --git-dir >/dev/null 2>&1 \
  && git diff --quiet "$base"...HEAD 2>/dev/null \
  && git diff --quiet && [ -z "$(git ls-files --others --exclude-standard)" ]; then
  exit 0
fi

# One counter per project, so parallel sessions do not share tries.
key=$(printf '%s' "$PWD" | cksum | cut -d' ' -f1)
tries="${TMPDIR:-/tmp}/stop-check.$key.tries"
log="${TMPDIR:-/tmp}/stop-check.$key.log"

if bash -c "$check_cmd" >"$log" 2>&1 </dev/null; then
  rm -f "$tries"
  exit 0
fi

# Still failing after the last try: let it stop and say so.
echo try >>"$tries"
if [ "$(wc -l <"$tries")" -gt "$max_tries" ]; then
  rm -f "$tries"
  echo "{\"systemMessage\": \"checks still failing after $max_tries tries\"}"
  exit 0
fi

echo "Checks failed ($check_cmd):" >&2
tail -n 80 "$log" | tail -c 8000 >&2
echo "If a check is wrong or you cannot reach something, do not work around it. Say what is blocking you." >&2
# Keep stdout non-empty: an empty stdout next to a missing-file error reads as a missing script.
echo "Checks failed"
exit 2
