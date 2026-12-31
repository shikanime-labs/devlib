# Devlib

A collection of Nix flake modules that bootstrap a consistent, reproducible
developer experience using `devenv`, `git-hooks`, and `treefmt`.

**Language:** Nix

## Start here

Every other repository takes its dev shell, formatters, Git hooks and `sops` rules
from here. A merge reaches none of them until each one raises its `devlib` input,
and then it can reformat or break all of them.

1. Start from the newest `main`:

   ```sh
   git fetch origin
   git switch -c fix/<short-name> origin/main
   ```

   The name starts with `feat/`, `fix/`, `docs/`, `refactor/`, `test/`, `ci/`,
   `build/`, `perf/` or `chore/`, in small letters. GitHub refuses others.
   Without a network, start from what you have, and name that commit.

2. Get the tools with `direnv allow`, once, or with
   `nix develop --accept-flake-config --no-pure-eval`. When one tool is still
   missing, borrow it: `nix shell nixpkgs#<tool> -c <command>`.

3. Read `.agents/skills/devlib-change/SKILL.md`. It names the other
   skill for your task, and the traps. Open the files yourself: not every tool
   lists them.

4. Look before you write. Search the name with `git grep -n "<name>"`, read the
   whole file, then the closest file that does the same job, and copy its shape.

5. Change only what the task asks for. One pull request has one subject.

6. Run [Check](#check). Then read your own `git diff` once more.

7. Open the pull request, and stop there. A person decides on the merge.

**When you are not sure:**

- Never make up a name, an option, a version or a path. Look it up in this
  repository or in the documentation of the tool. If you can't find it, say so.
- The same check fails twice for the same reason: stop. Report the command, its
  last lines and what you tried.
- The files don't look as the task or this file says: trust the files, and say
  what differs.
- Write only what you ran and saw. "Not checked" is a good answer.

## Find the file

| To change | Look in |
| --- | --- |
| formatters and hooks of every repository | `modules/devenv/profiles/base.nix` |
| the rules for commits | `modules/devenv/profiles/git.nix`, `pkgs/gitlint-shikanime/` |
| one language or tool | `modules/devenv/profiles/<name>.nix` |
| generated files, such as `.gitignore` and the `sops` rules | `modules/devenv/integrations/` |
| settings of a user, for Home Manager | `modules/home/<name>.nix` |
| shared tests for other repositories | `pkgs/testers/` |
| how a shell becomes formatters and checks | `modules/flake/default.nix` |
| what other repositories can import | `flake.nix` |

A new profile needs three edits: its file, `devenvModules` in `flake.nix`, and the
list in `README.md`.

## Check

```sh
git add -N .                 # Nix does not see a new file before this
nix fmt && nix fmt           # the second run changes nothing
nix flake show --all-systems --accept-flake-config
nix flake check --accept-flake-config --no-pure-eval
```

Then try your copy on a repository that uses it:

```sh
cd ../manifests
nix fmt --accept-flake-config --override-input devlib path:../devlib
git diff --stat
```

Say in the pull request how many files that changed, and undo it.

## Commit and pull request

```text
Say what changes, capitalized, at most 72 characters

Why it was needed, and what someone would not see in the diff. Lines of at
most 80 characters.

Related: #12
```

- Commit with `git commit -s`. It adds the `Signed-off-by` line, and the Git
  hook refuses a commit without it. No `feat:` or `fix:` before the title. An
  agent adds one `Co-authored-by` line below it, with its own name, and what else
  its tool asks for.
- A hook refuses the commit: fix what it names. Never use `--no-verify`.
- Push with `git push -u origin HEAD`, then `gh pr create --base main`. The
  title is the commit's. The body says why, what changes, what restarts or moves
  when it's merged, and which checks you ran.
- A draft skips nearly all checks. Mark it ready before you trust a green result.
- `main` needs green checks and goes through the merge queue. No approval is
  needed, but a person says yes to each merge.
- A bot never answers comments. When you review its pull request, give the verdict
  at once: approve a clean one, and fix or close a broken one.

## Ask first

Do none of these without a clear yes in this task:

- Merge, push to `main`, force-push to a branch that isn't yours, or go around a
  required check.
- Delete data, or something that only looks unused. It may be kept on purpose.
- Remove or rename a profile that others import.
- Add a formatter or a rule that nobody asked for.
- Change how `sops` is set up.

## Never

- Commit a secret, or print one, not even a part of it.
- Exclude a file to hide a problem of a formatter. Fix it, or drop the formatter.
- Let a formatter reorder the keys of an encrypted file: it can't be opened any
  more.
- Write a tool of our own when treefmt-nix, git-hooks or devenv has one.

## Skills

Procedures live in `.agents/skills/<name>/SKILL.md`. Before any change, read
`.agents/skills/devlib-change/SKILL.md`. It says which other skill to read, what
to check, and what to ask first. Open the files yourself when your tool does
not list them.

The last word of a name says what the skill is for: `change` is the start of
every change, `authoring` writes or edits something, `migration` moves it,
`rollout` delivers it, and `recovery` repairs it.

Workflows that are the same in every repository, such as commits, pull requests
and reviews, live in `shikanime-labs/skills`. A lesson about this repository
goes into the matching skill here, in the same pull request.

## Nix style

- Keys are sorted, with `imports` first.
- `a.b.c = v;` for one value below a shared key, and a record from two on.
  `nix fmt` does this with Pedantix.

## Learn more

- [README](README.md): how another repository uses devlib
- [Maintenance](docs/maintenance.md): updates and the rules of `main`
- [Development lifecycle](https://docs.shikanime.studio/contributing/lifecycle):
  from an idea to what runs
- [Checks](https://docs.shikanime.studio/contributing/ci): what GitHub runs, and
  when
- [Fix a failed check](https://docs.shikanime.studio/contributing/fix-a-failed-check)
