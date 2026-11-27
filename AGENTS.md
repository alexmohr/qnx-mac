# qnx-mac

Wrapper that runs the QNX SDP 8.0 in an x86_64 Linux container on macOS. See `README.md` for usage.
To build a QNX project, follow `.claude/skills/qnx-build/SKILL.md`.

## Layout

- `qnx.sh`: host entry point (`build`, `setup`, `shell`, `run`)
- `Dockerfile`: the `qnx800` image, without the SDP
- `setup-sdp.sh`: installs Software Center and SDP into the `qnx-home` volume
- `entrypoint.sh`, `qnx-env.sh`: load `qnxsdp-env.sh` when the SDP is present
- `qnx-setup.run`: QNX Software Center installer, third party, do not edit or redistribute

## Rules

- Keep the wrapper generic: no project sources or project-specific settings in this directory.
- Never run `qnx.sh setup`. The user must accept the license and enter myQNX credentials themselves.
- Never ask for, store or print myQNX credentials or license keys.
- Do not delete the `qnx-home` volume without asking. It holds the SDP and the license.
- Keep `--platform linux/amd64`; the installer and its tools are x86_64.
- Do not add `--privileged`, `--net=host` or a mount of the whole home directory.

## Verifying changes

- Shell scripts: `for f in *.sh; do bash -n "$f" || echo "FAIL $f"; done`
- After changing the `Dockerfile` or a file it copies: `./qnx.sh build`
- Smoke test from any scratch directory: `/path/to/qnx.sh run uname -m` prints `x86_64`
- Keep `README.md` and the skill in sync with `qnx.sh`.
