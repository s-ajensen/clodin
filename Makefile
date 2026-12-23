VET_FLAGS := -vet -vet-semicolon -vet-style -warnings-as-errors
TEST_FLAGS := -define:ODIN_TEST_FAIL_ON_BAD_MEMORY=true -define:ODIN_TEST_FANCY=false

.PHONY: spec debug-spec watch build run clean

spec:
	odin test spec $(VET_FLAGS) $(TEST_FLAGS)$(if $(TEST), -- -tests:$(TEST))

debug-spec:
	@mkdir -p build
	odin build spec -build-mode:test -debug -out:build/spec $(TEST_FLAGS) -define:ODIN_TEST_THREADS=1 $(if $(TEST), -define:ODIN_TEST_NAMES=$(TEST))

watch:
	@while :; do \
		{ printf '.\nMakefile\n'; fd -E build -t d; fd -E build -e odin; } | entr -cd $(MAKE) --no-print-directory spec; \
		[ $$? -eq 2 ] || break; \
	done

build:
	@mkdir -p build
	odin build src -out:build/clodin $(VET_FLAGS)

run:
	odin run src $(VET_FLAGS)

clean:
	rm -rf build
