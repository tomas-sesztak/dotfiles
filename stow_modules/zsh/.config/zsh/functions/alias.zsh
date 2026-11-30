# ensure ls support colors
alias ls="ls --color"
alias l="ls -lah"

# tree shows all files
alias tree="tree -a -I '.git'"

# editors
alias n="nvim"
alias v="vim"

# git
alias ga="git add"
alias ga.="git add ."
alias gae="git add -e"
alias gae.="git add -e ."
alias gap="git add -p"
alias gap.="git add -p ."

alias gc="git commit -m"

alias gs="git status"

alias gd="git diff"
alias gds="git diff --staged"

alias gp="git pull"
alias gpr="git pull --recurse-submodules"

# github cli
alias ghic="gh issue create"
alias ghil="gh issue list"
alias ghie="gh issue edit"

# tmux
alias tmux="tmux attach -t ${USER} || tmux new -s ${USER}"
alias tks="command tmux kill-server"
