# AGENTS.md

`bootstrap.sh` sets up a new machine: git, GitHub access, dotfiles. See
`README.md` for what it does from the user's side.

## Check your changes

```bash
shellcheck bootstrap.sh tests/run.sh
bash tests/run.sh
```

The tests use a fake GitHub and throwaway home folders, so they are safe to run
anywhere. They don't cover installing packages. CI does, on Ubuntu, Debian, Amazon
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
- GitHub access is `gh` over HTTPS. Don't add SSH.

Add a test to `tests/run.sh` for any change in behaviour.

## Decisions

`docs/adr/` records decisions and the reasons for them. Read the relevant one
before changing something it covers. To change a decision, add a new record that
replaces the old one, and mark the old one as superseded. Don't rewrite it.

Only decisions about this repo go here.

## Related repos

- [homerepo](https://github.com/pmarko1711/homerepo): the owner's home repo.
- [dotfiles](https://github.com/pmarko1711/dotfiles): what this script sets up.

Either may be private. If you can't open one, carry on without it and say so.
Never copy anything from them into this repo.
