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

# Change This Repo Safely

Devlib gives every other repository its dev shell, formatters, commit hooks and
sops rules. A change here can reformat or break all of them. It reaches them
only when each one raises its `devlib` input. Follow the steps in order.

## 1. Find the skill or the file

| Concern | File |
| --- | --- |
| Formatters and hooks for all repositories | `modules/devenv/profiles/base.nix` |
| One language or tool | `modules/devenv/profiles/<name>.nix` |
| Generated files (`.gitignore`, the sops rules) | `modules/devenv/integrations/` |
| Link between a shell, treefmt and pre-commit | `modules/flake/default.nix` |
| Home Manager modules | `modules/home/` |
| Own packages | `pkgs/` |

## 2. Look before editing

- Search who uses what you change: names in `devenvModules` and `homeModules`
  are used by other repositories.
- Read `git log -S<name>` before you add a tool. Some, such as air, were
  removed on purpose and must not come back.
- For a new profile, copy the closest existing one.

## 3. Edit

- Take a tool that the community maintains, first from treefmt-nix, git-hooks
  or devenv. Write your own only when there is none, in Rust, inline, with
  `pkgs.writers.writeRustBin`.
- Keep a tool's defaults, except a line width of 80.
- Exclude no files to hide a formatter's problem. Fix the formatter or drop it.
- Never let a formatter reorder the keys of an encrypted file. sops signs the
  order, and the file can't be opened any more. A change of indentation is
  safe.
- A new profile needs three edits: its file, `devenvModules` in `flake.nix`,
  and the list in `README.md`.

## 4. Check

```bash
nix fmt && nix fmt && git status --short
nix flake show --all-systems --accept-flake-config
nix flake check --accept-flake-config --no-pure-eval
```

- The second `nix fmt` must change nothing: formatters must agree.
- When `nix flake show` fails, CI silently skips the Nix checks and looks
  green.

Then try it on a real repository. In a clone of `manifests` and of one Nix
repository:

```bash
nix fmt --accept-flake-config --override-input devlib path:/path/to/devlib
git diff --stat
```

When formatting of YAML or dotenv files changes, encrypt a test file with a
throwaway age key, format it, and decrypt it again.

## 5. Say what it affects

Write in the PR which repositories the change reaches and how many files their
next `nix fmt` changes.

## 6. Ask first

- Merge a PR.
- A new formatter or formatting rule that nobody asked for.
- A change of the sops integration.
- Removing or renaming an exported profile.

## 7. Finish

Bring it to the other repositories, one PR each, with two commits:

1. `nix flake update devlib`, with title `Update devlib`.
2. `nix fmt`, alone, with title `Reformat with the new devlib`.

A reformat must change no result. For Nix, compare the `drvPath` of every host
before and after. For Kubernetes, compare the rendered output. Do `machines`
last and after its open PRs, because a reformat conflicts with all of them.

Then write down what you learned, in this file.

## Pitfalls

- **`SOPS_CONFIG` exists only inside the dev shell.** Without it, sops uses no
  rules or the wrong ones.
- **A new file is invisible to a flake** until `git add -N <file>`.
- **"formatting failures detected" can come from a check that only reads**,
  such as the Markdown linter. Scroll up to the real message.
- **Commit hooks are installed when you enter the shell.** After raising
  devlib, enter it again.
- **Pedantix runs before nixfmt.** Another order makes them undo each other.

## Verification

Checks pass, a second `nix fmt` changes nothing, and one consumer was tested
with this version.
