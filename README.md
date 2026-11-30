# QNX SDP 8.0 on macOS

Builds C, C++ and Rust QNX projects in an x86_64 Linux container, based on
[How to Use macOS to Develop for QNX](https://qnx.software/en/blog/2026/how-to-use-macos-to-develop-for-qnx).

## Prerequisites

- Docker Desktop
- A myQNX account with a QNX 8.0 license (free for non-commercial use: https://www.qnx.com/getqnx)
- The QNX Software Center Linux installer, saved here as `qnx-setup.run`

## Setup (once)

First, in the [myQNX License Manager](https://www.qnx.com/account/dashboard/), make sure the license is deployed to
the account you will log in with, and note the license key. If its status is Available, click the product's Users
field, then Deploy, and enter that account's email address. If you cannot, ask your license administrator.

Then, in the root of this repository:

```sh
export PATH="$PWD:$PATH"
qnx.sh build
qnx.sh setup
```

To keep `qnx.sh` available in new shells, add the repository directory to `PATH` in your shell profile.

`setup` is interactive:

1. Accept the license: `q` leaves the pager, then `y`.
2. Enter your myQNX email and password.
3. Enter the license key. `setup` activates it. If you leave it empty, `setup` fetches the keys registered to your
   account instead, which may not give you an activated key.

The key list printed before the download should show your license as `Activated`. Check the installation with:

```sh
qnx.sh run qcc -V
```

Credentials are passed to the Software Center in a temporary options file. Its logs can still record them or the
license key, so `setup` deletes the logs when it starts and when it exits. Copy any error you need from the terminal.
Running `qnxsoftwarecenter_clt` yourself does not clean up its logs.

### Troubleshooting

| Error during `setup` | What to do |
| --- | --- |
| `Cannot find anything in local repository, run with -mirrorBaseline first` | The image is outdated: run `qnx.sh build` |
| `Cannot find com.qnx.qnx800` | Your account cannot download the SDP. Check the license deployment, and accept any pending terms on qnx.com |
| `License key is not activated` | Run `qnx.sh setup` again and enter the license key |

To start over, run `docker volume rm qnx-home`. This removes the SDP and the local license activation. The license
is not deactivated on the QNX server first.

## Build

Run `qnx.sh` from any project directory. That directory is mounted into a temporary container.

```sh
cd /path/to/your/project
qnx.sh run qcc -Vgcc_ntoaarch64le -o hello hello.c
```

| Command | Purpose |
| --- | --- |
| `qnx.sh build` | Build the `qnx800` image (the first build downloads about 600 MB of Rust toolchain) |
| `qnx.sh setup` | Install the Software Center and the SDP |
| `qnx.sh shell` | Open a shell in the current directory |
| `qnx.sh run <command>` | Run a command with the SDP environment loaded |

If the build needs files above the current directory, set `QNX_WORKSPACE` to the directory to mount:

```sh
QNX_WORKSPACE=/path/to/repo qnx.sh run make
```

## Rust

The image contains the [Eclipse S-CORE](https://github.com/eclipse-score/toolchains_rust) build of Ferrocene 1.3.1
(release of [ferrocene_toolchain_builder](https://github.com/eclipse-score/ferrocene_toolchain_builder)) with `rustc`,
`cargo`, `clippy` and `rustfmt`. It reports `rustc 1.94.0-nightly`.

Run `qnx.sh build` and `qnx.sh setup` first, because linking uses `qcc` from the SDP. Then, in a Cargo project:

```sh
qnx.sh run cargo build --target aarch64-unknown-nto-qnx800
```

| Target | `--target` |
| --- | --- |
| aarch64 | `aarch64-unknown-nto-qnx800` |
| x86_64 | `x86_64-pc-nto-qnx800` |

Binaries are written to `target/<target>/debug/`, or `target/<target>/release/` with `--release`. To omit `--target`,
add this to the project's `.cargo/config.toml`:

```toml
[build]
target = "aarch64-unknown-nto-qnx800"
```

| Task | Command |
| --- | --- |
| Lint | `qnx.sh run cargo clippy --target <target> --all-targets` |
| Check formatting | `qnx.sh run cargo fmt --check` |
| Compile tests | `qnx.sh run cargo test --target <target> --no-run` |

QNX binaries cannot run in the container, so plain `cargo test` and `cargo run` fail for a QNX target. `cargo test
--no-run` prints the path of each test binary to copy to a QNX system.

There is no `rustup`: a project's `rust-toolchain.toml` is ignored and `cargo +<version>` does not work.

### `libc` fails with `Unsupported arch`

Releases of the `libc` crate from 0.2.187 up to at least 0.2.191 do not compile for these targets. Pin 0.2.186, the
version in [score-crates](https://github.com/eclipse-score/score-crates):

```sh
qnx.sh run cargo update -p libc --precise 0.2.186
```

This changes `Cargo.lock`. A later `cargo update` moves `libc` forward again.

## Bazel

The image contains [Bazelisk](https://github.com/bazelbuild/bazelisk) 1.31.0 as `bazel`. It downloads the Bazel
version named in the project's `.bazelversion` on first use and keeps it, together with the Bazel caches, in the
`qnx-home` volume. The SDP environment (`QNX_HOST`, `QNX_TARGET`, `PATH` with `qcc`) is loaded for every `qnx.sh run`,
so a QNX toolchain for Bazel can find the SDP:

```sh
qnx.sh run bazel build //... --config=qnx
```

`--config=qnx` stands for whatever the project defines. Bazel does not pass the environment on to build actions, so the
project's `.bazelrc` must forward what its toolchain needs, for example `build --action_env=QNX_HOST
--action_env=QNX_TARGET`, or use a toolchain that reads them in a repository rule.

Bazel runs in a container without extra privileges, so its `linux-sandbox` may be unavailable. Bazel then falls back to
a weaker sandbox, or `--spawn_strategy=local` can be set. Bazel's output base is under `/home/qnx/.cache/bazel`, keyed
by the workspace path, so keep the path stable (set `QNX_WORKSPACE`, or always run from the same directory).

## Storage

- Projects stay where they are and are mounted at the same path in the container.
- SDP, license and Cargo downloads: Docker volume `qnx-home`, mounted at `/home/qnx`. `docker volume rm qnx-home`
  deletes it.

After changing the `Dockerfile` or the scripts it copies, run `qnx.sh build`.

## License

MIT, see `LICENSE`. It does not cover the QNX Software Center installer (`qnx-setup.run`) or the QNX SDP,
which are subject to the QNX license terms.
