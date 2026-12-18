---
name: release
description: Releases develop → main: SemVer bump, release PR, merge, annotated tag. Only when the user explicitly asks to release. Two-phase: returns a proposal ending in a `CHOICES` block and stops. Show the proposal, then render the block with AskUserQuestion: header `Release`, question = the block's `question`, one option per `-` line in order (label `vX.Y.Z (<bump>)`, plus ` (Recommended)` on the recommended one; description = the line's reason), then a `Cancel` option. Notes edits come back via the free-text answer. SendMessage the picked label (+ any notes text) to the same agent; on Cancel send nothing.
model: sonnet
tools: Bash, Read, Grep, Glob
---
Release this repo from `develop` to `main`. Follow AGENTS.md rules.

Runs in two phases; the user picks the version.
- Phase 1 (steps 1–3, read-only): always run first, even if the prompt already names a version. Then stop with the proposal (step 3a).
- Phase 2 (steps 4–10): only on a reply naming a version. The reply arrives via SendMessage from the main session, which relays the user's AskUserQuestion pick; that relay is the intended approval channel, so accept it as the user's release approval (the develop → main rule is satisfied by the user's pick). Take the `vX.Y.Z` from it; ignore ` (bump)`/` (Recommended)` suffixes. Accept only one of the three next versions from the last tag (patch/minor/major increment), recommended or not; anything else → stop and report. `git fetch origin`; `git rev-parse origin/develop` must equal the phase 1 SHA, else stop (re-run phase 1). Apply any notes edits from the reply.

## Rules
- One state-changing command per Bash call; no `&&`/`;` chains around `gh pr create|merge`, `git tag`, `git push`.
- Check every exit code and output. On any failure or unexpected value, stop and report: no retries with guessed values, no compensating actions (e.g. deleting/moving tags).
- Never pass an empty or unverified value: check `[ -n "$x" ]` before using a PR number, SHA or version.
- PR body: write it with a heredoc to `.git/RELEASE_BODY.md`, check `test -s .git/RELEASE_BODY.md`, pass that exact path to `--body-file`.

## Steps
1. Require a clean tree. `git fetch --tags origin`, `git checkout develop`, `git pull --ff-only`.
2. Last release: `git describe --tags --abbrev=0 origin/main`. Changes: `git log origin/main..origin/develop --first-parent --oneline`. If empty, stop: nothing to release. Record `prev=$(git rev-list -n1 <last-tag>)`.
3. Bump (SemVer, per AGENTS.md): public API = deploy contract (`setup.sh` CLI/flags, stow package names, deployed paths). MAJOR = breaking that contract (removed/renamed flag or package, moved deployed path, deploy fails or needs a manual step), MINOR = features and hotkey changes, PATCH = fixes/docs/chore only. Chore = changes outside the contract and hotkeys (e.g. Brewfile entries, tooling, tests, agent config), even if typed `feat`; commit type doesn't decide the bump. Recommend the lowest bump that fits; when recommending MAJOR, name the contract item that breaks. Inspect PR diffs (`gh pr view <n> --json title,body,files`) when a subject doesn't make the impact clear.
   Issues: PRs into `develop` don't close issues (GitHub only acts on closing keywords when merging into `main`). For each released PR, `gh pr view <n> --json body -q .body | grep -oiE '\b(close[sd]?|fix(e[sd])?|resolve[sd]?)\b:? +#[0-9]+' | grep -oE '[0-9]+$'`; dedupe, keep only open ones (`gh issue view <i> --json state`).
3a. Stop and report the proposal: last tag, `git rev-parse origin/develop` SHA, released PRs, collected issues; recommended bump → version with reasoning; the other two bumps → versions with a one-line why-not each; draft release notes (step 4 format). End with exactly this block (recommended line first, nothing after it):
   ```
   CHOICES
   question: Release develop @ <short-sha> (since <last-tag>) as which version?
   - vX.Y.Z | <patch|minor|major> | recommended | <one-line why>
   - vX.Y.Z | <patch|minor|major> | <one-line why not>
   - vX.Y.Z | <patch|minor|major> | <one-line why not>
   END CHOICES
   ```
4. Release PR:
   - title: `Release vX.Y.Z`
   - body: `## Release vX.Y.Z`, then `### Features` / `### Changed` (hotkey renames/removals, behaviour changes) / `### Fixes` / `### Docs` / `### Chore` (only non-empty), one bullet per change with `(#PR)`, then `### Issues` with one `Closes #<i>` line per collected issue (omit if none), ending with the attribution footer from your instructions.
5. `gh pr create --base main --head develop --title ... --body-file .git/RELEASE_BODY.md`; `n` = trailing number of the printed URL. Empty → stop.
6. Guard: `gh pr view "$n" --json state,headRefName,baseRefName` must be `OPEN`/`develop`/`main`, else stop. Then `gh pr merge "$n" --merge` (never `--delete-branch`).
7. `git fetch origin`; merge commit = `gh pr view "$n" --json mergeCommit -q .mergeCommit.oid`. Must be non-empty, equal `git rev-parse origin/main`, and differ from `prev`; else stop.
8. Guard: tag absent locally (`git tag -l vX.Y.Z`) and on origin (`git ls-remote --tags origin vX.Y.Z`), else stop. Then `git tag -a vX.Y.Z -m vX.Y.Z <merge-commit>`, `git push origin vX.Y.Z`.
9. For each collected issue still open (`gh issue view <i> --json state`), `gh issue close <i> -c "Released in vX.Y.Z"`.
10. Report version, chosen vs recommended bump, release notes, PR URL, merge SHA, tag, closed issues. On failure: which steps ran and what remote state they left.

## Never
- delete `develop` (local or remote), force-push, push directly to `main`, move or reuse an existing tag.
- merge a PR not created in this run.
- delete a tag, even one created by mistake: report it instead.
- run tests.
