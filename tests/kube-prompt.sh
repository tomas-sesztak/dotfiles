#!/usr/bin/env bash
# zsh snippets are single-quoted on purpose
# shellcheck disable=SC2016
# shellcheck source=lib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh"

FUNCS="$MODULES/zsh/.config/zsh/functions"
export LC_ALL=C.UTF-8 TERM=xterm-256color
unset KUBECONFIG
cd "$SANDBOX" || exit 1

run() {
	limited zsh -f -c 'source "$1/kube.zsh"; source "$1/prompt.zsh"
		strip() { sed $'"'"'s/\e\[[0-9;]*m//g'"'"'; }
		show() { _prompt_kube_update; print -rP -- "$_PROMPT_KUBE_INFO" | strip; }
		eval "$2"' _ "$FUNCS" "$1" 2>&1
}

# config <file> <current-context> [server]
config() {
	{
		echo 'apiVersion: v1'
		echo 'clusters:'
		echo '- cluster:'
		echo "    server: ${3:-https://localhost:8443}"
		echo '  name: c'
		echo "current-context: $2"
	} >"$1"
}

# check <name> <expected> <current-context> [server]
check() {
	config cfg "$3" "${4:-}"
	assert_eq "$1" "$2" "$(KUBECONFIG=cfg run show)"
}

assert_eq "no kubeconfig" "" "$(run show)"
assert_eq "missing file" "" "$(KUBECONFIG=nope run show)"
check "empty context" "" '""'
check "plain context" "⎈ minikube" minikube
check "double-quoted context" "⎈ my ctx" '"my ctx"'
check "single-quoted context" "⎈ ctx" "'ctx'"
arn=arn:aws:eks:eu-west-1:1234:cluster/prod
check "EKS ARN" "⎈ $arn" "$arn"
check "percent is literal" '⎈ a%nb%%c' 'a%nb%%c'

oc=my-ns/api-prod-cluster-example-com:6443/me
check "OpenShift" "⎈ prod-cluster/my-ns" "$oc" https://api.prod-cluster.example.com:6443
check "OpenShift, other server" "⎈ prod-cluster-example-com/my-ns" "$oc" https://api.other.com:6443
check "OpenShift, no namespace" "⎈ prod-cluster" "${oc#my-ns}" https://api.prod-cluster.example.com:6443
check "OpenShift, IP host" "⎈ 10-0-0-1/ns" ns/10-0-0-1:6443/me https://10.0.0.1:6443

mkdir -p "$HOME/.kube"
config "$HOME/.kube/config" home
config one first
config two second
config empty '""'
assert_eq "default path" "⎈ home" "$(run show)"
assert_eq "empty KUBECONFIG" "⎈ home" "$(KUBECONFIG='' run show)"
assert_eq "KUBECONFIG overrides default" "" "$(KUBECONFIG=empty run show)"
assert_eq "first file wins" "⎈ first" "$(KUBECONFIG=one:two run show)"
assert_eq "unset files skipped" "⎈ second" "$(KUBECONFIG=nope::empty:two run show)"

export KUBECONFIG=cfg
config cfg before
assert_eq "context switch and removal" '⎈ before|⎈ switched||' \
	"$(run '_prompt_kube_update; show; sed -i.bak s/before/switched/ cfg; _prompt_kube_update; show; rm cfg; _prompt_kube_update; show' | tr '\n' '|')"

config cfg ctx
assert_eq "unchanged file not re-parsed" cached \
	"$(run '_prompt_kube_update; _PROMPT_KUBE_INFO=cached; show')"
assert_eq "touched file re-parsed" "⎈ ctx" \
	"$(run '_prompt_kube_update; _PROMPT_KUBE_INFO=cached; touch -t 200001010000 cfg; _prompt_kube_update; show')"

prompt='_prompt_precmd; print -P -- "$PROMPT" | strip | grep @'
out=$(run "$prompt")
assert_contains "prompt outside git" ":$SANDBOX ⎈ ctx" "$out"
git init -q -b trunk repo
cd repo || exit 1
out=$(KUBECONFIG=../cfg run "$prompt")
assert_contains "prompt in git" "/repo λ:trunk ⎈ ctx" "$out"
touch new
out=$(KUBECONFIG=../cfg run "$prompt")
assert_contains "prompt with git status" "] ⎈ ctx" "$out"
out=$(KUBECONFIG=nope run "$prompt")
assert_not_contains "no context, no symbol" "⎈" "$out"
config ../cfg '$(echo x)`echo y`'
out=$(KUBECONFIG=../cfg run "$prompt")
assert_contains "no command substitution" '⎈ $(echo x)`echo y`' "$out"
