typeset -g _DOTFILES_UPDATE_DIR=${${(%):-%x}:A:h}

function dotfiles-update {
	local -a opt_help
	zparseopts -D -E -- h=opt_help -help=opt_help
	if (( $? )) || (( $#opt_help )) || (( $# )); then
		dotfiles-update-help
		return 1
	fi

	local repo=${DOTFILES_REPO:-$(git -C "$_DOTFILES_UPDATE_DIR" rev-parse --show-toplevel 2>/dev/null)}
	[[ -n $repo ]] || {
		echo "dotfiles-update: dotfiles repo not found" >&2
		return 1
	}
	local -a g=(git -C "$repo")

	local old old_ver
	old=$($g rev-parse --verify -q main) || {
		echo "dotfiles-update: no local main branch" >&2
		return 1
	}
	old_ver=$($g describe --tags --always main)

	$g fetch --quiet --tags origin main || {
		echo "dotfiles-update: fetch failed" >&2
		return 1
	}
	if [[ $($g symbolic-ref -q --short HEAD) != main ]]; then
		$g checkout --quiet main || return 1
	fi

	local rewritten=0 dropped
	if $g merge-base --is-ancestor "$old" origin/main; then
		$g merge --quiet --ff-only origin/main || return 1
	else
		rewritten=1
		dropped=$($g log --format='  %h %s' origin/main.."$old")
		$g reset --quiet --keep origin/main || return 1
	fi

	"$repo/setup.sh" deploy || echo "dotfiles-update: deploy failed" >&2

	if command tmux has-session -t "=$USER" 2>/dev/null; then
		command tmux source-file ~/.tmux.conf
		command tmux refresh-client -S 2>/dev/null
	fi

	local new_ver news
	new_ver=$($g describe --tags --always HEAD)
	news=$($g log --no-merges --format='  %h %s' "$old"..HEAD)
	if (( ! rewritten )) && [[ -z $news ]]; then
		echo "dotfiles: already up to date ($new_ver)"
		return 0
	fi

	local summary="dotfiles $old_ver → $new_ver"$'\n'
	if (( rewritten )); then
		summary+=$'\n'"⚠ HISTORY REWRITTEN on origin/main"$'\n'
		summary+="Dropped local commits:"$'\n'"${dropped:-  (none)}"$'\n'
		summary+="Old HEAD: $old (recover: git reset --hard $old)"$'\n'
	fi
	summary+=$'\n'"What's new:"$'\n'"${news:-  (nothing)}"

	if [[ -n $TMUX ]]; then
		# summary goes via env (not format-expanded); the command stays a fixed literal
		command tmux display-popup -E -w 80% -h 80% -T ' dotfiles update ' \
			-e "DOTFILES_SUMMARY=$summary" 'printf "%s\n" "$DOTFILES_SUMMARY" | less -R'
	else
		print -r -- "$summary" | less -R
	fi
}

function dotfiles-update-help {
	cat <<-EOF
	Usage: dotfiles-update

	  Update the dotfiles checkout to origin/main and redeploy. Fast-forwards
	  when possible; if history was rewritten, resets to origin/main anyway
	  (uncommitted changes kept) and warns. Reloads tmux config when the
	  session "\$USER" exists. Shows new commits in less (tmux popup in tmux).

	  -h, --help   Show this help.
	EOF
}
