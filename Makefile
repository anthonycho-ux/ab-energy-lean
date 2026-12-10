export PATH := $(CURDIR)/.venv/bin:$(HOME)/.elan/bin:$(PATH)

.PHONY: smoke validate-ir validate-verdicts build-lean test-lean audit web-build all

smoke:
	./smoke-test.sh

validate-ir:
	python3 scripts/validate_ir.py corpus/ir schema/ir.schema.json

validate-verdicts:
	python3 scripts/validate_verdict.py --schema schema/verdict.schema.json

build-lean:
	cd lean && lake build

test-lean:
	cd lean && lake test

audit:
	python3 scripts/run_audit.py --ir corpus/ir --out audit

web-build:
	cd web && npm run build

all: validate-ir build-lean test-lean audit validate-verdicts web-build
