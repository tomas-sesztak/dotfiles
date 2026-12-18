# Personal dotfiles repo
## Goal
- manage all personal dotfiles
- deploy to **$HOME** using GNU Stow
	- use script `setup.sh [deploy|undeploy]`
	- deploy redeploys (unstow & stow)
	- stow manages directories where possible, instead of single files

## Rules
- CLAUDE.md / AGENTS.md: Goal and Rules are managed by user, other sections by agents
- update README.md when hotkeys are changed
- test every change, note tools used
- always run `make test` before a commit
- don't read color themes unless instructed to
- git: branch from fresh `develop` (not main); open PRs with `gh pr create --base develop`
- `develop` → `main` promotion is done by the user only
- `develop` is permanent: never delete it (local or remote), incl. after a develop → main merge (`gh pr merge` without `--delete-branch`)
- every merge to `main` is a release: annotated tag `vMAJOR.MINOR.PATCH` (SemVer) on the merge commit; public API = deploy contract (`setup.sh` CLI/flags, stow package names, deployed paths in `$HOME`); MAJOR = breaking that contract (removed/renamed flag or package, moved deployed path, deploy fails or needs a manual step), MINOR = features and hotkey changes (add/rename/remove, noted under `### Changed`), PATCH = fixes/docs/chore

## Current State
- `setup.sh [deploy|undeploy] [--no-claude]`: auto-discovers each top-level dir under `stow_modules/` as a Stow package and runs `stow -R`/`stow -D` against `$HOME`; `--no-claude` skips `claude/`. Deploy first removes dangling links into the repo (depth 1 of `$HOME` and package-mirrored dirs). Stow ignores `AGENTS.md` so per-package docs aren't deployed.
- File maps and decisions live in per-area `AGENTS.md` files; read the relevant one before changing that area and keep it current:
	- `stow_modules/<pkg>/AGENTS.md`: `bash`, `claude`, `copilot`, `homebrew`, `nvim`, `tmux`, `vim`, `zsh`
	- `tests/AGENTS.md`
- `.claude/agents/release.md`: repo-local Sonnet agent for develop → main releases; proposes version and notes, ending in a `CHOICES` block the main session shows via AskUserQuestion; on the pick it merges, tags and closes released issues.
