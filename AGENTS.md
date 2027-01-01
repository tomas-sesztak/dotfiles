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
- test every change that can affect behaviour, note tools used
- run `make test` before a commit, except when it changes only documentation or comments; files deployed from `stow_modules/` (incl. agent `.md`) are not documentation
- don't read color themes unless instructed to
- git: branch from fresh `develop` (not main); open PRs with `gh pr create --base develop`
- merge PRs with a merge commit (`gh pr merge --merge`), never squash or rebase
- `develop` → `main` promotion only by the user, or by the `release` agent after the user picks the version
- `develop` is permanent: never delete it (local or remote), incl. after a develop → main merge (`gh pr merge` without `--delete-branch`)
- after a PR into `develop` is merged (`gh pr view <pr> --json state` is `MERGED`), close the issues its body links with closing keywords: `gh issue close <n> -c "Merged into develop in #<pr>"`; GitHub does this only for `main`
- release shape: promotion, `develop` → `main`; every merge to `main` is a release: annotated tag `vMAJOR.MINOR.PATCH` (SemVer) on the merge commit; public API = deploy contract (`setup.sh` CLI/flags, stow package names, deployed paths in `$HOME`); MAJOR = breaking that contract (removed/renamed flag or package, moved deployed path, deploy fails or needs a manual step), MINOR = features and hotkey changes (add/rename/remove, noted under `### Changed`), PATCH = fixes/docs/chore; chore = changes outside the contract and hotkeys (Brewfile entries, tooling, tests, agent config), even if typed `feat`
- docs/architecture.md, docs/design.md, docs/security.md and nested "Decisions" sections are binding: read them before a change; if a request would break one, stop, name the file and entry and ask; once approved, update it in the same PR

## Current State
- `setup.sh [deploy|undeploy] [--no-claude]`: auto-discovers each top-level dir under `stow_modules/` as a Stow package and runs `stow -R`/`stow -D` against `$HOME`; `--no-claude` skips `claude/`. Deploy first removes dangling links into the repo (depth 1 of `$HOME` and package-mirrored dirs) and makes `~/.claude`, `~/.copilot` and `~/.vibe` real directories, so runtime state stays out of the repo. Stow ignores `AGENTS.md` so per-package docs aren't deployed.
- Decisions across packages live in `docs/`.
- File maps and decisions live in per-area `AGENTS.md` files; read the relevant one before changing that area and keep it current:
	- `stow_modules/<pkg>/AGENTS.md`: `bash`, `claude`, `copilot`, `git`, `homebrew`, `nvim`, `tmux`, `vibe`, `vim`, `zsh`
	- `tests/AGENTS.md`
