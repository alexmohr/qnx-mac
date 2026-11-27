# QNX SDP 8.0 on macOS

Builds QNX projects in an x86_64 Linux container, based on
[How to Use macOS to Develop for QNX](https://qnx.software/en/blog/2026/how-to-use-macos-to-develop-for-qnx).

## Prerequisites

- Docker Desktop
- A myQNX account with a QNX 8.0 license deployed to it (free for non-commercial use: https://www.qnx.com/getqnx)
- The QNX Software Center Linux installer, saved here as `qnx-setup.run`

## Setup (once)

In the root of this repository:

```sh
export PATH="$PWD:$PATH"
qnx.sh build
qnx.sh setup
```

To keep `qnx.sh` available in new shells, add the repository directory to `PATH` in your shell profile.

`setup` is interactive: accept the license (`q` leaves the pager, then `y`), enter your myQNX email and password,
and enter a license key or leave it empty to fetch the keys registered to your account.
Credentials are passed to the Software Center in a temporary options file. Its logs can still record them or the
license key, so `setup` deletes the logs when it starts and when it exits. Copy any error you need from the terminal.
Running `qnxsoftwarecenter_clt` yourself does not clean up its logs.

## Build

Run `qnx.sh` from any project directory. That directory is mounted into a temporary container.

```sh
cd /path/to/your/project
qnx.sh run qcc -Vgcc_ntoaarch64le -o hello hello.c
```

| Command | Purpose |
| --- | --- |
| `qnx.sh build` | Build the `qnx800` image |
| `qnx.sh setup` | Install the Software Center and the SDP |
| `qnx.sh shell` | Open a shell in the current directory |
| `qnx.sh run <command>` | Run a command with the SDP environment loaded |

If the build needs files above the current directory, set `QNX_WORKSPACE` to the directory to mount:

```sh
QNX_WORKSPACE=/path/to/repo qnx.sh run make
```

## Storage

- Projects stay where they are and are mounted at the same path in the container.
- SDP and license: Docker volume `qnx-home`, mounted at `/home/qnx`. `docker volume rm qnx-home` deletes it.

After changing the `Dockerfile` or the scripts it copies, run `qnx.sh build`.

## License

MIT, see `LICENSE`. It does not cover the QNX Software Center installer (`qnx-setup.run`) or the QNX SDP,
which are subject to the QNX license terms.
