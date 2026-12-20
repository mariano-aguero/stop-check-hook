# stop-check-hook

[![CI](https://github.com/mariano-aguero/stop-check-hook/actions/workflows/ci.yml/badge.svg)](https://github.com/mariano-aguero/stop-check-hook/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A [Claude Code](https://docs.claude.com/en/docs/claude-code) Stop hook that runs your quick checks every time the agent tries to finish. If lint, types or tests fail, the agent gets the errors back and keeps working. You stop receiving "done" on code that does not pass.

One Bash script, no dependencies.

## Why

An instruction like "run the tests before you finish" lives in the prompt, and in a long session the agent can skip it. A hook runs every time, outside the model, so the rule cannot be forgotten.

It also saves rounds. Without it, a red check shows up later in CI, someone notices, and a new session starts from scratch to fix it. With it, the fix happens in the same session, while the context is still there.

## How it works

```text
agent tries to finish
  └─ hook runs your check command
       ├─ pass          → exit 0, the agent stops
       ├─ fail          → exit 2, errors go back, the agent fixes them
       └─ fail 3 times  → exit 0 with a message, the agent stops and says what blocks it
```

- **Skips when nothing changed.** No diff against the base branch and a clean tree means there is nothing to check.
- **Bounded retries.** After the limit it lets the agent stop, so a check it cannot fix never loops forever.
- **Short feedback.** Only the last 80 lines of output, capped at 8,000 characters, go back to the agent.
- **Safe in parallel.** Each project keeps its own try counter, so concurrent sessions do not share tries.

### The exit code trap

Claude Code only sends the agent back when a Stop hook exits with code `2`. Most test runners exit `1` on failure, and a hook that exits `1` counts as broken: the agent finishes anyway. A hook that calls `npm test` directly looks right and does nothing.

This hook wraps your command and turns any failure into exit `2`. Whatever you use, prove it by breaking a test on purpose (see [Verify it](#verify-it)).

## Quick start

From the root of your project:

```sh
mkdir -p .claude/hooks
curl -fsSL https://raw.githubusercontent.com/mariano-aguero/stop-check-hook/main/hook/on-stop.sh -o .claude/hooks/on-stop.sh
chmod +x .claude/hooks/on-stop.sh
```

Add the hook to `.claude/settings.local.json` (personal, not committed) or `.claude/settings.json` (shared with your team):

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash \"$CLAUDE_PROJECT_DIR/.claude/hooks/on-stop.sh\"",
            "timeout": 300
          }
        ]
      }
    ]
  }
}
```

Then create `scripts/check.sh` with your quick checks, or point `STOP_CHECK_CMD` at an existing command. See [`examples/check.sh`](examples/check.sh).

## Configuration

Set these in the `env` block of your settings or in your shell:

| Variable | Default | What it does |
|---|---|---|
| `STOP_CHECK_CMD` | `./scripts/check.sh` | Command that runs lint, types and quick tests |
| `STOP_CHECK_MAX_TRIES` | `3` | Failed tries before the agent may stop |
| `STOP_CHECK_BASE` | `origin/HEAD` | Base used to decide whether anything changed |

Examples of `STOP_CHECK_CMD`:

```sh
STOP_CHECK_CMD='npm run lint && npm run typecheck && npm test'
STOP_CHECK_CMD='pnpm turbo run lint typecheck test --filter=...[origin/main]'
STOP_CHECK_CMD='ruff check . && mypy . && pytest -x -q'
STOP_CHECK_CMD='go vet ./... && go test ./...'
STOP_CHECK_CMD='cargo clippy -- -D warnings && cargo test'
```

### Keep it fast

The hook runs every time the agent tries to finish. Aim for well under a minute:

- Run only what changed (affected packages, related tests).
- Leave slow suites (end to end, mutation, full coverage) to CI.
- Keep the `timeout` in the settings: Claude Code cancels hooks that run too long.

## Verify it

Run the bundled test, which checks every exit path:

```sh
bash test/run.sh
```

```text
ok   passing check lets it stop
ok   failing check sends it back
ok   stops after the try limit
ok   skips when nothing changed
```

Then do the real check in your project: break a test on purpose, ask the agent for a small change, and confirm it goes back to fix the test before finishing.

## FAQ

**Does it work with any language?**
Yes. The hook only needs Bash and Git; the checks are whatever command you give it.

**Will it block me when I use the agent for something unrelated to code?**
No. With no changes against the base branch and a clean working tree, it exits right away.

**Can the agent edit the hook to get around it?**
It could. Add deny rules for `.claude/hooks/**`, `.claude/settings*.json` and your check script in your permission settings to prevent that.

**What if a check is flaky?**
The agent will keep trying to fix something that is not broken until the try limit. Treat flaky tests as bugs: fix or quarantine them.

## Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
