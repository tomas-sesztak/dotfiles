# vibe package
Deploys `.vibe/` → `~/.vibe`; `~/.vibe` stays a real dir (runtime state), each tracked entry is linked individually.

## Files
- `config.toml` — Vibe settings, sensitive Bash command patterns and the web_fetch URL allowlist.
- `AGENTS.md` — global Vibe instructions, incl. the `release` subagent relay protocol.
- `agents/release.toml` — mistral-5-flash subagent that releases any repo by tagging its release branch; proposes versions in a `CHOICES` block the main session shows via `ask_user_question`, then tags on the relayed pick.

## Decisions
- Only portable configuration is tracked; auth, tokens, caches, logs, history, locks, plugin data and `trusted_folders.toml` stay machine-local.
- Root `.gitignore` ignores `stow_modules/vibe/.vibe/**` and negates the tracked files and their parent directories.
- `setup.sh` keeps `~/.vibe` a real dir; resolving conflicts with existing files in it is manual.
- `agents/release.toml` ports `claude/.claude/agents/release.md` to Vibe's TOML agent format; the `CHOICES` relay protocol lives in the global `AGENTS.md` because Vibe truncates subagent descriptions in the system prompt. Tool set is `bash` + `read_file` (Vibe has no grep/glob tools; searching goes through bash).

## Tests
- `tests/setup-script.sh` covers deploy, redeploy and undeploy; `tests/hooks.sh` checks agents stay repo-agnostic; `make lint` parses `config.toml` and `agents/*.toml`.
