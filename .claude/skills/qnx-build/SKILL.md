---
name: qnx-build
description: Build, compile or cross-compile C/C++ projects for QNX 8.0 on macOS using the qnx-mac container wrapper. Use for qcc, q++, QNX SDP, QNX Neutrino or aarch64/x86_64 QNX targets.
---

# QNX build

All QNX tools run inside a Linux container through `qnx.sh`. They are not available on the Mac itself.

`qnx.sh` must be on `PATH`. If `command -v qnx.sh` finds nothing, use the one in the root of the qnx-mac
checkout, and ask the user where that is if you do not know.

## Check the environment

```sh
qnx.sh run bash -c 'command -v qcc; echo "$QNX_HOST $QNX_TARGET"'
```

| Result | Action |
| --- | --- |
| Docker daemon unreachable | Ask the user to start Docker Desktop |
| Image `qnx800` not found | Run `qnx.sh build` |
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

## Output

- Use a separate build directory such as `build-qnx` so QNX and native objects do not mix.
- Check a binary with `qnx.sh run file <binary>`. It cannot run in the container or on the Mac.
- To deploy, copy it to a QNX target with `scp`, only when the user asks.
