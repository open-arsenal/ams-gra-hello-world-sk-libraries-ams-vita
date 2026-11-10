# Contributing to AMS VITA

`ams-vita` provides header-only C++20 packet views and builders for VMEbus International Trade Association (VITA) 49.2 VITA Radio Transport packets. It implements the Agile Mission Suite Government Reference Architecture (AMS GRA) tailoring used across Hello World Starter Kit (HWSK) repositories.


## Prerequisites

Install the following tools for container builds and version control:

- [Podman](https://podman.io/getting-started/installation) (or Docker)
- Git
- GNU Make


Install the following host tools for native Make execution:

- CMake 3.15 or newer (required by [`CMakeLists.txt`](CMakeLists.txt) and [`tests/CMakeLists.txt`](tests/CMakeLists.txt))
- A C++20 compiler such as `g++` or `clang++` (matching `cxx_std_20` in [`CMakeLists.txt`](CMakeLists.txt))
- `ctest` (included with CMake and invoked by `make test`)
- `cppcheck` and `clang-tidy` (invoked by `make lint` for static analysis)
- Python 3.12 or newer with `PyYAML` (`python3-pyyaml` or `pip install pyyaml`, invoked by `make validate-yaml` and `make generate`)


For containerized verification and GitLab CI, [`Containerfile`](Containerfile) defines a multi-stage build on the AlmaLinux builder and micro runtime base images configured in [`Containerfile`](Containerfile) and [`.gitlab-ci.yml`](.gitlab-ci.yml). The `deps` stage installs `epel-release`, `gcc-c++`, `make`, `cmake`, `git`, `python3-devel`, `python3-pyyaml`, `clang-tools-extra`, and `cppcheck`. The `builder` stage runs `make gate` inside `/build`. The `runtime` stage copies `/build/include/` into `/usr/local/include/`.


## Building and testing locally

[`Makefile`](Makefile) is the verification and code-generation entry point. By default, [`Makefile`](Makefile) sets `BUILD_DIR ?= build`, `PYTHON ?= python3`, `CMAKE ?= cmake`, `CTEST ?= ctest`, `CPPCHECK ?= cppcheck`, and `CLANG_TIDY ?= clang-tidy`.

```bash
# Run the full verification gate (check and audit) before opening a Merge Request (MR)
make gate

# Run the host verification gate alias
make host-gate

# Validate the YAML tailoring source, run CTest suites, and run C++ static analysis
make check

# Validate spec/ams_vita_49-2_tailoring.yaml against the tailoring schema rules
make validate-yaml

# Configure the CMake build tree in build/
make configure

# Configure and build the CMake targets
make build
make all

# Build and run all 9 CTest unit test executables
make test

# Run cppcheck and clang-tidy static analysis across include/ and tests/
make lint

# Verify that required root governance files exist
make audit

# Regenerate Markdown and CSV docs, C++ base headers, and roundtrip tests from YAML
make generate

# Regenerate spec/generated/ams_vita_49-2_tailoring.md and spec/generated/csv/*.csv
make generate-docs

# Regenerate include/ams/iface/vita/GeneratedMasks.h and *Base.h packet headers
make generate-cpp

# Regenerate tests/test_generated_roundtrip.cpp
make generate-roundtrip-tests

# Remove build/ and tests/build/
make clean
```

| Target | Command / behavior |
|---|---|
| `make gate` | Runs `check` (`validate-yaml`, `test`, and `lint`) and `audit`. Run this target before opening an MR. |
| `make host-gate` | Alias for `make gate`. |
| `make check` | Runs `validate-yaml`, `test`, and `lint`. |
| `make validate-yaml` | Runs `$(PYTHON) scripts/validate_yaml_source.py` to validate [`spec/ams_vita_49-2_tailoring.yaml`](spec/ams_vita_49-2_tailoring.yaml). |
| `make configure` | Configures the CMake build tree (`cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON`). |
| `make build` / `make all` | Runs `configure` and builds the CMake targets (`cmake --build build --parallel`). |
| `make test` | Runs `build` and executes all 9 CTest executables (`ctest --test-dir build --output-on-failure`). |
| `make lint` | Runs `configure`, then runs `cppcheck --enable=warning,style,performance,portability --check-level=exhaustive --error-exitcode=1 -I include/ include/ tests/` and `clang-tidy -p build tests/*.cpp -- -Iinclude -std=c++20`. |
| `make audit` | Verifies that `LICENSE` (or `LICENSE.md`), `INTENT.md`, `README.md`, and `CONTRIBUTING.md` exist at the repository root. |
| `make generate` | Runs `generate-docs`, `generate-cpp`, and `generate-roundtrip-tests`. |
| `make generate-docs` | Runs `$(PYTHON) scripts/generate_docs_from_yaml.py` to regenerate [`spec/generated/ams_vita_49-2_tailoring.md`](spec/generated/ams_vita_49-2_tailoring.md) and Comma Separated Values (CSV) tables under `spec/generated/csv/`. |
| `make generate-cpp` | Runs `$(PYTHON) scripts/generate_vita_cpp.py` to regenerate [`include/ams/iface/vita/GeneratedMasks.h`](include/ams/iface/vita/GeneratedMasks.h) and `*Base.h` headers under `include/ams/iface/vita/`. |
| `make generate-roundtrip-tests` | Runs `$(PYTHON) scripts/generate_roundtrip_tests.py` to regenerate [`tests/test_generated_roundtrip.cpp`](tests/test_generated_roundtrip.cpp). |
| `make clean` | Removes `build` and `tests/build` (`rm -rf build tests/build`). |


[`CMakeLists.txt`](CMakeLists.txt) defines `AMS_VITA_BUILD_TESTS`, which defaults to `ON` for top-level builds and `OFF` when vendored via `add_subdirectory()`. [`tests/CMakeLists.txt`](tests/CMakeLists.txt) defines `AMS_VITA_ENABLE_SANITIZERS` (default `OFF`) to compile and link tests with `-fsanitize=address,undefined -fno-omit-frame-pointer`.


### Containerized verification and image builds

Run Podman with [`Containerfile`](Containerfile) to verify changes in the container environment or build the runtime image:

```bash
# Build the builder stage and run make gate inside the container
podman build --target builder -t ams-vita-builder:local -f Containerfile .

# Build the multi-stage runtime image containing /usr/local/include/ams
podman build -t ams-vita -f Containerfile .
```


## Code style and testing guidelines

### Code style and linting

- **C++20 header-only library (`include/ams/iface/vita/`):** Keep `ams_vita` as a C++20 `INTERFACE` target in [`CMakeLists.txt`](CMakeLists.txt) with headers in `namespace ams::iface::vita`. Begin every header file with `#pragma once`. Convert multi-byte header fields with `htonl` and `ntohl` at serialization boundaries. Keep payload spans in [`include/ams/iface/vita/DataPacket.h`](include/ams/iface/vita/DataPacket.h) and [`include/ams/iface/vita/FixedDataPacket.h`](include/ams/iface/vita/FixedDataPacket.h) in network byte order.
- **Generated versus hand-authored files:** [`spec/ams_vita_49-2_tailoring.yaml`](spec/ams_vita_49-2_tailoring.yaml) defines Context Indicator Field (CIF), Control/Acknowledge Mode (CAM), Stream Identifier (SID), TimeStamp-Integer, and TimeStamp-Fractional (TSF) tailoring rules (see [`spec/ams_vita_49-2_tailoring.md`](spec/ams_vita_49-2_tailoring.md)). Do not hand-edit [`include/ams/iface/vita/GeneratedMasks.h`](include/ams/iface/vita/GeneratedMasks.h), [`include/ams/iface/vita/ControlScheduleRequestPacketBase.h`](include/ams/iface/vita/ControlScheduleRequestPacketBase.h), [`include/ams/iface/vita/DataPacketBase.h`](include/ams/iface/vita/DataPacketBase.h), [`include/ams/iface/vita/ExecutionAckAckXPacketBase.h`](include/ams/iface/vita/ExecutionAckAckXPacketBase.h), [`include/ams/iface/vita/ExtensionDataContextPacketBase.h`](include/ams/iface/vita/ExtensionDataContextPacketBase.h), [`include/ams/iface/vita/ScheduleAckAckRPacketBase.h`](include/ams/iface/vita/ScheduleAckAckRPacketBase.h), [`tests/test_generated_roundtrip.cpp`](tests/test_generated_roundtrip.cpp), [`spec/generated/ams_vita_49-2_tailoring.md`](spec/generated/ams_vita_49-2_tailoring.md), or `spec/generated/csv/*.csv`. Update [`spec/ams_vita_49-2_tailoring.yaml`](spec/ams_vita_49-2_tailoring.yaml) or the scripts in `scripts/`. Then run `make generate` and `make validate-yaml`.
- **Static analysis and strict compiler warnings:** Keep all headers and tests free of warnings and errors under `make lint` (`cppcheck` with `--enable=warning,style,performance,portability --check-level=exhaustive --error-exitcode=1` and `clang-tidy`). Keep all test targets clean under `ams_vita_strict_warnings` in [`tests/CMakeLists.txt`](tests/CMakeLists.txt) (`-Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion -Wshadow -Wundef`).
- **Documentation and acronyms:** Expand standard acronyms canonically on first use, including AMS GRA, HWSK, VITA, CIF, CAM, SID, TSF, CSV, and YAML Ain't Markup Language (YAML). Also expand Static Application Security Testing (SAST), Infrastructure as Code (IaC), and Software Bill of Materials (SBOM) on first use. Use `GitLab CI`, `CI/CD`, or lowercase `continuous integration` in prose because Open Mission Systems (OMS) v2.5 reserves `CI` for `Configuration Item` and `Controlled Interface`.


### Testing guidelines

- Test observable packet builder and view behavior, serialization roundtrips, indicator and forbidden-bit rules, payload bounds, and failure paths. [`tests/CMakeLists.txt`](tests/CMakeLists.txt) registers 9 CTest suites: `test_primitives`, `test_data_packet`, `test_control_packet`, `test_generated_roundtrip`, `test_ack_packet`, `test_context_packet`, `test_indicator_forbidden_ranges`, `test_payload_consumption`, and `test_fixed_data_packet`.
- Register new C++ unit tests in [`tests/CMakeLists.txt`](tests/CMakeLists.txt) with `add_ams_vita_test()` so `make test` runs them through `ctest`.
- Do not grep source code, logs, or command output as test assertions.
- Do not test file existence or repository directory structure in C++ unit tests.
- Cover one logical concept per test with a descriptive name.


## Merge request guidelines

Before opening an MR, verify the following items:

1. **Full gate passes:** Run `make gate`. Confirm that `validate-yaml`, `test`, `lint`, and `audit` succeed.
2. **Generated files are synchronized:** If you modify [`spec/ams_vita_49-2_tailoring.yaml`](spec/ams_vita_49-2_tailoring.yaml) or `scripts/*.py`, run `make generate`. Confirm that `git diff --exit-code` shows no uncommitted diffs.
3. **Container build succeeds:** If you modify headers, tests, build files, or [`Containerfile`](Containerfile), run `podman build -t ams-vita -f Containerfile .`.
4. **Documentation is updated:** If you change public interfaces, tailoring rules, or build workflows, update [`README.md`](README.md), [`spec/ams_vita_49-2_tailoring.md`](spec/ams_vita_49-2_tailoring.md), and generated tables under `spec/generated/`.
5. **Commit messages are clear:** Describe what changed and why.


On merge requests and the default branch, the GitLab CI pipeline ([`.gitlab-ci.yml`](.gitlab-ci.yml) via `ci-components/hwsk-service`) runs these stages:

- Builds `amd64` and `arm64` builder images (`build-builder-amd64` and `build-builder-arm64`) with content-addressable base caching (`builder:base-<hash>-<arch>`).
- Runs `make gate` in the `validate` stage (`validate-amd64` and `validate-arm64`).
- Builds `amd64` and `arm64` runtime images (`build-runtime-amd64` and `build-runtime-arm64`).
- Runs container scanning, secret detection, SAST, and IaC SAST in the `security` stage.
- Assembles multi-architecture builder and runtime manifests (`manifest-builder` and `manifest-runtime`).
- Generates CycloneDX SBOM artifacts (`sbom-amd64` and `sbom-arm64`).


All required GitLab CI jobs must pass before merge.


## Licensing

AMS VITA is licensed under the Apache License 2.0. See [`LICENSE`](LICENSE) and [`INTENT.md`](INTENT.md).


`make audit` verifies that `LICENSE` (or `LICENSE.md`), `INTENT.md`, `README.md`, and `CONTRIBUTING.md` exist at the repository root.
