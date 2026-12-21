# vibe package
Deploys `.vibe/` → `~/.vibe` with standard Stow folding.

## Files
- `config.toml` — Vibe settings and sensitive Bash command patterns.
- `AGENTS.md` — global Vibe instructions.
- `skills/plan/SKILL.md` — planning skill.

## Decisions
- Only portable configuration is tracked; auth, tokens, caches, logs, history, locks, plugin data and `trusted_folders.toml` stay machine-local.
- Root `.gitignore` ignores `stow_modules/vibe/.vibe/**` and negates the tracked files and their parent directories.
- Existing target directories affect Stow folding; migrating an existing `~/.vibe` is manual. `setup.sh` has no Vibe-specific handling.

## Tests
- `tests/setup-script.sh` covers deploy, redeploy and undeploy; `make lint` parses `config.toml`.
