BUILD_DIR ?= build
PYTHON ?= python3
CMAKE ?= cmake
CTEST ?= ctest
CPPCHECK ?= cppcheck
CLANG_TIDY ?= clang-tidy

.PHONY: all configure build test lint validate-yaml check audit gate host-gate clean generate generate-docs generate-cpp generate-roundtrip-tests

all: build

configure:
	@if [ ! -f "$(BUILD_DIR)/CMakeCache.txt" ]; then \
		$(CMAKE) -S . -B $(BUILD_DIR) -DCMAKE_EXPORT_COMPILE_COMMANDS=ON; \
	fi

build: configure
	@if [ "$(BUILD_DIR)" = "/build/build" ] && [ -f "/build/build/CMakeCache.txt" ]; then \
		true; \
	else \
		$(CMAKE) --build $(BUILD_DIR) --parallel; \
	fi

test: build
	$(CTEST) --test-dir $(BUILD_DIR) --output-on-failure

lint: configure
	$(CPPCHECK) --enable=warning,style,performance,portability \
		--check-level=exhaustive \
		--error-exitcode=1 \
		-I include/ include/ tests/
	$(CLANG_TIDY) --checks='-*,clang-analyzer-*' -p $(BUILD_DIR) \
		tests/*.cpp -- -Iinclude -std=c++20

validate-yaml:
	$(PYTHON) scripts/validate_yaml_source.py

check: validate-yaml test lint

audit:
	@test -f LICENSE || test -f LICENSE.md || { echo "ERROR: LICENSE or LICENSE.md must exist at repository root"; exit 1; }
	@test -f INTENT.md || { echo "ERROR: INTENT.md must exist at repository root"; exit 1; }
	@test -f README.md || { echo "ERROR: README.md must exist at repository root"; exit 1; }
	@test -f CONTRIBUTING.md || { echo "ERROR: CONTRIBUTING.md must exist at repository root"; exit 1; }

gate: check audit

host-gate: gate

generate-docs:
	$(PYTHON) scripts/generate_docs_from_yaml.py

generate-cpp:
	$(PYTHON) scripts/generate_vita_cpp.py

generate-roundtrip-tests:
	$(PYTHON) scripts/generate_roundtrip_tests.py

generate: generate-docs generate-cpp generate-roundtrip-tests

clean:
	rm -rf $(BUILD_DIR) tests/build
