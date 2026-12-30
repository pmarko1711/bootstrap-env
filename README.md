# bootstrap-env

One command to set up a new Ubuntu, Debian, macOS or Amazon Linux (2023 or
later) machine: installs `git` and `gh`, logs in to GitHub, and sets up my
[dotfiles](https://github.com/pmarko1711/dotfiles).

## Use

On my own computers:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/pmarko1711/bootstrap-env/main/bootstrap.sh)"
```

On servers, and anything shared or short-lived:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/pmarko1711/bootstrap-env/main/bootstrap.sh)" bootstrap --read-only
```

| | Default | `--read-only` |
|---|---|---|
| Access | `gh` login | SSH key made on that machine |
| Can reach | All my repos, private ones too | Only the dotfiles repo |
| Can push | Yes | No |
| To revoke | GitHub Settings > Applications > GitHub CLI | Dotfiles repo > Settings > Deploy keys |

`--tools-only` installs `git` and `gh` and stops there.

## What it changes

- Dotfiles are a bare repo in `~/.dotfiles`, with the home folder as work tree.
- Existing files that differ move to `~/.dotfiles-backup/<date>/`.
- `gh` writes its git settings to `~/.gitconfig.local`, because `~/.gitconfig`
  is tracked. Do not track `~/.gitconfig.local`: it differs per machine.
- It runs the dotfiles' `~/.config/install_<shell>.sh`, so the shell loads them.

Running it again is safe. It pulls the latest dotfiles and keeps local edits.

If something can't be installed automatically, such as Apple's command line
tools, it says what to do and stops. Do that, then run it again.
