# herdr-core package
Deploys `.config/herdr-core/` → `~/.config/herdr-core` (whole dir stowed) for `hc`.

## Files
- `config.toml` — hc config (`restore_screen`, `draft_wait`).

## Decisions
- No `.gitignore` allowlist: hc keeps state, logs and sockets in `~/.local/state/herdr-core/<session>/` and `$XDG_RUNTIME_DIR/herdr-core/`, not here.
- Installed via `curl -fsSL https://releases.herdr.dev/core/install.sh | sh`, updated with `hc update`; no Brewfile entry (no homebrew-core formula).
- No zsh completion: hc has no generator (0.1.23).
- Templates go in `templates/*.md` when added; none tracked yet.
- herdr inside an hc terminal sets both `HC_TERMINAL_ID` and `HERDR_ENV`; agent scripts keep detecting herdr first.
- A pre-existing real `~/.config/herdr-core` stops stow folding the dir; move it aside before deploy.

## Tests
- `tests/setup-script.sh` (stow link); `make lint` parses `config.toml`.
