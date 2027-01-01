# dotfiles

Personal dotfiles, deployed to `$HOME` with [GNU Stow](https://www.gnu.org/software/stow/).
Each top-level directory under `stow_modules/` is an auto-discovered Stow package
mirroring its target layout (e.g. `stow_modules/nvim/.config/nvim/` → `~/.config/nvim`).

## Getting started

Requires GNU Stow.

```sh
./setup.sh deploy      # stow all packages into $HOME (safe to re-run; prunes dangling repo links)
./setup.sh undeploy    # remove all symlinks from $HOME
```

## Packages

| Package | Deploys to | Notes |
|---|---|---|
| `bash/` | `~/.bashrc` | Single file; `.bash_profile`, `.bash_logout` and `.bash_history` left unmanaged. |
| `claude/` | `~/.claude` | Config, hooks and agents tracked; runtime/secret state excluded via `.gitignore` allowlist. |
| `copilot/` | `~/.copilot` | Whole directory tracked; `copilot-instructions.md` is maintained separately from Claude's `CLAUDE.md`. |
| `git/` | `~/.config/git/{config,ignore}` | Secret scan before every commit ([below](#secret-scan)) and global gitignore. `~/.gitconfig` stays unmanaged; `setup.sh deploy` creates an empty one if it is missing. It replaces an existing `ignore` only if the package already has all its lines. |
| `homebrew/` | `~/.Brewfile_dotfiles` | Single file; `brew_update` merges it with an optional user-owned `~/.Brewfile` (unique entries) and syncs Homebrew to the result. |
| `nvim/` | `~/.config/nvim` | Whole directory tracked. |
| `tmux/` | `~/.tmux` | Whole directory tracked; `~/.tmux.conf` stays user-owned — `setup.sh deploy` appends a `source-file …/.tmux/tmux.conf` line to it. The status bar shows the checkout's version (`git describe --tags`) and `⬇ dotfiles vX.Y.Z` (the newest release tag) when local `main` does not contain it (fetched in the background at most hourly); run `dotfiles-update` to update, redeploy and see what's new. |
| `vibe/` | `~/.vibe` | Config, global instructions and release agent tracked; runtime/secret state excluded via `.gitignore` allowlist. `~/.vibe` stays a real directory. |
| `vim/` | `~/.vimrc`, `~/.vim` | Whole directory tracked. |
| `zsh/` | `~/.config/zsh/{functions,completions}` | Whole directory tracked; `~/.zshrc` stays user-owned — `setup.sh deploy` appends a `source …/functions/init/init.zsh` line to it. Regenerate completions with `generate_completions`. |

## Secret scan

Every `git commit`, in any repository, is scanned with [gitleaks](https://github.com/gitleaks/gitleaks)
and blocked if it contains a secret or if `gitleaks` is not installed. Requires git 2.54+; older
versions skip the scan without a warning.

For a false positive, add an allowlist to `.gitleaks.toml` in that repository, or put a
`gitleaks:allow` comment on the line.

## Hotkeys

Leader (nvim, vim): `<Space>`. Prefix (tmux): `C-a`. ❌ = not supported/configured.

### Pane & window movement

Same keys everywhere; nvim and vim hand off to the neighbouring tmux pane at the split
edge.

| Action | nvim | vim | tmux |
|---|---|---|---|
| Move focus left | `<C-h>` | `<C-h>` | `<C-h>` |
| Move focus down | `<C-j>` | `<C-j>` | `<C-j>` |
| Move focus up | `<C-k>` | `<C-k>` | `<C-k>` |
| Move focus right | `<C-l>` | `<C-l>` | `<C-l>` |

### Splits & panes

| Action | nvim | vim | tmux |
|---|---|---|---|
| Split vertically | `<leader>sv` | `<leader>sv` | `<prefix> v` |
| Split horizontally | `<leader>sh` | `<leader>sh` | `<prefix> h` |
| Make splits equal size | `<leader>se` | `<leader>se` | ❌ |
| Close current split/pane | `<leader>sx` | `<leader>sx` | ❌ |
| Toggle fullscreen (zoom) pane | ❌ | ❌ | `<prefix> z` |
| Reload config | ❌ | `<leader>r` | `<prefix> r` |

### Tabs, windows & workspaces

| Action | nvim | vim | tmux |
|---|---|---|---|
| Open new tab/window | `<leader>to` | `<leader>to` | ❌ |
| Close current tab | `<leader>tx` | `<leader>tx` | ❌ |
| Go to next tab/workspace | `<leader>tn` | `<leader>tn` | ❌ |
| Go to previous tab/workspace | `<leader>tp` | `<leader>tp` | ❌ |
| Open current buffer in new tab | `<leader>tf` | `<leader>tf` | ❌ |
| Switch to tab/window #1-9 | `<leader>t1` … `<leader>t9` | `<leader>t1` … `<leader>t9` | ❌ |
| Fuzzy window switcher (no match / `alt-enter`: new window, pick git repo dir, `tab` completes typed path) | ❌ | ❌ | `<prefix> w` |
| Fuzzy agent picker (blocked → done → working → idle) | ❌ | ❌ | `<prefix> a` |

### Fuzzy find

| Action | nvim | vim | tmux |
|---|---|---|---|
| File name search | `<leader>ff` | `<leader>ff` | ❌ |
| File content search | `<leader>fs` | `<leader>fs` | ❌ |
| Buffer switcher | `<leader>fb` | `<leader>fb` | ❌ |

### Editing

| Action | nvim | vim | tmux |
|---|---|---|---|
| Exit insert mode | `jk` | `jk` | ❌ |
| Exit visual mode | `jk` | `jk` | ❌ |
| Clear search highlights | `<leader>,` | `<leader>,` | ❌ |
| Increment number | `<leader>+` | `<leader>+` | ❌ |
| Decrement number | `<leader>-` | `<leader>-` | ❌ |

### LSP

| Action | nvim | vim | tmux |
|---|---|---|---|
| Open diagnostic float | `<leader>ds` | ❌ | ❌ |
| Trigger completion (insert mode) | `<C-Space>` | ❌ | ❌ |
| Format buffer | `<leader>cf` | ❌ | ❌ |
| Navigate completion popup (insert mode) | `<C-j>` / `<C-k>` | ❌ | ❌ |

### Shell (zsh)

vi line-editing mode (`bindkey -v`).

| Action | Key |
|---|---|
| Enter normal (vi command) mode | `jk` (from insert mode) |
| Edit command line in `$EDITOR` | `v` (from normal mode) |
| Accept history autosuggestion | `→` / `End` / `<C-e>` (insert mode) |

Fuzzy commands (fzf; args default to `.`):

| Command | Action |
|---|---|
| `fd [path]` | Fuzzy-pick a directory and `cd` into it |
| `ff [path]` | Fuzzy-pick a file by name and open it in `$EDITOR` |
| `fs [pattern]` | Fuzzy-pick a line matching `pattern` (ripgrep) and open its file in `$EDITOR` |

## Testing

Local only. Tests run in a temp `$HOME` with a private tmux server, so they don't touch your real setup.

```sh
make              # list targets
make test         # everything below
make lint         # syntax checks, shellcheck, JSON and TOML parsing
make unit         # guard rules, name sanitizer, agent state hooks, brew_update, update check, zsh plugins, kube and git prompt
make integration  # setup.sh, tmux config and agent scripts, nvim and vim startup
```
