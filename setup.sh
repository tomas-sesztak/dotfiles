#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
MODULES_DIR="$SCRIPT_DIR/stow_modules"

usage() {
	echo "Usage: $(basename "$0") [deploy|undeploy] [--no-claude]" >&2
	echo "  deploy      - stow all packages into \$HOME (restow if already deployed)" >&2
	echo "  undeploy    - unstow all packages from \$HOME" >&2
	echo "  --no-claude - skip the claude package (avoids unlinking ~/.claude, e.g. during testing)" >&2
}

action=""
no_claude=0
for arg in "$@"; do
	case "$arg" in
	--no-claude) no_claude=1 ;;
	deploy | undeploy)
		if [[ -n "$action" ]]; then
			usage
			exit 1
		fi
		action="$arg"
		;;
	*)
		usage
		exit 1
		;;
	esac
done

if [[ -z "$action" ]]; then
	usage
	exit 1
fi

case "$action" in
deploy) stow_flag="-R" ;;
undeploy) stow_flag="-D" ;;
esac

if ! command -v stow &>/dev/null; then
	echo "Error: GNU Stow is not installed. Install it and re-run." >&2
	exit 1
fi

packages=()
for entry in "$MODULES_DIR"/*/; do
	name="$(basename "$entry")"
	[[ "$no_claude" -eq 1 && "$name" == "claude" ]] && continue
	packages+=("$name")
done

if [[ ${#packages[@]} -eq 0 ]]; then
	echo "No packages found in $MODULES_DIR; nothing to do."
	exit 0
fi

normalize_path() {
	local part out=""
	local IFS=/
	for part in $1; do
		case "$part" in
		"" | .) ;;
		..) out="${out%/*}" ;;
		*) out="$out/$part" ;;
		esac
	done
	echo "${out:-/}"
}

# scans only $HOME and package-mirrored dirs, depth 1; $HOME can be huge
prune_dangling_links() {
	local repo dir real link target
	repo="$(cd -P "$SCRIPT_DIR" && pwd)"
	{
		echo "$HOME"
		(cd "$MODULES_DIR" && find . -mindepth 2 -type d) | while IFS= read -r rel; do
			rel="${rel#./}"
			echo "$HOME/${rel#*/}"
		done
	} | sort -u | while IFS= read -r dir; do
		[[ -d "$dir" ]] || continue
		real="$(cd -P "$dir" && pwd)"
		[[ "$real/" == "$repo/"* ]] && continue
		for link in "$dir"/.* "$dir"/*; do
			[[ -L "$link" && ! -e "$link" ]] || continue
			target="$(readlink "$link")"
			[[ "$target" == /* ]] || target="$real/$target"
			[[ "$(normalize_path "$target")/" == "$repo/"* ]] || continue
			rm "$link"
			echo "removed dangling link: ~${link#"$HOME"}"
		done
	done
}

# Claude Code creates this file itself; a leftover copy would make stow abort the whole deploy
drop_redundant_git_ignore() {
	local target="$HOME/.config/git/ignore"
	local source="$MODULES_DIR/git/.config/git/ignore"
	local status=0

	# -ef: with a folded ~/.config/git the target is the repo file itself
	[[ -f "$target" && ! -L "$target" && ! "$target" -ef "$source" ]] || return 0
	grep -qvxFf "$source" "$target" || status=$?
	[[ "$status" -eq 1 ]] || return 0
	rm "$target"
	echo "removed ~/.config/git/ignore: all its lines are in the git package"
}

# without ~/.gitconfig, `git config --global` would write the identity into the tracked config
ensure_gitconfig() {
	local gitconfig="$HOME/.gitconfig"

	[[ ! -e "$gitconfig" && ! -L "$gitconfig" ]] || return 0
	: >"$gitconfig"
	echo "created empty ~/.gitconfig"
}

# these tools write secrets and state next to their config; a link to the whole dir would put them in the repo
keep_state_dirs_real() {
	local name source target tracked entry
	for name in claude copilot vibe; do
		[[ " ${packages[*]} " == *" $name "* ]] || continue
		source="$MODULES_DIR/$name/.$name"
		target="$HOME/.$name"
		if [[ ! -L "$target" ]]; then
			[[ -e "$target" ]] || mkdir -m 700 "$target"
			continue
		fi
		[[ "$target" -ef "$source" ]] || continue

		tracked="$(cd "$source" && git ls-files | cut -d/ -f1 | sort -u)"
		[[ -n "$tracked" ]] || {
			echo "Error: cannot tell which files in $source are tracked" >&2
			exit 1
		}
		rm "$target"
		mkdir -m 700 "$target"
		for entry in "$source"/.* "$source"/*; do
			case "${entry##*/}" in . | ..) continue ;; esac
			grep -qxF -- "${entry##*/}" <<<"$tracked" || mv -- "$entry" "$target/"
		done
		echo "made ~/.$name a real directory"
	done
}

# without this flag, Claude Code's first start asks for a theme although settings.json has one
ensure_claude_onboarded() {
	local state="$HOME/.claude.json"

	[[ " ${packages[*]} " == *" claude "* ]] || return 0
	[[ ! -e "$state" && ! -L "$state" ]] || return 0
	(umask 077 && echo '{"hasCompletedOnboarding": true}' >"$state")
	echo "created ~/.claude.json: skips Claude Code's first-run setup"
}

if [[ "$action" == "deploy" ]]; then
	prune_dangling_links
	keep_state_dirs_real
	drop_redundant_git_ignore
	ensure_gitconfig
	ensure_claude_onboarded
fi

# per-package agent docs stay in the repo
stow "$stow_flag" --ignore='^AGENTS\.md' -t "$HOME" -d "$MODULES_DIR" "${packages[@]}"
echo "${action}ed: ${packages[*]}"

ensure_zshrc_sources_init() {
	local zshrc="$HOME/.zshrc"
	local init="$MODULES_DIR/zsh/.config/zsh/functions/init/init.zsh"

	# ~/.zshrc used to be stowed; drop the leftover link so it becomes a user-owned file
	if [[ -L "$zshrc" ]]; then
		rm "$zshrc"
		echo "removed stale ~/.zshrc symlink"
	fi

	if [[ -f "$zshrc" ]] && grep -qF "$init" "$zshrc"; then
		return
	fi

	printf '\n# this initializes the dotfiles, should be the last line\nsource "%s"\n' "$init" >>"$zshrc"
	echo "added init.zsh source line to ~/.zshrc"
}

if [[ "$action" == "deploy" && " ${packages[*]} " == *" zsh "* ]]; then
	ensure_zshrc_sources_init
fi

ensure_tmux_conf_sources_config() {
	local tmux_conf="$HOME/.tmux.conf"
	local config="$MODULES_DIR/tmux/.tmux/tmux.conf"

	# ~/.tmux.conf used to be stowed; drop the leftover link so it becomes a user-owned file
	if [[ -L "$tmux_conf" ]]; then
		rm "$tmux_conf"
		echo "removed stale ~/.tmux.conf symlink"
	fi

	if [[ -f "$tmux_conf" ]] && grep -qF "$config" "$tmux_conf"; then
		return
	fi

	printf '\n# this initializes the dotfiles\nsource-file "%s"\n' "$config" >>"$tmux_conf"
	echo "added tmux.conf source line to ~/.tmux.conf"
}

if [[ "$action" == "deploy" && " ${packages[*]} " == *" tmux "* ]]; then
	ensure_tmux_conf_sources_config
fi
