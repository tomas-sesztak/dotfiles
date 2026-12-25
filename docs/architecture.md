# Architecture decisions

Binding rules across packages: structure, components and boundaries. See also [design](design.md) and [security](security.md).
The Rules in [`AGENTS.md`](../AGENTS.md) apply too and are not repeated here.

To change a decision: get approval first, then edit it here in the same PR as the code. IDs are never reused.

### ARCH-1: GNU Stow deploys everything
- **Rule:** Dotfiles reach `$HOME` as symlinks made by GNU Stow, run through `setup.sh`. Directories are linked as a whole where possible, not file by file.
- **Why:** Goal of the repository.
- **Enforced by:** `setup.sh`, `tests/setup-script.sh`
- **Source:** #4, `AGENTS.md`

### ARCH-2: One package per tool, discovered automatically
- **Rule:** Each directory directly under `stow_modules/` is a Stow package that mirrors its layout in `$HOME`. `setup.sh` finds packages itself; there is no package list to maintain.
- **Why:** Adding or removing a tool needs no `setup.sh` change, and there is no list that can go stale.
- **Enforced by:** `setup.sh`, `tests/setup-script.sh`
- **Source:** #4, #72

### ARCH-3: The deploy contract is the public API
- **Rule:** The `setup.sh` CLI and flags, the package names and the deployed paths in `$HOME` form the public API. SemVer applies to these; the bump rules are in [`AGENTS.md`](../AGENTS.md).
- **Why:** Keeps version bumps conservative.
- **Enforced by:** `release` agent, review
- **Source:** #215

### ARCH-4: Entry-point files belong to the user
- **Rule:** `~/.zshrc`, `~/.tmux.conf`, `~/.gitconfig` and `~/.Brewfile` are not tracked. For zsh and tmux, `setup.sh deploy` adds one line that sources the tracked config, and only if it is missing. It also creates an empty `~/.gitconfig` if there is none, so that `git config --global` never writes into the tracked `~/.config/git/config`.
- **Why:** `~/.gitconfig` holds the user's identity. The others hold machine-specific settings and packages.
- **Enforced by:** `setup.sh`, `tests/setup-script.sh`
- **Source:** #156, #157, #173, #284

### ARCH-5: Packages work independently
- **Rule:** A package must not need another package's files to be deployed. Where Claude and Copilot need the same guard, each has its own copy, and the copies are kept in sync.
- **Why:** `--no-claude` deploys everything except the `claude` package.
- **Enforced by:** `tests/hooks.sh` (guard parity)
- **Source:** #15, #263, #264, #265

### ARCH-6: tmux is the only multiplexer
- **Rule:** Pane navigation, agent scripts and agent state support tmux only. Agent scripts exit with an error outside it.
- **Why:** herdr was replaced by herdr-core, which runs on target machines, not on this one.
- **Enforced by:** `tests/tmux.sh`
- **Source:** #255

### ARCH-7: Agents report their state through one interface
- **Rule:** Agents report with `~/.tmux/scripts/agent-report`, which stores the state in tmux pane options. The status bar, picker and cleanup read only those options. Supporting another agent means adding a hook that calls the script. There is no daemon.
- **Why:** The interface does not depend on the agent.
- **Enforced by:** `tests/hooks.sh`, `tests/tmux.sh`
- **Source:** #179, #181

### ARCH-8: Shell and editor features are native
- **Rule:** zsh autosuggestions and syntax highlighting, and the nvim, vim and tmux plugins, are code in this repository. No plugin managers and no third-party plugins.
- **Why:** No third-party code runs in the shell or editor, and a deploy works offline. For zsh also: the same code runs on macOS and Linux, with no lookups in Homebrew or `/usr/share`.
- **Enforced by:** `tests/zsh-plugins.sh` (zsh), review
- **Source:** #33, #48, #198

### ARCH-9: Linux and macOS are both supported
- **Rule:** Shared config works on both. Platform-specific parts are guarded by an OS check.
- **Known limit:** The test suite has only been recorded as run on Fedora.
- **Why:** The user works on both.
- **Enforced by:** review
- **Source:** #42, #149, #185, #198

## Local decisions
Equally binding, in the `## Decisions` section of each file:
[bash](../stow_modules/bash/AGENTS.md),
[claude](../stow_modules/claude/AGENTS.md),
[copilot](../stow_modules/copilot/AGENTS.md),
[git](../stow_modules/git/AGENTS.md),
[homebrew](../stow_modules/homebrew/AGENTS.md),
[nvim](../stow_modules/nvim/AGENTS.md),
[tmux](../stow_modules/tmux/AGENTS.md),
[vibe](../stow_modules/vibe/AGENTS.md),
[vim](../stow_modules/vim/AGENTS.md),
[zsh](../stow_modules/zsh/AGENTS.md),
[tests](../tests/AGENTS.md)
