function fork-agent {
	local -a opt_agent opt_worktree opt_command opt_help
	zparseopts -D -E -- a:=opt_agent w:=opt_worktree c:=opt_command h=opt_help -help=opt_help
	if (( $? )) || (( $#opt_help )) || (( ! $#opt_agent )) || (( ! $#opt_worktree )); then
		fork-agent-help
		return 1
	fi

	local agent="${opt_agent[-1]}" worktree_name="${opt_worktree[-1]}"
	local -a command_arg
	(( $#opt_command )) && command_arg=("${opt_command[-1]}")

	if [ -n "$TMUX" ]; then
		_fork-agent-tmux "$agent" "$worktree_name" "${command_arg[@]}"
	else
		echo "fork-agent: must be run from inside tmux" >&2
		return 1
	fi
}

function fork-agent-help {
	cat <<-EOF
	Usage: fork-agent -a <agent> -w <worktree_name> [-c "<command>"]

	  Fork the current git project into a new worktree and start <agent>
	  inside it. Must be run from inside tmux (\$TMUX set); errors otherwise.

	  Creates a plain git worktree at
	  <parent-of-repo>/git-worktrees/<worktree_name> and opens it in a new
	  tmux window (reachable via prefix+<number> or prefix+w), without
	  switching focus to it.

	  -a <agent>          Agent to launch, run directly as a shell command.
	                      When <agent> is "claude" or
	                      "copilot" it is also given a matching session/
	                      display name (-n / --name).
	  -w <worktree_name>  Name for the new git branch/worktree, also used as
	                      the tmux window name.
	  -c <command>        Optional initial prompt, passed as a trailing
	                      argument to <agent> at launch (e.g.
	                      \`claude -n name "<command>"\`).
	  -h, --help          Show this help.
	EOF
}
