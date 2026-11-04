#!/usr/bin/env bash
# The same refs in k concurrent pushes over one shared connection, for
# each k given (default 1 4 6). Needs the demo data seeded here.
#
#   bench/parallel-push.sh 1 3 5   # WARNING: rewrites the issues on origin
set -uo pipefail
cd "$(dirname "$0")/.."
. bench/common.sh
local_refs
git ls-remote origin >/dev/null
[ $# -eq 0 ] && set -- 1 4 6
tmp=$(mktemp -d)
for k in "$@"; do
  wipe_remote
  n=${#all[@]}; per=$(((n + k - 1) / k)); j=0
  s=$(now)
  for ((i = 0; i < n; i += per)); do
    git push --porcelain --atomic origin "${all[@]:i:per}" >"$tmp/$j" 2>&1 &
    j=$((j + 1))
  done
  wait
  d=$(since "$s")
  fails=$(grep -l '^!' "$tmp"/* 2>/dev/null | wc -l | tr -d ' ')
  echo "k=$k: $d s, on origin $(remote_count) of $n, rejected pushes: $fails"
  rm -f "$tmp"/*
done
rmdir "$tmp"
