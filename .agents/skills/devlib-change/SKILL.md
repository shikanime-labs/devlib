---
name: devlib-change
description: Use when changing a profile, formatter, hook, sops setting or template in this repo, or when bringing a new devlib version to the other repositories.
version: 0.1.0
author: Automata
license: Apache-2.0
platforms: [linux, macos]
metadata:
  hermes:
    tags: [nix, devenv, treefmt, git-hooks, devlib]
---

# Change Devlib Safely

Devlib gives every other repository its dev shell, formatters, commit hooks and
sops rules. A change here can reformat or break all of them. It reaches them
only when each one raises its `devlib` input.

## Where things are

| Concern | File |
| --- | --- |
| Formatters and hooks for all repositories | `modules/devenv/profiles/base.nix` |
| One language or tool | `modules/devenv/profiles/<name>.nix` |
| Generated files (`.gitignore`, the sops rules) | `modules/devenv/integrations/` |
| Link between a shell, treefmt and pre-commit | `modules/flake/default.nix` |
| Home Manager modules | `modules/home/` |
| Own packages | `pkgs/` |

## Rules

1. Take a tool that the community maintains, first from treefmt-nix, git-hooks
   or devenv. Write your own only when there is none, in Rust, inline, with
   `pkgs.writers.writeRustBin`.
2. Formatters must agree with each other. Pedantix runs before nixfmt. Run
   `nix fmt` twice: the second run must change nothing.
3. No excluded files to hide a formatter's problem. Fix the formatter or drop
   it.
4. Never let a formatter reorder the keys of an encrypted file. sops signs the
   order, and the file can't be opened any more. A plain change of indentation
   is safe.
5. Keep exported names. Removing or renaming a profile breaks its users, so
   search them first.
6. Do not bring back a tool that was removed on purpose, such as air. Read
   `git log -S<name>` before adding one.
7. Update `README.md` when the list of profiles changes.

## Steps

1. Edit, then `nix fmt` and
   `nix flake check --accept-flake-config --no-pure-eval`.

2. `nix flake show --all-systems` must work. When it fails, CI silently skips
   the Nix checks and looks green.

3. Try it on a real repository before the PR. In a clone of it:

   ```bash
   nix fmt --accept-flake-config --override-input devlib path:/path/to/devlib
   git diff --stat
   ```

   Use at least one Nix repository and `manifests`. Write the number of changed
   files in the PR.

4. When formatting of YAML or dotenv files changes, encrypt a test file with a
   throwaway age key, format it, and decrypt it again.

## Bring it to the other repositories

One PR per repository, two commits:

1. `nix flake update devlib` with title `Update devlib`.
2. `nix fmt`, alone, with title `Reformat with the new devlib`.

A reformat must change no result. For Nix, compare the `drvPath` of every host
before and after. For Kubernetes, compare the rendered output. Do `machines`
last and after its open PRs, because a reformat conflicts with all of them.

## Pitfalls

- An environment variable such as `SOPS_CONFIG` exists only inside the dev
  shell. Without it, sops uses no rules or the wrong ones.
- A new file is invisible to a flake until `git add -N <file>`.
- `nix fmt` reports "formatting failures detected" also for a check that only
  reads, such as the Markdown linter. Scroll up to the real message.
- Commit hooks are installed when you enter the shell. After raising devlib,
  enter it again.

## Ask first

A new formatter or a new formatting rule, a change of the sops integration, and
any merge.

## Verification

Checks pass, a second `nix fmt` changes nothing, and one consumer was tested
with this version.
