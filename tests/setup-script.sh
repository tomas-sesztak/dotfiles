#!/usr/bin/env bash
# shellcheck source=lib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh"

SETUP="$REPO_ROOT/setup.sh"

fresh_home() {
	HOME="$(mktemp -d "$SANDBOX/home.XXXXXX")"
}

links_to() {
	[[ -L "$1" && "$1" -ef "$2" ]]
}

real_dir() {
	[[ -d "$1" && ! -L "$1" ]]
}

absent() {
	[[ ! -e "$1" && ! -L "$1" ]]
}

assert_deployed() {
	assert_true ".vimrc" links_to "$HOME/.vimrc" "$MODULES/vim/.vimrc"
	assert_true ".vim" links_to "$HOME/.vim" "$MODULES/vim/.vim"
	assert_true ".bashrc" links_to "$HOME/.bashrc" "$MODULES/bash/.bashrc"
	assert_true ".tmux" links_to "$HOME/.tmux" "$MODULES/tmux/.tmux"
	assert_true ".claude is real" real_dir "$HOME/.claude"
	assert_true ".claude/settings.json" links_to "$HOME/.claude/settings.json" "$MODULES/claude/.claude/settings.json"
	assert_true ".claude/agents" links_to "$HOME/.claude/agents" "$MODULES/claude/.claude/agents"
	assert_true ".copilot is real" real_dir "$HOME/.copilot"
	assert_true ".copilot/settings.json" links_to "$HOME/.copilot/settings.json" "$MODULES/copilot/.copilot/settings.json"
	assert_true ".copilot/hooks" links_to "$HOME/.copilot/hooks" "$MODULES/copilot/.copilot/hooks"
	assert_true ".vibe is real" real_dir "$HOME/.vibe"
	assert_true ".vibe/config.toml" test "$HOME/.vibe/config.toml" -ef "$MODULES/vibe/.vibe/config.toml"
	assert_true ".vibe/AGENTS.md" test "$HOME/.vibe/AGENTS.md" -ef "$MODULES/vibe/.vibe/AGENTS.md"
	assert_true ".vibe/agents/release.toml" test "$HOME/.vibe/agents/release.toml" -ef "$MODULES/vibe/.vibe/agents/release.toml"
	assert_true ".Brewfile_dotfiles" links_to "$HOME/.Brewfile_dotfiles" "$MODULES/homebrew/.Brewfile_dotfiles"
	assert_true ".config/nvim" links_to "$HOME/.config/nvim" "$MODULES/nvim/.config/nvim"
	assert_true ".config/git/ignore" test "$HOME/.config/git/ignore" -ef "$MODULES/git/.config/git/ignore"
	assert_true ".config/git/config" test "$HOME/.config/git/config" -ef "$MODULES/git/.config/git/config"
	# stow folds these at ~/.config/zsh, so the link sits one level up
	assert_true ".config/zsh/functions" test "$HOME/.config/zsh/functions" -ef "$MODULES/zsh/.config/zsh/functions"
	assert_true ".config/zsh/completions" test "$HOME/.config/zsh/completions" -ef "$MODULES/zsh/.config/zsh/completions"
}

source_lines() {
	grep -cF "$2" "$1"
}

ZSH_INIT="functions/init/init.zsh"
TMUX_INIT=".tmux/tmux.conf"

fresh_home
assert_status "deploy" 0 "$SETUP" deploy
assert_deployed
assert_true "AGENTS.md not deployed" absent "$HOME/AGENTS.md"
assert_true "creates .gitconfig" test -f "$HOME/.gitconfig"
assert_eq "skips Claude's first-run setup" true "$(jq .hasCompletedOnboarding "$HOME/.claude.json")"
assert_eq ".claude.json is private" "-rw-------" "$(find "$HOME/.claude.json" -ls | grep -oE -- '-[rwx-]{9}' | head -n 1)"
(unset GIT_CONFIG_GLOBAL XDG_CONFIG_HOME && git config --global user.name test)
assert_contains "identity goes to .gitconfig" "name = test" "$(cat "$HOME/.gitconfig")"
assert_not_contains "identity stays out of the tracked config" "[user]" "$(cat "$MODULES/git/.config/git/config")"
assert_eq ".zshrc source line" 1 "$(source_lines "$HOME/.zshrc" "$ZSH_INIT")"
assert_eq ".tmux.conf source line" 1 "$(source_lines "$HOME/.tmux.conf" "$TMUX_INIT")"

