zmodload -F zsh/stat b:zstat

# Sets _PROMPT_KUBE_INFO from kubeconfig; offline, re-parsed only when a file changes
_prompt_kube_update() {
  emulate -L zsh
  setopt extended_glob

  local -a files=(${(s.:.)KUBECONFIG})
  (( $#files )) || files=("$HOME/.kube/config")

  local file key=""
  local -A st
  for file in $files; do
    st=()
    zstat -H st "$file" 2>/dev/null
    key+="$file:$st[mtime]:$st[size]:$st[inode];"
  done
  [[ $key == "$_PROMPT_KUBE_KEY" ]] && return
  typeset -g _PROMPT_KUBE_KEY=$key _PROMPT_KUBE_INFO=""

  local line value context=""
  local -a servers
  for file in $files; do
    [[ -f $file && -r $file ]] || continue
    for line in "${(@f)$(<$file)}"; do
      case $line in
        current-context:*) [[ -z $context ]] || continue ;;
        [[:blank:]]##server:*) ;;
        *) continue ;;
      esac
      value=${${line#*:}//[[:cntrl:]]/}
      value=${${value##[[:blank:]]#}%%[[:blank:]]#}
      [[ $value == (\"*\"|\'*\') ]] && value=${value[2,-2]}
      if [[ $line == current-context:* ]]; then
        context=$value
      else
        servers+=("${${value#*://}%%/*}")
      fi
    done
  done
  [[ -n $context ]] || return

  # OpenShift: namespace/api-host:port/user, with the host's dots turned into dashes
  if [[ $context == [^/]#/[^/]##:<->/* ]]; then
    local namespace=${context%%/*} address=${${context#*/}%%/*} cluster server
    cluster=${${address%:*}#api-}
    for server in $servers; do
      if [[ $server == api.* && ${server//./-} == "$address" ]]; then
        cluster=${${${server%:*}#api.}%%.*}
        break
      fi
    done
    context=$cluster${namespace:+/$namespace}
  fi

  _PROMPT_KUBE_INFO=$'%F{#7aa2f7}⎈%f '"%F{#c0caf5}${context//\%/%%}%f"
}
