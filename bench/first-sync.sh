#!/usr/bin/env bash
# The first sync of the demo data, timed and traced: wipes origin's and
# the local issues, reseeds, closes the shared ssh connection, then runs
# `git issue sync origin` as the TUI does. Traces go to $TRACE_DIR
# (default /tmp/issuez-bench): sync.trace (commands) and sync.pkt
# (protocol), to tell connecting, sending and the server's work apart.
#
#   bench/first-sync.sh            # WARNING: rewrites the issues on origin
set -euo pipefail
cd "$(dirname "$0")/.."
. bench/common.sh
out=${TRACE_DIR:-/tmp/issuez-bench}; mkdir -p "$out"
host=$(git remote get-url origin | sed -E 's#^(ssh://)?([^/:]+).*#\2#')

wipe_remote; wipe_local
GIT_ISSUE=$GI ./seed-demo.sh >/dev/null
close_connection "$host"
s=$(now)
GIT_TRACE=$out/sync.trace GIT_TRACE_PACKET=$out/sync.pkt "$GI" sync origin >"$out/sync.out" 2>&1
echo "first sync: $(since "$s") s"
tail -2 "$out/sync.out"
# When the push's pack was sent and when the server answered.
sent=$(grep -m1 'built-in: git pack-objects' "$out/sync.trace" | cut -d' ' -f1)
answer=$(grep -m1 'push< unpack' "$out/sync.pkt" | cut -d' ' -f1)
echo "push sent at $sent, server answered at $answer"
