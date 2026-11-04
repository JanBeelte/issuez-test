# Shared by the bench scripts: run from the repository root.
# WARNING: wipe_remote deletes every refs/issues/* and refs/milestones/*
# ref on origin.

GI=${GIT_ISSUE:-git-issue}
command -v "$GI" >/dev/null || GI=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/zig-out/bin/git-issue

now() { perl -MTime::HiRes=time -e 'printf "%.2f", time'; }
since() { echo "$(now) - $1" | bc; }

# What the TUI's sync uses: no prompts, one shared connection.
export GIT_SSH_COMMAND="ssh -o BatchMode=yes -o ControlMaster=auto -o ControlPath=/tmp/issuez-$(id -u)-%C -o ControlPersist=300"
close_connection() { ssh -O exit -o ControlPath="/tmp/issuez-$(id -u)-%C" "$1" >/dev/null 2>&1 || true; }

wipe_remote() {
  local r
  r=$(git ls-remote origin 'refs/issues/*' 'refs/milestones/*' 'refs/attachments/*' | awk '{print ":"$2}')
  [ -n "$r" ] && git push -q --atomic origin $r
  return 0
}

wipe_local() {
  git for-each-ref --format='delete %(refname)' refs/issues refs/milestones refs/attachments \
    refs/issuez-sync refs/issuez-guard refs/issuez-cache | git update-ref --stdin
}

local_refs() {
  all=()
  while IFS= read -r l; do all+=("$l"); done < <(git for-each-ref --format="%(refname):%(refname)" refs/issues refs/milestones)
}

remote_count() { git ls-remote origin 'refs/issues/*' 'refs/milestones/*' | wc -l | tr -d ' '; }