assert_status "redeploy" 0 "$SETUP" deploy
assert_deployed
assert_eq "redeploy keeps one .zshrc line" 1 "$(source_lines "$HOME/.zshrc" "$ZSH_INIT")"
assert_eq "redeploy keeps one .tmux.conf line" 1 "$(source_lines "$HOME/.tmux.conf" "$TMUX_INIT")"

assert_contains "redeploy keeps .gitconfig" "name = test" "$(cat "$HOME/.gitconfig")"

assert_status "undeploy" 0 "$SETUP" undeploy
for path in .vimrc .vim .bashrc .tmux .copilot/settings.json .claude/settings.json .vibe/config.toml .Brewfile_dotfiles .config/nvim .config/git/ignore .config/git/config .config/zsh/functions; do
	assert_true "undeploy removes $path" absent "$HOME/$path"
done

fresh_home
printf 'export KEEP=1\n' >"$HOME/.zshrc"
printf 'set -g mouse on\n' >"$HOME/.tmux.conf"
"$SETUP" deploy >/dev/null
assert_contains "keeps .zshrc content" "export KEEP=1" "$(cat "$HOME/.zshrc")"
assert_contains "keeps .tmux.conf content" "set -g mouse on" "$(cat "$HOME/.tmux.conf")"
assert_eq "appends to .zshrc" 1 "$(source_lines "$HOME/.zshrc" "$ZSH_INIT")"
assert_eq "appends to .tmux.conf" 1 "$(source_lines "$HOME/.tmux.conf" "$TMUX_INIT")"

fresh_home
printf 'linked\n' >"$HOME/old-target"
ln -s "$HOME/old-target" "$HOME/.zshrc"
ln -s "$HOME/old-target" "$HOME/.tmux.conf"
"$SETUP" deploy >/dev/null
assert_true "stale .zshrc link replaced" test ! -L "$HOME/.zshrc"
assert_true "stale .tmux.conf link replaced" test ! -L "$HOME/.tmux.conf"
assert_eq "stale link target untouched" linked "$(cat "$HOME/old-target")"
assert_eq "new .zshrc has source line" 1 "$(source_lines "$HOME/.zshrc" "$ZSH_INIT")"

fresh_home
"$SETUP" deploy --no-claude >/dev/null
assert_true "--no-claude skips ~/.claude" absent "$HOME/.claude"
assert_true "--no-claude skips ~/.claude.json" absent "$HOME/.claude.json"
assert_true "--no-claude deploys the rest" links_to "$HOME/.vimrc" "$MODULES/vim/.vimrc"

fresh_home
"$SETUP" deploy >/dev/null
"$SETUP" undeploy --no-claude >/dev/null
assert_true "undeploy --no-claude keeps ~/.claude" links_to "$HOME/.claude/settings.json" "$MODULES/claude/.claude/settings.json"
assert_true "undeploy --no-claude removes the rest" absent "$HOME/.vimrc"

fresh_home
"$SETUP" deploy >/dev/null
printf 'secret\n' >"$HOME/.claude/.credentials.json"
printf '{"userID": "mine"}\n' >"$HOME/.claude.json"
"$SETUP" deploy >/dev/null
assert_eq "existing .claude.json is kept" '{"userID": "mine"}' "$(cat "$HOME/.claude.json")"
"$SETUP" undeploy >/dev/null
assert_eq "state survives redeploy and undeploy" secret "$(cat "$HOME/.claude/.credentials.json")"

