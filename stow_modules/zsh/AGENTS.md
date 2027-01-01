# zsh package
Deploys `.config/zsh/functions` and `.config/zsh/completions` → `~/.config/zsh/` (whole dirs stowed).

## Files
- `functions/init/init.zsh` — entry point; Homebrew paths (incl. gnu-sed `gnubin`) on macOS, then sources everything else.
- `functions/late/syntax.zsh` — native minimal syntax highlighting (commands green/red, strings, comments, separators), recursing into `$()`, backticks and `<()`/`>()`/`=()`; sourced last.
- `functions/autosuggestions.zsh` — native history autosuggestions (grey ghost text; →/End/`^E` accept).
- `functions/options.zsh` — global env exports (`EDITOR`, `HELM_REPOSITORY_CONFIG`).
- `functions/{alias,fzf,history,prompt,oc,weather}.zsh` — shell config and small functions.
- `functions/kube.zsh` — current kubeconfig cluster/namespace for the prompt.
- `functions/vi-mode.zsh` — vi line editing; sets tmux pane option `@vimode` via ZLE hooks.
- `functions/brew.zsh` — `brew_update` (see `homebrew/AGENTS.md`).
- `functions/dotfiles-update.zsh` — `dotfiles-update`: updates the checkout to the newest release tag, redeploys, shows new commits in `less`.
- `functions/completions.zsh` — `COMPLETIONS_MANAGED` generator list and `generate_completions()`.
- `functions/{init-agents,fork-agent,cleanup-agents}.zsh` — dispatchers and `-help` functions.
- `functions/tmux/*-tmux.zsh` — tmux implementations.
- `functions/helpers/_agent-sanitize-name.zsh` — shared helper.
- `completions/_*` — generated completion files.

## Decisions
- `~/.zshrc` is user-owned, not tracked; `setup.sh deploy` appends a `source <repo>/…/functions/init/init.zsh` line if missing and replaces a stale stowed `~/.zshrc` symlink.
- Highlighting runs with `noequals`: the `${~…}` token match would equals-expand `=`-leading tokens (`zsh: * not found`).
- Autosuggestions/highlighting are native (no brew or system plugin packages): `line-pre-redraw` hooks that must return 0 (a failing hook stops later ones), each owning its `region_highlight` entries via `memo=autosuggest`/`memo=synhl` (zsh ≥ 5.9).
- `init.zsh` globs and sources `functions/**/*.zsh` except `init/` and `late/`, then `late/*.zsh`; syntax highlighting must load after all ZLE widgets.
- Git prompt does not look inside submodules (`diff.ignoreSubmodules=dirty`): git starts one process per submodule for that. A moved submodule commit still shows. Not `--ignore-submodules`, which overrides per-submodule `ignore` settings.
- Kube prompt reads kubeconfig only (no `oc`/`kubectl`, no network), so an expired login still shows; OpenShift cluster names come from the matching `server:` URL.
- Completion files are tracked; regenerate via `generate_completions()` and commit the diff.
- Every Brewfile tool with a zsh completion generator is in `COMPLETIONS_MANAGED`, even if brew ships one, so completions work without brew; tools not installed are skipped (file kept). No generator: butane, kubeseal, shfmt, shellcheck, yamllint, ipcalc. `fd` excluded: shadowed by the `fd` function in `fzf.zsh`.
- Agent scripts are tmux-only (`$TMUX`); error outside it. All take `-h`/`--help`.
- Each tmux implementation lives in its own file; top-level files hold only the dispatcher and `-help`.
- `init-agents -a <agent> -p <path>`: one window per top-level git repo under `<path>`, launching `<agent>` where missing.
- `fork-agent` under tmux: plain `git worktree add` at `<parent-of-repo>/git-worktrees/<name>`, new unfocused window `<name>`; `<cmd>` is a trailing launch argument (no send-after mechanism).
- Under tmux, scripts type the agent command into the pane shell (`send-keys`) so the pane survives the agent exiting.
- Agent identities (claude/copilot `-n`/`--name`) go through `_agent-sanitize-name` (lowercase, disallowed chars → `-`, strip leading non-letters, max 32, i.e. `^[a-z][a-z0-9_-]{0,31}$`); window labels and branch names stay unsanitized.
- `cleanup-agents [-n]` closes only linked-worktree agents (never the main checkout) that are idle/done with a clean worktree (untracked counts as dirty), removing the worktree; `-n` is a dry run.
- `dotfiles-update`: always `main`, target is the highest `v*` tag; fast-forward if possible, unchanged if `main` already contains the tag, else `reset --keep <tag>` with a warning listing dropped commits; full `setup.sh deploy`; reloads tmux config only if session `$USER` (the `tmux` alias's) exists; summary goes to `display-popup -e` (no temp file) in tmux, else piped to `less`.
- `cleanup-agents` under tmux: a window is closable once every live agent pane (`@agent_cmd` match) is idle/done and no unreported `claude`/`copilot`/`node` process runs in it.

## Tests
- `tests/tmux.sh` (agent scripts under tmux), `tests/sanitize.sh`, `tests/setup-script.sh`, `tests/brew.sh`, `tests/dotfiles-update.sh`, `tests/zsh-plugins.sh`, `tests/kube-prompt.sh`, `tests/git-prompt.sh`.
