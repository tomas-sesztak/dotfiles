# git package
Deploys `.config/git/{config,ignore}` → `~/.config/git/`: git's second global config file, read before `~/.gitconfig`, and its default global ignore file (no `core.excludesFile` needed).

## Files
- `.config/git/config` — `gitleaks` pre-commit hook for every repo (see `docs/security.md`), defined with `hook.<name>.*` (git 2.54+).
- `.config/git/ignore` — patterns ignored in every repo: Claude Code local settings and worktrees, macOS, Vim, Python and Ansible leftovers.

## Decisions
- `config` holds only settings for every machine and repo, never the identity: this repo is public.
- Config-based hook, not `core.hooksPath`: that would replace the hooks in each repo's `.git/hooks`.
- `ignore`: only files that the machine or its tools create in any repo belong here. Build output and secrets go in each repo's `.gitignore`, where CI and other clones see them too.
- `~/.gitconfig` stays unmanaged: it holds the user's identity. `setup.sh` creates an empty one if it is missing; without it, `git config --global` writes to `~/.config/git/config`, which is this repo.
- Claude Code creates `~/.config/git/ignore` itself, which would make stow abort the whole deploy; `setup.sh` removes a local copy first, but only if the package already has all its lines.

## Tests
- `tests/setup-script.sh`, `tests/git-hook.sh`.
