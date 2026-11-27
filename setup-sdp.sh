#!/bin/bash
# Interactive: accepts the QNX license and needs a myQNX login, so run it yourself.
set -euo pipefail

qsc="$HOME/qnx/qnxsoftwarecenter"
if [ ! -x "$qsc/qnxsoftwarecenter_clt" ]; then
    /opt/qnx-setup.run -- -f -d -t "$HOME/qnx"
fi

clt="$qsc/qnxsoftwarecenter_clt"
read -rp "myQNX user (email): " user
read -rsp "myQNX password: " password
echo
read -rp "License key (empty to fetch the keys registered to your account): " key

# the Software Center logs its arguments, and there is no option to turn that off
clean_logs() {
    rm -f "$HOME"/.qnx/swupdate/*.log "$HOME"/.qnx/swupdate/.metadata/.*log "$qsc"/configuration/*.log
}
# an options file keeps the credentials out of the process list
auth_file=$(mktemp)
trap 'rm -f "$auth_file"; clean_logs' EXIT
clean_logs
printf '%s\n' -myqnx.user "$user" -myqnx.password "$password" >"$auth_file"
auth=("@$auth_file")

if [ -n "$key" ]; then
    "$clt" "${auth[@]}" -activateLicenseKey "$key"
else
    "$clt" "${auth[@]}" -syncLicenseKeys
    "$clt" "${auth[@]}" -activateAll
fi
"$clt" -listLicenseKeys
"$clt" "${auth[@]}" -mirrorBaseline qnx800 -installBaseline com.qnx.qnx800 -destination "$HOME/qnx800"
echo "SDP installed. New shells and ./qnx.sh run pick it up automatically."
