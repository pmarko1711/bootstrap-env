# 1. This repo is public, dotfiles are private

- Status: accepted
- Date: 2026-12-30

## Context

A new machine has no GitHub login, so it can only download from a public repo.
The dotfiles were public for that reason. But they should also hold things that
are not secret and still nobody else's business, such as SSH host settings.

## Decision

Split the two:

- `bootstrap-env` is public. It holds only what is needed to get from an empty
  machine to a GitHub login.
- `dotfiles` is private. It is cloned after logging in.

`dotfiles` becomes private once this script has worked on a real new machine.

## Alternatives

- **One public repo.** Simplest, but there is no place for semi-private settings.
- **One private repo.** Every new machine needs git, gh and a login set up by hand
  first.
- **Public dotfiles plus a second, private dotfiles repo.** Two repos to keep in
  sync in the same home folder.

## Consequences

- Setting up a machine takes one command and one login.
- Nothing personal may be committed here.
- Dotfiles can no longer be cloned without logging in, not even for a quick look
  on someone else's machine.
- Private is not the same as safe for secrets. Keys and tokens stay out of both.
- Making `dotfiles` private does not take back copies made while it was public.
