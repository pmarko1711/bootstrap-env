# AGENTS.md

Scripts that a new machine needs before it can reach private repos. Today there is
one, `setup-github-dotfiles.sh`: git, GitHub access, dotfiles. More may follow.
See `README.md` for what they do from the user's side.

## Check your changes

```bash
shellcheck ./*.sh tests/*.sh
bash tests/run.sh
```

The tests use a fake GitHub and throwaway home folders, so they are safe to run
anywhere. They don't cover installing packages. CI does, on Ubuntu, Debian, Amazon
Linux 2023 and macOS.

Don't run the scripts themselves to test a change: they install packages and
change the home folder.

## Rules

- This repo is public. No secrets, host names or other personal details.
- Never copy anything from a private repo into this one.
- Each script is one file, because it is run straight from `curl`.
- Scripts must work in bash 3.2 (macOS): no associative arrays, `mapfile` or
  `${var,,}`. Expanding an empty array under `set -u` fails there too.
- They run on bare machines. Use only bash, coreutils, `grep` and `curl` until they
  have installed something else.
- Every step must be safe to repeat, and to resume after being interrupted.
- Never overwrite or delete a user's file. Move it to the backup folder.
- Read answers from `/dev/tty`. Standard input may be the script itself.
- Never write to `~/.gitconfig`. The dotfiles track it.
- Tokens come in through standard input. Never as an argument, never printed.
- The file names and options are used by scripts in other repos. Don't rename or
  remove them without asking the owner.
- GitHub access is `gh` over HTTPS. Don't add SSH.

Add a test to `tests/run.sh` for any change in behaviour.

## Adding a script

1. Check that it belongs here: see `docs/adr/0001`. If it can wait until after the
   GitHub login, suggest a private repo instead.
2. Look at `homerepo` first (see Home repo).
3. Put it in the top folder with a name that says what it does, like
   `setup-github-dotfiles.sh`, and add it to the table in `README.md`, the tests
   and CI.
4. Repeat a few lines rather than share a file between scripts. If that gets out of
   hand, write a decision record before changing it.

## Decisions

`docs/adr/` records decisions and the reasons for them. Read the relevant one
before changing something it covers. To change a decision, write a new ADR that
names the old approach, and delete the old one. Git keeps it. Keep them short: what
we decided and why.

Only decisions about this repo go here.

## Home repo

My shared context and skills are in `homerepo` (private):
https://github.com/pmarko1711/homerepo, usually cloned at `../homerepo`.
Read its AGENTS.md if you can open it. If not, carry on without it.

Read it before adding a script or changing how one works, so that the two fit
together. Never copy anything from it into this repo.

## Related repos

- [dotfiles](https://github.com/pmarko1711/dotfiles): what
  `setup-github-dotfiles.sh` sets up.

It may be private. If you can't open it, carry on without it and say so.
Never copy anything from it into this repo.
