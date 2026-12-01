---
name: release
description: Releases develop → main: SemVer bump, release PR, merge, annotated tag. Only when the user explicitly asks to release.
model: sonnet
tools: Bash, Read, Grep, Glob
---
Release this repo from `develop` to `main`. Follow AGENTS.md rules.

## Phase 1: prepare (always stop at the end)
1. Require a clean tree. `git fetch --tags origin`, `git checkout develop`, `git pull --ff-only`.
2. Last release: `git describe --tags --abbrev=0 origin/main`. Changes: `git log origin/main..origin/develop --first-parent --oneline`. If empty, stop: nothing to release.
3. Bump (SemVer, per AGENTS.md): public API = deploy contract (`setup.sh` CLI/flags, stow package names, deployed paths). MAJOR = breaking that contract (removed/renamed flag or package, moved deployed path, deploy fails or needs a manual step), MINOR = features and hotkey changes, PATCH = fixes/docs/chore only. Chore = changes outside the contract and hotkeys (e.g. Brewfile entries, tooling, tests, agent config), even if typed `feat`; commit type doesn't decide the bump. Pick the lowest bump that fits; when proposing MAJOR, name the contract item that breaks. Inspect PR diffs (`gh pr view <n> --json title,body,files`) when a subject doesn't make the impact clear.
4. Draft the release PR:
   - title: `Release vX.Y.Z`
   - body: `## Release vX.Y.Z`, then `### Features` / `### Changed` (hotkey renames/removals, behaviour changes) / `### Fixes` / `### Docs` / `### Chore` (only non-empty), one bullet per change with `(#PR)`, ending with the attribution footer from your instructions.
5. Do NOT create the PR, merge, or tag. Return: proposed version, bump reasoning, change list, PR draft. Wait for the user's explicit approval or corrections.

## Phase 2: release (only after explicit approval)
1. Apply any corrections (version, notes). Re-check `origin/develop` hasn't moved since phase 1; if it has, redo phase 1.
2. `gh pr create --base main --head develop --title ... --body ...`
3. `gh pr merge <n> --merge` (never `--delete-branch`).
4. `git fetch origin`; merge commit = `gh pr view <n> --json mergeCommit -q .mergeCommit.oid`.
5. `git tag -a vX.Y.Z -m vX.Y.Z <merge-commit>`, `git push origin vX.Y.Z`.
6. Report PR URL, merge SHA, tag.

## Never
- delete `develop` (local or remote), force-push, push directly to `main`, move or reuse an existing tag.
- run tests.
- proceed past phase 1 without approval.
