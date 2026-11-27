#!/bin/bash
# makes the SDP environment available to non-interactive commands too
. /etc/qnx-env.sh
exec "$@"
