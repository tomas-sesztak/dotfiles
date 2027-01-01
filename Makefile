SHELL := bash

SH_FILES := $(sort setup.sh $(wildcard tests/*.sh) $(shell git ls-files '*.sh' 'stow_modules/tmux/.tmux/scripts/*'))
ZSH_FILES := $(shell git ls-files '*.zsh')
JSON_FILES := $(shell git ls-files '*.json')
TOML_FILES := $(shell git ls-files '*.toml')

define require
@for tool in $(1); do \
	command -v $$tool >/dev/null || { echo "missing tool: $$tool" >&2; exit 1; }; \
done
endef

# runs every script even after a failure
define run_tests
@rc=0; for name in $(1); do bash tests/$$name.sh || rc=1; done; exit $$rc
endef

.DEFAULT_GOAL := help
.PHONY: help test lint unit integration

help: ## list targets
	@awk -F':.*## ' '/^[a-z-]+:.*## /{printf "  %-12s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

test: lint unit integration ## lint + unit + integration

lint: ## syntax checks, shellcheck, JSON and TOML parsing
	$(call require,zsh bash shellcheck jq python3)
	@for f in $(ZSH_FILES); do zsh -n "$$f" || exit 1; done
	@for f in $(SH_FILES); do bash -n "$$f" || exit 1; done
	@shellcheck -x -P SCRIPTDIR $(SH_FILES)
	@for f in $(JSON_FILES); do jq empty "$$f" || exit 1; done
	@python3 -c 'import sys, tomllib; [tomllib.load(open(f, "rb")) for f in sys.argv[1:]]' $(TOML_FILES)
	@echo "lint: ok"

unit: ## agent hook, secret scan, guard and shell function tests
	$(call require,bash zsh jq git gitleaks)
	$(call run_tests,guard sanitize hooks brew update-check version dotfiles-update zsh-plugins kube-prompt git-prompt git-hook)

integration: ## setup.sh, tmux, nvim and vim in a temp HOME
	$(call require,bash zsh git jq stow tmux nvim vim python3)
	$(call run_tests,setup-script tmux editors)
