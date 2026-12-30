# bootstrap-env

Scripts that a new machine needs before it can reach my private repos. They run
on Ubuntu, Debian, macOS and Amazon Linux (2023 or later).

| Script | What it does |
|---|---|
| [`setup-github-dotfiles.sh`](setup-github-dotfiles.sh) | Installs `git` and `gh`, logs in to GitHub, sets up my [dotfiles](https://github.com/pmarko1711/dotfiles) |

## setup-github-dotfiles.sh

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/pmarko1711/bootstrap-env/main/setup-github-dotfiles.sh)"
```

The `gh` login can reach all my repos, private ones too. On a machine I stop
using, run `gh auth logout`. To revoke it from elsewhere: GitHub Settings >
Applications > Authorized OAuth Apps > GitHub CLI, which logs out every machine.

Add `setup --tools-only` after the closing quote to install `git` and `gh`
and stop there.

### From another script

`--with-token` reads a GitHub token from standard input instead of asking:

```bash
some-command-that-prints-a-token | bash setup-github-dotfiles.sh --with-token
```

Download the script first, as above. With `curl ... | bash`, standard input is
the script itself. The token is stored on the machine, so for servers use a
fine-grained token that can only read the repos the machine needs, including the
dotfiles.

### What it changes

- Dotfiles are a bare repo in `~/.dotfiles`, with the home folder as work tree.
- Existing files that differ move to `~/.dotfiles-backup/<date>/`.
- `gh` writes its git settings to `~/.gitconfig.local`, because `~/.gitconfig`
  is tracked. Do not track `~/.gitconfig.local`: it differs per machine.
- It runs the dotfiles' `~/.config/install_<shell>.sh`, so the shell loads them.

Running it again is safe. It pulls the latest dotfiles and keeps local edits.

If something can't be installed automatically, such as Apple's command line
tools, it says what to do and stops. Do that, then run it again.

Why things are the way they are: [docs/adr](docs/adr).
