# git package
Deploys `.config/git/ignore` → `~/.config/git/ignore`, git's default global ignore file (no `core.excludesFile` needed).

## Files
- `.config/git/ignore` — patterns ignored in every repo: Claude Code local settings and worktrees, macOS, Vim, Python and Ansible leftovers.

## Decisions
- Only files that the machine or its tools create in any repo belong here. Build output and secrets go in each repo's `.gitignore`, where CI and other clones see them too.
- `~/.gitconfig` stays unmanaged: it holds the user's identity.
- Claude Code creates `~/.config/git/ignore` itself, which would make stow abort the whole deploy; `setup.sh` removes a local copy first, but only if the package already has all its lines.

## Tests
- `tests/setup-script.sh`.
