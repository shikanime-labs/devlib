# Devlib

A collection of Nix flake modules that bootstrap a consistent, reproducible
developer experience using `devenv`, `git-hooks`, and `treefmt`.

**Language:** Nix

## Structure

- `flake.nix` — Main flake exposing all modules
- `modules/` — Nix module definitions (devenv profiles, home-manager modules)
- `README.md` — Documentation and quick start guide

## Skills

How to do the work in this repository is in `.agents/skills/`. Claude Code finds
the same files through the `.claude/skills` link. Load `devlib-change` first.

Workflows that are the same in every repository, such as commits, pull requests
and reviews, are in `shikanime-labs/skills`. When you learn something that the
next person or agent needs here, add it to the matching skill in the same pull
request.

## Commit Style

- Plain-text capitalized title, no conventional-commit prefix
- Body with labels: `Design:`, `Related:`, `Closes #`
- Nix: dotted assignment (`a.b.c = v;`) for a single leaf under a shared
  parent key; a record literal once two or more keys share the parent, keys
  sorted with `imports` first. `nix fmt` applies this through Pedantix
- Keep Markdown lines wrapped at 80 columns and run `nix fmt` before shipping
- Bot PRs: the reviewer takes the lead — the bot author never acts on
  review comments, so apply the verdict at review time (merge clean PRs,
  fix or close broken ones) instead of commenting and waiting.

## Protect `main`

- Pull request, green checks and the merge queue; no approval needed
- Linear history (no merge commits)
- Signed commits
- Squash merge only

_Licensed under Apache-2.0. Test modules with `nix flake check` before
submitting. Maintain backward compatibility with existing consumer flakes_

## Stack Workflow

- Install the official GitHub extension once:
  `gh extension install github/gh-stack` (requires GitHub CLI ≥ 2.0; `gh stack`
  is in public preview and may change).
- Keep one logical change per PR; split large work into a stack of PRs.
- Create a stack: `gh stack init`, then `gh stack add` for each new branch, and
  commit on the active branch. `gh stack view` lists the stack.
- Submit/update: `gh stack submit` (add `--open` to open PRs, `--auto` to skip
  prompts). Resubmit after each change to refresh titles, bodies, and branches.
- Pull down an existing stack: `gh stack checkout <PR_NUMBER>` (also accepts a
  stack number, PR URL, or branch name).
- Rebase onto updated trunk: `gh stack rebase` (cascading), then
  `gh stack submit`.
- Land a stack: `gh stack merge` (interactive) or
  `gh stack merge <PR_NUMBER> --yes --squash` to merge up to a PR.
- Never `gh pr merge` on a stacked PR — only `gh stack merge` lands stacks.
- Never force-push stack branches; `gh stack` owns the branch pointers.

## Environment

This repository ships a `.envrc` for direnv. Run `direnv allow` once after
cloning; direnv then loads the Nix flake dev shell automatically on every
directory change (`.envrc` runs
`use flake . --accept-flake-config --no-pure-eval`). Without direnv, enter
the same shell manually with `nix develop`.
