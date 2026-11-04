#!/usr/bin/env bash
# How the server's push time grows with the number of refs, atomic or not,
# over one shared connection. Needs the demo data seeded here.
#
#   bench/push-scaling.sh          # WARNING: rewrites the issues on origin
set -uo pipefail
cd "$(dirname "$0")/.."
. bench/common.sh
t() { local s; s=$(now); git push -q "$@" >/dev/null 2>&1 || echo -n "(failed) "; since "$s"; }
local_refs
git ls-remote origin >/dev/null # opens the shared connection
echo "refs here: ${#all[@]}"
wipe_remote
echo "push 1 atomic:   $(t --atomic origin "${all[0]}")"
echo "push 1 plain:    $(t origin "${all[1]}")"
echo "push 5 atomic:   $(t --atomic origin "${all[@]:2:5}")"
echo "push 5 plain:    $(t origin "${all[@]:7:5}")"
echo "push 15 atomic:  $(t --atomic origin "${all[@]:12:15}")"
echo "push rest plain: $(t origin "${all[@]:27}")"
s=$(now); wipe_remote; echo "delete all:      $(since "$s")"
echo "push all plain:  $(t origin "${all[@]}")"
s=$(now); wipe_remote; echo "delete all:      $(since "$s")"
echo "push all atomic: $(t --atomic origin "${all[@]}")"
echo "on origin now: $(remote_count) refs"
