# Contributing

Thanks for helping. The project is one Bash script, so changes stay small and easy to review.

## Ground rules

- `main` is protected: every change goes through a pull request with a green CI.
- Keep the hook dependency free: Bash and Git only.
- Every behavior change comes with a case in `test/run.sh` that fails without it.

## Local checks

```sh
bash test/run.sh
shellcheck hook/on-stop.sh test/run.sh examples/check.sh
```

## Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org): `fix: skip the check on a detached head`.

## Reporting a bug

Open an issue with your OS, Bash version, the hook settings you use and what the hook printed.
