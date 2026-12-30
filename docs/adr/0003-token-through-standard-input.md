# 3. Scripts get a GitHub token through standard input

- Status: accepted
- Date: 2026-12-30

## Context

Some machines, such as containers, are created by a script that already has a
GitHub token. Nobody is there to enter a login code.

## Decision

`setup-github-dotfiles.sh --with-token` reads the token from standard input and
passes it to `gh auth login --with-token`, which stores it.

## Alternatives

- **As an argument, `--token abc`.** Other users on the machine can see it in the
  process list, and it ends up in shell history and logs.
- **As the `GH_TOKEN` environment variable.** Works for one run, but nothing is
  stored, so a later `git pull` would fail.
- **As a file.** The caller has to create it safely and remember to delete it.

## Consequences

- It works the same way as `gh`'s own option.
- It can't be combined with `curl ... | bash`, where standard input is the script.
- The token stays on the machine, readable by that user and by root.
- A token that can't read the dotfiles repo is only noticed when cloning.
- `gh` recommends `GH_TOKEN` for fine-grained tokens, because its other commands
  may not work with them. Cloning and pulling the repos they cover is what matters
  here.
