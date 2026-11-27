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
auth=(-myqnx.user "$user" -myqnx.password "$password")

if [ -n "$key" ]; then
    "$clt" "${auth[@]}" -activateLicenseKey "$key"
else
    "$clt" "${auth[@]}" -syncLicenseKeys
    "$clt" "${auth[@]}" -activateAll
fi
"$clt" -listLicenseKeys
"$clt" "${auth[@]}" -mirrorBaseline qnx800 -installBaseline com.qnx.qnx800 -destination "$HOME/qnx800"
echo "SDP installed. New shells and ./qnx.sh run pick it up automatically."
