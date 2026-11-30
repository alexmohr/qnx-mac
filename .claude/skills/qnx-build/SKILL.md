---
name: qnx-build
description: Build, compile or cross-compile C/C++ and Rust projects for QNX 8.0 on macOS using the qnx-mac container wrapper. Use for qcc, q++, cargo, Ferrocene, QNX SDP, QNX Neutrino or aarch64/x86_64 QNX targets.
---

# QNX build

All QNX tools run inside a Linux container through `qnx.sh`. They are not available on the Mac itself.

`qnx.sh` must be on `PATH`. If `command -v qnx.sh` finds nothing, use the one in the root of the qnx-mac
checkout, and ask the user where that is if you do not know.

## Check the environment

```sh
qnx.sh run bash -c 'command -v qcc cargo; echo "$QNX_HOST $QNX_TARGET"'
```

| Result | Action |
| --- | --- |
| Docker daemon unreachable | Ask the user to start Docker Desktop |
| Image `qnx800` not found | Run `qnx.sh build` |
| No `cargo` | The image is outdated. Run `qnx.sh build` |
| No `qcc`, empty variables | The SDP is not installed. Ask the user to run `qnx.sh setup` |

Never run `setup` yourself: it needs license acceptance and myQNX credentials.

## Build

Run from the project directory. Only that directory is mounted.

```sh
qnx.sh run make
```

If the build needs files above the current directory, mount the repository root:

```sh
QNX_WORKSPACE=/path/to/repo qnx.sh run make
```

Each `run` is a new container. Only the mounted workspace and `/home/qnx` persist, so chain dependent steps:

```sh
qnx.sh run bash -c 'cmake -S . -B build-qnx -DCMAKE_TOOLCHAIN_FILE=qnx.cmake && cmake --build build-qnx'
```

## Compiler

List the installed targets with `qcc -V`, then select one with `-V`. Typical values:

| Target | C | C++ |
| --- | --- | --- |
| aarch64 | `qcc -Vgcc_ntoaarch64le` | `q++ -Vgcc_ntoaarch64le` |
| x86_64 | `qcc -Vgcc_ntox86_64` | `q++ -Vgcc_ntox86_64` |

Ask which architecture the target uses if the project does not say.

Minimal CMake toolchain file (`qnx.cmake`), if the project has none:

```cmake
set(CMAKE_SYSTEM_NAME QNX)
set(CMAKE_SYSTEM_PROCESSOR aarch64)
set(CMAKE_C_COMPILER qcc)
set(CMAKE_C_COMPILER_TARGET gcc_ntoaarch64le)
set(CMAKE_CXX_COMPILER q++)
set(CMAKE_CXX_COMPILER_TARGET gcc_ntoaarch64le)
```

## Rust

The image has the Eclipse S-CORE Ferrocene toolchain (`rustc 1.94.0-nightly`) with `cargo`, `clippy` and `rustfmt`.
Linking needs the installed SDP.

| Target | `--target` |
| --- | --- |
| aarch64 | `aarch64-unknown-nto-qnx800` |
| x86_64 | `x86_64-pc-nto-qnx800` |

```sh
qnx.sh run cargo build --target aarch64-unknown-nto-qnx800
qnx.sh run cargo clippy --target aarch64-unknown-nto-qnx800 --all-targets
qnx.sh run cargo fmt --check
qnx.sh run cargo test --target aarch64-unknown-nto-qnx800 --no-run
```

- Always pass `--target`, unless `.cargo/config.toml` sets `build.target`. Without either, Cargo builds for Linux.
- Do not run `cargo run` or plain `cargo test` for a QNX target: the binaries cannot run in the container.
- There is no `rustup`, so `rust-toolchain.toml` is ignored and `cargo +<version>` does not work. Tell the user if the
  project needs a specific Rust version.
- If `libc` fails with `Unsupported arch`, its version is too new (0.2.187 to at least 0.2.191). The fix is
  `qnx.sh run cargo update -p libc --precise 0.2.186`. It changes `Cargo.lock`, so tell the user.

## Bazel

`bazel` is Bazelisk: it fetches the version from the project's `.bazelversion` on first use (needs network) and caches
it in `/home/qnx`. The SDP environment is loaded, but Bazel does not forward it to actions.

```sh
qnx.sh run bazel build //... --config=qnx
```

- Use the config the project defines for QNX. If it has none, the project must set up a QNX toolchain itself, and its
  `.bazelrc` must forward `QNX_HOST` and `QNX_TARGET` (`--action_env=QNX_HOST --action_env=QNX_TARGET`).
- Run from the same directory every time (or set `QNX_WORKSPACE`): the Bazel output base is keyed by workspace path.
- If the sandbox fails because the container is unprivileged, use `--spawn_strategy=local`. Do not add `--privileged`.
- Do not use `bazel run` or `bazel test` for QNX targets: the binaries cannot run in the container.

## Output

- For C and C++, use a separate build directory such as `build-qnx` so QNX and native objects do not mix.
- Cargo writes to `target/<target>/debug/` or `target/<target>/release/`.
- Check a binary with `qnx.sh run file <binary>`. It cannot run in the container or on the Mac.
- To deploy, copy it to a QNX target with `scp`, only when the user asks.
