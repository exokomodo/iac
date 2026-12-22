SHELL := bash
.SHELLFLAGS := -e -o pipefail -c
.DEFAULT_GOAL := help
.NOTPARALLEL:
.ONESHELL:
.PHONY: $(MAKECMDGOALS) # this Makefile is a script runner, not a build system
.SILENT: # use `make SHELL="bash -x"` to see the commands
MAKEFLAGS += --no-print-directory # nested make calls

# Every recipe here is written as a single bash script -- multi-line `if`, shell variables
# that persist across lines -- which only works because of .ONESHELL:. That needs GNU Make
# 3.82+, and macOS ships 3.81 as /usr/bin/make. Fail with the fix instead.
ifeq ($(filter oneshell,$(.FEATURES)),)
$(error GNU Make 3.82+ required, found $(MAKE_VERSION). On macOS: `brew install make` then use `gmake`)
endif

# Every directory under digitalocean/ containing backend.tf is one root module and one
# state file. `main` is the only stack today, so it is the default.
STACK ?= main
TF_DIR := digitalocean/$(STACK)
PLANFILE := planfile.tfplan

EXTRA_TF_ARGS ?=
EXTRA_TFLINT_ARGS ?=
EXTRA_MARKDOWNLINT_ARGS ?=

# Every committed Markdown file. node_modules, .terraform, and .claude are excluded so
# dependency READMEs and agent worktrees are not linted.
MARKDOWN_GLOBS := "**/*.md" "!node_modules" "!.claude" "!**/.terraform"

