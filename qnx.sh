#!/bin/bash
# usage: qnx.sh build | setup | shell | run <command...>
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd -P)
image=qnx800

# fixed hostname so every throwaway container looks like the same machine to the QNX license
container() {
    local tty=(-i)
    if [ -t 0 ]; then tty=(-it); fi
    docker run --rm --init "${tty[@]}" --platform linux/amd64 --hostname qnx-build \
        -v qnx-home:/home/qnx "$@"
}

in_workspace() {
    local cwd workspace
    cwd=$(pwd -P)
    workspace=$(cd "${QNX_WORKSPACE:-$cwd}" && pwd -P)
    case "$cwd/" in "$workspace"/*) ;; *) cwd=$workspace ;; esac
    # same path inside and outside so compiler diagnostics point at real files
    container -v "$workspace:$workspace" -w "$cwd" "$image" "$@"
}

case "${1:-}" in
    build)
        docker build --platform linux/amd64 -t "$image" \
            --build-arg USER_NAME="$(id -un)" \
            --build-arg USER_ID="$(id -u)" \
            --build-arg GROUP_ID="$(id -g)" "$here"
        ;;
    setup) container "$image" setup-sdp "${@:2}" ;;
    shell) in_workspace bash ;;
    run) in_workspace "${@:2}" ;;
    *) sed -n '2p' "$0" >&2; exit 1 ;;
esac
