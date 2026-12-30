# Maintenance Pipeline

How devlib keeps itself current: dependency updates, formatting gates, and
the review policy for bot-authored changes.

## Renovate

`.github/renovate.json` extends `config:best-practices` and
`security:openssf-scorecard` and enables the `nix` manager, so Renovate
opens lock-file maintenance PRs for the flake inputs in `flake.lock`.

The config carries no `postUpgradeTasks` block. The Mend-hosted Renovate
app only runs post-upgrade commands that match its global allowlist, and
`nix fmt` is not on it, so every Renovate PR reported
`renovate/artifacts` = "Artifact file update failure" while the task never
ran. The block was removed in #470; formatting is enforced by CI instead.

## Formatting and Validation

- Local: the devenv shell wires `treefmt` and git hooks through devlib's
  own modules — the repo consumes itself. `nix fmt` formats every tracked
  language.
- CI: `nix flake check` runs on every PR and gates formatting and module
  evaluation; a red check blocks the merge.
- Markdown is wrapped at 80 columns.

## Bot PR Review Policy

Bot-authored PRs are led by the reviewer, not the author: a bot author
never acts on review comments. The reviewer applies the verdict at review
time — merge clean PRs, fix or close broken ones — instead of commenting
and waiting (AGENTS.md, #464).

## Branch Protection

`main` takes changes through a pull request with green checks and the merge
queue, signed commits, a linear history, and squash merges (the "Auto-merge
gates", "Landing protections" and "Main branch protections" rulesets). No
approval is required. Branch names must match
`(feat|fix|chore|docs|refactor|test|ci|build|perf|renovate)/<slug>` or
`release-X.Y`.
