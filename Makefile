.DEFAULT_GOAL := help

.PHONY: help ci lint test test-worker fmt

help: ## Show available targets.
	@awk 'BEGIN {FS = ":.*##[[:space:]]*"} /^[a-zA-Z0-9_-]+:.*##/ {printf "  %-16s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

ci: lint test ## Run Terraform checks and Worker tests.

lint: ## Run Terraform format check and TFLint.
	terraform fmt -check -recursive
	tflint --recursive --config="$(CURDIR)/.tflint.hcl"

fmt: ## Format Terraform files.
	terraform fmt -recursive

test: test-worker ## Run all local test suites.

test-worker: ## Run Cloudflare media Worker tests.
	node --test tests/worker.test.mjs
