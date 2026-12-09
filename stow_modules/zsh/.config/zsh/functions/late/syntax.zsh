# Minimal syntax highlighting; sourced last so it sees every widget
[[ -t 1 ]] || return

autoload -Uz add-zle-hook-widget

function _synhl_update() {
  setopt localoptions noequals
  region_highlight=( ${region_highlight:#*memo=synhl*} )
  _synhl_parse "$BUFFER" 0
  return 0
}

# $1: text, $2: its offset in BUFFER
function _synhl_parse() {
  local text=$1 tok style prefix
  integer off=$2 start pos=0 cmdpos=1
  for tok in ${(Z+c+)text}; do
    prefix=${text:$pos}
    prefix=${prefix%%${~${(b)tok}}*}
    start=$(( pos + $#prefix ))
    pos=$(( start + $#tok ))
    style=
    case $tok in
      ('|'|'||'|'&&'|';'|'&'|'|&'|'('|'{'|$'\n') style=fg=blue; cmdpos=1 ;;
      ('#'*) style=fg=8 ;;
      (*)
        if (( cmdpos )); then
          case $tok in
            ([[:alpha:]_]*=*) ;;
            (sudo|command|builtin|exec|noglob|time|nocorrect) style=fg=green ;;
            (*)
              cmdpos=0
              if whence -- ${(Q)tok} >/dev/null; then style=fg=green; else style=fg=red,bold; fi
              ;;
          esac
        elif [[ $tok == (\'*|\"*|\$\'*) ]]; then
          style=fg=yellow
        fi
        ;;
    esac
    [[ -z $style ]] || region_highlight+=( "$(( off + start )) $(( off + pos )) $style,memo=synhl" )
    _synhl_subst "$tok" $(( off + start ))
  done
}

# Recurse into $(…), `…`, <(…) >(…) =(…) inside a token; unclosed runs to token end
function _synhl_subst() {
  local tok=$1 c q
  integer off=$2 n=$#tok i=1 j
  while (( i <= n )); do
    c=$tok[i]
    if [[ -n $q && $q != '"' ]]; then
      if [[ $q == '$' && $c == '\' ]]; then (( i++ ))
      elif [[ $c == "'" ]]; then q=
      fi
      (( i++ )); continue
    fi
    case $c in
      ('\') (( i++ )) ;;
      ("'") [[ -z $q ]] && q="'" ;;
      ('"') if [[ $q == '"' ]]; then q=; else q='"'; fi ;;
      ('$')
        if [[ -z $q && $tok[i+1] == "'" ]]; then
          q='$'; (( i++ ))
        elif [[ $tok[i+1] == '(' && $tok[i+2] != '(' ]]; then
          _synhl_inner $(( i + 2 )); continue
        fi ;;
      ('<'|'>'|'=')
        if (( i == 1 )) && [[ -z $q && $tok[2] == '(' ]]; then
          _synhl_inner 3; continue
        fi ;;
      ('`')
        for (( j = i + 1; j <= n; j++ )); do
          [[ $tok[j] == '\' ]] && { (( j++ )); continue }
          [[ $tok[j] == '`' ]] && break
        done
        _synhl_parse "$tok[i+1,j-1]" $(( off + i ))
        i=j ;;
    esac
    (( i++ ))
  done
}

# Parses tok[$1…matching paren] using _synhl_subst's locals; advances i past it
function _synhl_inner() {
  integer b=$1 depth=1
  local sq=
  for (( j = b; j <= n; j++ )); do
    if [[ -n $sq ]]; then [[ $tok[j] == "'" ]] && sq=; continue; fi
    case $tok[j] in
      ('\') (( j++ )) ;;
      ("'") sq=1 ;;
      ('(') (( depth++ )) ;;
      (')') (( --depth )) || break ;;
    esac
  done
  _synhl_parse "$tok[b,j-1]" $(( off + b - 1 ))
  i=$(( j + 1 ))
}

add-zle-hook-widget line-pre-redraw _synhl_update