# a clone, because this writes state into the package dirs
fresh_home
clone="$SANDBOX/clone"
git clone -q "$REPO_ROOT" "$clone"
cp "$SETUP" "$clone/setup.sh"
for name in claude copilot vibe; do
	ln -s "$clone/stow_modules/$name/.$name" "$HOME/.$name"
	mkdir "$HOME/.$name/sessions"
	printf 'secret\n' >"$HOME/.$name/.token"
done
assert_status "folded state dirs deploy" 0 "$clone/setup.sh" deploy
for name in claude copilot vibe; do
	assert_true "unfolds ~/.$name" real_dir "$HOME/.$name"
	assert_eq "moves $name state" secret "$(cat "$HOME/.$name/.token")"
	assert_true "moves $name state dir" real_dir "$HOME/.$name/sessions"
	assert_true "no $name state left in the repo" absent "$clone/stow_modules/$name/.$name/.token"
done
assert_true "unfolded dir links tracked files" links_to "$HOME/.claude/settings.json" "$clone/stow_modules/claude/.claude/settings.json"
assert_eq "no tracked file moved" "" "$(git -C "$clone" status --porcelain -- stow_modules)"

fresh_home
"$SETUP" deploy >/dev/null
mkdir -p "$HOME/Documents" "$SANDBOX/outside"
rel_modules="$(python3 -c 'import os, sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' "$MODULES" "$HOME/.config")"
ln -s "$rel_modules/gone/.config/gone" "$HOME/.config/gone"
ln -s "$MODULES/gone/.gone" "$HOME/.gone"
ln -s "$SANDBOX/outside/missing" "$HOME/.config/foreign"
ln -s "$MODULES/gone/x" "$HOME/Documents/x"
output=$("$SETUP" deploy)
assert_true "prunes dangling relative repo link" absent "$HOME/.config/gone"
assert_true "prunes dangling absolute repo link" absent "$HOME/.gone"
assert_contains "reports pruned link" "removed dangling link: ~/.gone" "$output"
assert_true "keeps dangling non-repo link" test -L "$HOME/.config/foreign"
assert_true "skips unscanned dirs" test -L "$HOME/Documents/x"
assert_deployed

fresh_home
printf 'mine\n' >"$HOME/.vimrc"
assert_status "conflict fails" 1 "$SETUP" deploy
assert_eq "conflict keeps the real file" mine "$(cat "$HOME/.vimrc")"

fresh_home
mkdir -p "$HOME/.config/git"
head -n 1 "$MODULES/git/.config/git/ignore" >"$HOME/.config/git/ignore"
assert_status "redundant git ignore deploys" 0 "$SETUP" deploy
assert_true "redundant git ignore replaced" links_to "$HOME/.config/git/ignore" "$MODULES/git/.config/git/ignore"

fresh_home
mkdir -p "$HOME/.config/git"
{
	cat "$MODULES/git/.config/git/ignore"
	echo mine
} >"$HOME/.config/git/ignore"
assert_status "custom git ignore conflicts" 1 "$SETUP" deploy
assert_contains "custom git ignore kept" mine "$(cat "$HOME/.config/git/ignore")"

fresh_home
assert_status "no arguments" 1 "$SETUP"
assert_status "unknown argument" 1 "$SETUP" bogus
assert_status "two actions" 1 "$SETUP" deploy undeploy
assert_true "bad arguments change nothing" absent "$HOME/.vimrc"

path_dir="$SANDBOX/nostow"
mkdir "$path_dir"
for tool in bash dirname basename; do
	ln -s "$(command -v "$tool")" "$path_dir/$tool"
done
output=$(PATH="$path_dir" "$SETUP" deploy 2>&1)
assert_contains "missing stow" "GNU Stow is not installed" "$output"
