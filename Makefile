.PHONY: ci lint test test-worker fmt

ci: lint test

lint:
	terraform fmt -check -recursive
	tflint --recursive --config="$(CURDIR)/.tflint.hcl"

fmt:
	terraform fmt -recursive

test: test-worker

test-worker:
	node --test tests/worker.test.mjs
