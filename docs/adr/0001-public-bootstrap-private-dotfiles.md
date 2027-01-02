# This repo is public, dotfiles are private

A new machine has no GitHub login, so it can only download from a public repo. But
the dotfiles should also hold things that are not secret and still nobody else's
business, such as SSH host settings. So `bootstrap-env` is public and holds only
scripts that a machine needs before it can reach private repos, and `dotfiles` is
private and cloned after logging in. A script that can wait until after the GitHub
login belongs in a private repo, unless there is a reason for it to be public.

`dotfiles` becomes private once `setup-github-dotfiles.sh` has worked on a real new
machine.

## Considered Options

- **One public repo**: simplest, but there is no place for semi-private settings.
- **One private repo**: every new machine needs git, gh and a login set up by hand
  first.
- **Public dotfiles plus a second, private dotfiles repo**: two repos to keep in
  sync in the same home folder.

## Consequences

- Setting up a machine takes one command and one login.
- Nothing personal may be committed here, whichever script it is for.
- Dotfiles can no longer be cloned without logging in, not even for a quick look
  on someone else's machine.
- Private is not the same as safe for secrets. Keys and tokens stay out of both.
- Making `dotfiles` private does not take back copies made while it was public.