# Load .env safely (no source/eval) without overwriting already-set shell variables.
define load_dotenv
if [[ -f .env ]]; then
	while IFS= read -r _line || [[ -n "$$_line" ]]; do
		_line="$${_line%$$'\r'}"
		_line="$${_line#"$${_line%%[![:space:]]*}"}"
		[[ -z "$$_line" || "$$_line" == \#* ]] && continue
		if [[ "$$_line" == export[[:space:]]* ]]; then
			_line="$${_line#export}"
			_line="$${_line#"$${_line%%[![:space:]]*}"}"
		fi
		[[ "$$_line" == *=* ]] || continue
		_key="$${_line%%=*}"
		_val="$${_line#*=}"
		_key="$${_key#"$${_key%%[![:space:]]*}"}"
		_key="$${_key%"$${_key##*[![:space:]]}"}"
		[[ "$$_key" =~ ^[A-Za-z_][A-Za-z0-9_]*$$ ]] || continue
		_val="$${_val#"$${_val%%[![:space:]]*}"}"
		_val="$${_val%"$${_val##*[![:space:]]}"}"
		if (( $${#_val} >= 2 )); then
			if [[ "$$_val" == \"*\" || "$$_val" == \'*\' ]]; then
				_val="$${_val:1:$${#_val}-2}"
			fi
		fi
		if [[ -z "$${!_key:-}" ]]; then
			export "$${_key}=$${_val}"
		fi
	done < .env
	unset _line _key _val
fi
endef

define do_s3_env
$(load_dotenv)
export AWS_ACCESS_KEY_ID="$$SPACES_ACCESS_KEY_ID"
export AWS_SECRET_ACCESS_KEY="$$SPACES_SECRET_ACCESS_KEY"
endef

##@ Commands

init: stack-required want-terraform do-auth ## Init terraform
	echo "[$@] $(TF_DIR)"
	$(do_s3_env)

	set +e
	terraform -chdir=$(TF_DIR) init -reconfigure $(EXTRA_TF_ARGS)
	exit_code=$$?
	set -e
	if ((exit_code != 0)); then
		echo "[$@] $(TF_DIR) init failed, deleting .terraform directory"
		find $(TF_DIR)/.terraform -ls -delete 2>/dev/null || true
		exit $$exit_code
	fi

plan: stack-required want-terraform do-auth ## Plan changes, writing planfile.tfplan
	echo "[$@] $(TF_DIR)"
	$(do_s3_env)

	# -lock=false unconditionally: a local plan is read-only and should not hold the lock
	# file that a CI apply needs. Apply targets deliberately omit -lock=false.
	set +e
	terraform -chdir=$(TF_DIR) plan -lock=false -out=$(PLANFILE) $(EXTRA_TF_ARGS)
	exit_code=$$?
	set -e
	if ((exit_code == 1)); then
		# 1 = real terraform error. A stale planfile is worse than none.
		echo "[$@] $(TF_DIR) plan failed (exit code: $$exit_code)"
		rm -fv $(TF_DIR)/$(PLANFILE)
		exit $$exit_code
	elif ((exit_code == 2)); then
		# 2 = -detailed-exitcode "changes present". Keep the planfile and preserve exit 2.
		echo "[$@] $(TF_DIR) plan detected changes (exit code: $$exit_code)"
		exit $$exit_code
	fi

plan/show: stack-required want-terraform ## Print the planfile in human-readable form
	if [[ ! -f "$(TF_DIR)/$(PLANFILE)" ]]; then
		echo "[$@] $(TF_DIR) has no planfile, run 'make plan STACK=$(STACK)' first"
		exit 1
	fi
	terraform -chdir=$(TF_DIR) show -no-color $(PLANFILE)

apply-from-source: stack-required want-terraform do-auth ## Apply from source
	echo "[$@] $(TF_DIR)"
	$(do_s3_env)

	terraform -chdir=$(TF_DIR) apply $(EXTRA_TF_ARGS)

apply-from-planfile: stack-required want-terraform do-auth ## Apply from the planfile
	echo "[$@] $(TF_DIR)"

	if [[ ! -f "$(TF_DIR)/$(PLANFILE)" ]]; then
		echo "[$@] $(TF_DIR) has no planfile, run 'make plan STACK=$(STACK)' first"
		exit 1
	fi
	$(do_s3_env)

	terraform -chdir=$(TF_DIR) apply $(EXTRA_TF_ARGS) $(PLANFILE)

refresh: ## Reconcile state with reality, changing nothing else
	$(MAKE) apply-from-source EXTRA_TF_ARGS="-refresh-only $(EXTRA_TF_ARGS)"

destroy: stack-required want-terraform do-auth ## Destroy everything in the stack's state
	echo "[$@] $(TF_DIR)"
	$(do_s3_env)

	terraform -chdir=$(TF_DIR) destroy $(EXTRA_TF_ARGS)

validate: stack-required want-terraform ## Validate the configuration (needs `make init` first)
	echo "[$@] $(TF_DIR)"
	terraform -chdir=$(TF_DIR) validate $(EXTRA_TF_ARGS)

output: stack-required want-terraform do-auth ## Show terraform outputs
	echo "[$@] $(TF_DIR)"
	$(do_s3_env)

	terraform -chdir=$(TF_DIR) output $(EXTRA_TF_ARGS)

import-resource: stack-required want-terraform do-auth env-RESOURCE_ID env-RESOURCE_PATH ## Import one existing resource into state
	echo "[$@] $(TF_DIR)"
	$(do_s3_env)

	terraform -chdir=$(TF_DIR) import '$(RESOURCE_PATH)' '$(RESOURCE_ID)'

generate-resources-from-imports: ## Draft resource blocks for the import blocks in imports.tf
	$(MAKE) plan EXTRA_TF_ARGS="-generate-config-out=generated.tf $(EXTRA_TF_ARGS)"

##@ Bootstrap

bootstrap: do-spaces-auth ## Create the private DigitalOcean Spaces state backend (idempotent)
	./bootstrap/digitalocean-state.bash create

bootstrap/doctor: do-spaces-auth ## Read-only check of the Spaces state backend
	./bootstrap/digitalocean-state.bash doctor

##@ Checks

check: check/format check/lint check/markdown check/validate ## Everything CI checks, in one target

check/format: want-terraform ## Fail if any HCL is unformatted
	echo "[$@] digitalocean/ modules/"
	terraform fmt -recursive -check -diff digitalocean/ modules/

check/lint: want-tflint ## Run tflint over every root module and shared module
	echo "[$@] digitalocean/ modules/"
	tflint --config=$(PWD)/.tflint.hcl --init
	tflint --config=$(PWD)/.tflint.hcl --recursive $(EXTRA_TFLINT_ARGS)

check/markdown: want-npx ## Lint every committed Markdown file
	echo "[$@] $(MARKDOWN_GLOBS)"
	npx --no-install markdownlint-cli2 $(MARKDOWN_GLOBS) $(EXTRA_MARKDOWNLINT_ARGS)

check/validate: want-terraform ## Validate all stacks with no cloud credentials (what CI runs)
	for backend_file in digitalocean/*/backend.tf; do
		stack_dir="$$(dirname "$$backend_file")"
		echo "[$@] $$stack_dir"
		terraform -chdir="$$stack_dir" init -backend=false -input=false >/dev/null
		terraform -chdir="$$stack_dir" validate $(EXTRA_TF_ARGS)
	done

fix: fix/format fix/lint fix/markdown ## Fix what can be fixed automatically

fix/format: format ## Alias for format

fix/lint: ## Apply tflint's automatic fixes
	$(MAKE) check/lint EXTRA_TFLINT_ARGS="--fix $(EXTRA_TFLINT_ARGS)"

fix/markdown: ## Apply markdownlint's automatic fixes
	$(MAKE) check/markdown EXTRA_MARKDOWNLINT_ARGS="--fix $(EXTRA_MARKDOWNLINT_ARGS)"

format: want-terraform ## Rewrite all HCL in canonical format
	echo "[$@] digitalocean/ modules/"
	terraform fmt -recursive digitalocean/ modules/

##@ Helpers

stacks: ## List the stacks available to STACK=
	echo "Stacks:"
	find digitalocean -mindepth 2 -maxdepth 2 -name backend.tf 2>/dev/null \
		| sed -e 's|^digitalocean/||' -e 's|/backend.tf$$||' \
		| sort \
		| sed 's/^/  /'

lock: stack-required want-terraform ## Regenerate the provider lock for all four supported platforms
	terraform -chdir=$(TF_DIR) init -backend=false -input=false >/dev/null
	terraform -chdir=$(TF_DIR) providers lock \
		-platform=linux_amd64 \
		-platform=linux_arm64 \
		-platform=darwin_amd64 \
		-platform=darwin_arm64

clean: ## Remove the stack's terraform working directory and planfile
	echo "[$@] $(TF_DIR)"
	rm -rf $(TF_DIR)/.terraform
	rm -f $(TF_DIR)/$(PLANFILE)

stack-required:
	if [[ ! -d "$(TF_DIR)" ]]; then
		echo "Error: no such stack '$(STACK)' (looked in $(TF_DIR))" >&2
		echo >&2
		$(MAKE) stacks >&2
		echo >&2
		echo "For example:" >&2
		echo "  make $(firstword $(MAKECMDGOALS)) STACK=main" >&2
		exit 1
	fi

do-auth:
	$(load_dotenv)
	missing=()
	for var in DIGITALOCEAN_TOKEN SPACES_ACCESS_KEY_ID SPACES_SECRET_ACCESS_KEY PORKBUN_API_KEY PORKBUN_SECRET_KEY; do
		if [[ -z "$${!var:-}" ]]; then
			missing+=("$$var")
		fi
	done
	if (( $${#missing[@]} > 0 )); then
		echo "Error: missing required environment variable(s): $${missing[*]}" >&2
		echo "  Copy .env.template to .env and fill in the values, or export them." >&2
		exit 1
	fi

do-spaces-auth:
	$(load_dotenv)
	missing=()
	for var in SPACES_ACCESS_KEY_ID SPACES_SECRET_ACCESS_KEY; do
		if [[ -z "$${!var:-}" ]]; then
			missing+=("$$var")
		fi
	done
	if (( $${#missing[@]} > 0 )); then
		echo "Error: missing Spaces environment variable(s): $${missing[*]}" >&2
		echo "  Copy .env.template to .env and fill in the values, or export them." >&2
		exit 1
	fi

env-%:
	: $${$*?Environment variable $* not set. See README.md.}

want-%:
	if ! command -v $* &>/dev/null; then
		echo "Error: $* is not installed or not in PATH" >&2
		case '$*' in
			terraform) echo "  Install: brew install terraform" >&2 ;;
			tflint)    echo "  Install: brew install tflint" >&2 ;;
			jq)        echo "  Install: brew install jq" >&2 ;;
			npx)       echo "  Install: brew install node, then 'npm ci' in the repo root" >&2 ;;
			*)         echo "  No install hint recorded for $*. Add one to the want-% rule." >&2 ;;
		esac
		exit 1
	fi

help: ## Display this help
	awk '
		BEGIN { FS = ":.*##"; printf "Usage:\n  make \033[36m<target>\033[0m \033[90m[STACK=<name>]\033[0m\n" }
		END { printf "\nDefault STACK is \033[36mmain\033[0m.\n" }
		/^[a-zA-Z_\/-]+:.*?##/ { printf "  \033[36m%-32s\033[0m %s\n", $$1, $$2 }
		/^##@/ { printf "\n\033[1m%s\033[0m\n", substr($$0, 5) }
		' $(MAKEFILE_LIST)
