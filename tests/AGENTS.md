# tests
Local only (no test hooks or test CI); run via `make test` (or `lint`, `unit`, `integration`); bare `make` prints help.

## Files
- `lib.sh` — sourced by each test: assertions, temp `HOME`/XDG dirs, private tmux socket, pty client (`attach_client`, via `python3`), cleanup trap.
- `guard.sh` (unit) — copilot `guard-destructive` rules.
- `sanitize.sh` (unit) — `_agent-sanitize-name`.
- `hooks.sh` (unit) — claude/copilot tmux agent-state hooks; tester/builder Bash guards, run through both claude and copilot copies to keep their rules in sync; copilot agent frontmatter; tester/builder agent body parity; release agent (claude and vibe) stays repo-agnostic and tag-only; agent delegation rules in copilot/claude global instructions.
- `brew.sh` (unit) — `brew_update` step order and failure handling, via a stub `brew`.
- `update-check.sh` (unit) — tmux `dotfiles-update-check` fetch throttling, newest tag shown, untagged commits ignored, via a local bare remote.
- `dotfiles-update.sh` (unit) — `dotfiles-update` fast-forward to the newest tag, unreleased commits, diverged `main`, tmux reload/popup, via a local bare remote and stub `less`/`tmux`/`setup.sh`.
- `version.sh` (unit) — tmux `dotfiles-version` output on/past/without a tag.
- `zsh-plugins.sh` (unit) — native autosuggestions/syntax highlighting, driven in an interactive zsh via `zsh/zpty`.
- `kube-prompt.sh` (unit) — kubeconfig cluster in the zsh prompt, via fixture kubeconfigs.
- `git-prompt.sh` (unit) — submodule handling of the git status in the zsh prompt.
- `git-hook.sh` (unit) — tracked git config blocks commits with a secret (also in a worktree) or without `gitleaks`; needs git 2.54+.
- `setup-script.sh` (integration) — `setup.sh` deploy/undeploy, source lines, `--no-claude`, conflicts, and Vibe package file deployment.
- `tmux.sh` (integration) — tmux config and agent scripts on an isolated server, including popup bindings with a crafted cwd.
- `editors.sh` (integration) — nvim and vim start without errors; nvim buffer picker with crafted names, via a stub `fzf`.

## Decisions
- Tests never touch the real setup: temp `HOME`, unset `TMUX`/`GIT_DIR`, isolated git config.
- Use `command tmux -S <sock> -f /dev/null …`; `tmux` is a shell alias that swallows flags.
- Each test script runs even after an earlier one fails; a script with zero passes counts as failed.
- `make lint`: `zsh -n`, `bash -n`, `shellcheck`, `jq` for JSON, `tomllib` for TOML.
- New test scripts must be added to the `unit` or `integration` list in `Makefile`.
