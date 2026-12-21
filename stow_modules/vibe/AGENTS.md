# vibe package
Deploys `.vibe/` → `~/.vibe` with standard Stow folding.

## Files
- `config.toml` — Vibe settings and sensitive Bash command patterns.
- `AGENTS.md` — global Vibe instructions, incl. the `release` subagent relay protocol.
- `agents/release.toml` — mistral-5-flash subagent that releases any repo (promotion or trunk); proposes versions in a `CHOICES` block the main session shows via `ask_user_question`, then merges and tags on the relayed pick.
- `skills/plan/SKILL.md` — planning skill.

## Decisions
- Only portable configuration is tracked; auth, tokens, caches, logs, history, locks, plugin data and `trusted_folders.toml` stay machine-local.
- Root `.gitignore` ignores `stow_modules/vibe/.vibe/**` and negates the tracked files and their parent directories.
- Existing target directories affect Stow folding; migrating an existing `~/.vibe` is manual. `setup.sh` has no Vibe-specific handling.
- `agents/release.toml` ports `claude/.claude/agents/release.md` to Vibe's TOML agent format; the `CHOICES` relay protocol lives in the global `AGENTS.md` because Vibe truncates subagent descriptions in the system prompt. Tool set is `bash` + `read_file` (Vibe has no grep/glob tools; searching goes through bash).

## Tests
- `tests/setup-script.sh` covers deploy, redeploy and undeploy; `tests/hooks.sh` checks the release agent stays repo-agnostic; `make lint` parses `config.toml` and `agents/release.toml`.
