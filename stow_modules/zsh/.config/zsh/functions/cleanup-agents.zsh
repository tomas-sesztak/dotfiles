function cleanup-agents {
	local -a opt_dry_run opt_help
	zparseopts -D -E -- n=opt_dry_run -dry-run=opt_dry_run h=opt_help -help=opt_help
	if (( $? )) || (( $#opt_help )); then
		cleanup-agents-help
		return 1
	fi

	local -a dry_run_arg
	(( $#opt_dry_run )) && dry_run_arg=(1)

	if [ -n "$TMUX" ]; then
		_cleanup-agents-tmux "${dry_run_arg[@]}"
	else
		echo "cleanup-agents: must be run from inside tmux" >&2
		return 1
	fi
}

function cleanup-agents-help {
	cat <<-EOF
	Usage: cleanup-agents [-n]

	  Close tmux windows for agents running in git worktrees of the
	  current repo (never the main checkout) that are done with their task
	  and have no uncommitted changes (untracked files count as dirty too).
	  Closing also removes the git worktree checkout; the branch itself is
	  left behind. Must be run from inside tmux (\$TMUX set); errors
	  otherwise.

	  Uses the agent state reported by the claude/copilot hooks: a window is
	  closable once every live agent pane is idle or done and no \`claude\`,
	  \`copilot\` or \`node\` process without reported state runs in it.

	  -n, --dry-run   Print what would be closed/removed without doing it.
	  -h, --help      Show this help.
	EOF
}
