# stop-check-hook

A Stop hook for Claude Code that runs your quick checks when the agent tries to finish. If they fail, the agent gets the errors and keeps working instead of reporting done.

## How it works

1. The agent tries to finish and the hook runs your check command.
2. Checks pass: exit 0, the agent stops.
3. Checks fail: the last lines of the output go to stderr and the hook exits 2, which sends the agent back to fix them.
4. After 3 failed tries it exits 0 with a message, so the agent can stop and say what is blocking it.

It skips the check when nothing changed against the base branch, and keeps a separate try counter per project so parallel sessions do not interfere.

Only exit code 2 sends the agent back. Most test runners exit 1 on failure, and a hook that exits 1 is treated as broken: the agent finishes anyway. That is why the hook wraps your command instead of running it directly.

## Install

Copy the hook into your project and add the settings:

```sh
mkdir -p .claude/hooks
cp hook/on-stop.sh .claude/hooks/on-stop.sh
cp examples/settings.local.json .claude/settings.local.json
```

`settings.local.json` is not committed, so the hook stays on your machine. Use `.claude/settings.json` instead if the whole team should get it.

## Configure

| Variable | Default | Meaning |
|---|---|---|
| `STOP_CHECK_CMD` | `./scripts/check.sh` | Command that runs lint, types and quick tests |
| `STOP_CHECK_MAX_TRIES` | `3` | Failed tries before the agent may stop |
| `STOP_CHECK_BASE` | `origin/HEAD` | Base used to detect changes |

`examples/check.sh` shows a check script. Keep it under a minute: hooks are cut off after the timeout in the settings, and slow suites belong in CI.

## Prove it works

```sh
bash test/run.sh
```

The test checks that a passing command exits 0, a failing one exits 2, the try limit lets the agent stop, and a clean tree skips the check. In a real project, also break a test on purpose and confirm the agent goes back to fix it.
