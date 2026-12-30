# AGENTS.md

`bootstrap.sh` sets up a new machine: git, GitHub access, dotfiles. See
`README.md` for what it does from the user's side.

## Check your changes

```bash
shellcheck bootstrap.sh tests/run.sh
bash tests/run.sh
```

The tests use a fake GitHub and throwaway home folders, so they are safe to run
anywhere. They don't cover installing packages. CI does, on real Ubuntu, Amazon
Linux 2023 and macOS.

Don't run `bootstrap.sh` itself to test a change: it installs packages and
changes the home folder.

## Rules

- This repo is public. No secrets, host names or other personal details.
- `bootstrap.sh` stays one file, because it is run straight from `curl`.
- It must work in bash 3.2 (macOS): no associative arrays, `mapfile` or
  `${var,,}`. Expanding an empty array under `set -u` fails there too.
- It runs on bare machines. Use only bash, coreutils, `grep` and `curl` until it
  has installed something else.
- Every step must be safe to repeat, and to resume after being interrupted.
- Never overwrite or delete a user's file. Move it to the backup folder.
- Read answers from `/dev/tty`. Standard input may be the script itself.
- Never write to `~/.gitconfig`. The dotfiles track it.
- Amazon Linux 2 is deliberately not supported.

Add a test to `tests/run.sh` for any change in behaviour.
