# Architecture decisions

Binding rules across packages: structure, components and boundaries. See also [design](design.md) and [security](security.md).
The Rules in [`AGENTS.md`](../AGENTS.md) apply too and are not repeated here.

To change a decision: get approval first, then edit it here in the same PR as the code.

- **GNU Stow deploys everything:** dotfiles reach `$HOME` as symlinks made by GNU Stow, run through `setup.sh`. Directories are linked as a whole where possible, not file by file. Exception: `~/.claude`, `~/.copilot` and `~/.vibe` are always real directories with links inside, because these tools write secrets and state there, which must not land in this repository.
- **One package per tool, discovered automatically:** each directory directly under `stow_modules/` is a Stow package that mirrors its layout in `$HOME`. `setup.sh` finds packages itself, so there is no package list to maintain or go stale.
- **The deploy contract is the public API:** the `setup.sh` CLI and flags, the package names and the deployed paths in `$HOME`. SemVer applies to these, which keeps version bumps conservative; the bump rules are in [`AGENTS.md`](../AGENTS.md).
- **Entry-point files belong to the user:** `~/.zshrc`, `~/.tmux.conf`, `~/.gitconfig` and `~/.Brewfile` are not tracked: `~/.gitconfig` holds the user's identity, the others hold machine-specific settings and packages. For zsh and tmux, `setup.sh deploy` adds one line that sources the tracked config, and only if it is missing. It also creates an empty `~/.gitconfig` if there is none, so that `git config --global` never writes into the tracked `~/.config/git/config`.
- **Packages work independently:** a package must not need another package's files to be deployed, because `--no-claude` deploys everything except the `claude` package. Where Claude and Copilot need the same guard, each has its own copy, and the copies are kept in sync.
- **tmux is the only multiplexer:** pane navigation, agent scripts and agent state support tmux only. Agent scripts exit with an error outside it. herdr was replaced by herdr-core, which runs on target machines, not on this one.
- **One interface for agent state:** agents report with `~/.tmux/scripts/agent-report`, which stores the state in tmux pane options. The status bar, picker and cleanup read only those options. The interface does not depend on the agent: supporting another one means adding a hook that calls the script. There is no daemon.
- **Native shell and editor features:** zsh autosuggestions and syntax highlighting, and the nvim, vim and tmux plugins, are code in this repository. No plugin managers and no third-party plugins, so no third-party code runs in the shell or editor, and a deploy works offline. For zsh, the same code runs on macOS and Linux, with no lookups in Homebrew or `/usr/share`.
- **Linux and macOS:** the user works on both, so shared config works on both. Platform-specific parts are guarded by an OS check.
  - Known limit: the test suite has only been recorded as run on Fedora.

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
