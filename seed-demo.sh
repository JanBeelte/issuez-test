#!/usr/bin/env bash
# Demo data for `git issue tui`: a small product ("Lumen", a photo app)
# with milestones in every state, issue trees, blockers, dates relative to
# today, workflow states, labels, priorities, assignees and comments.
#
#   ./seed-demo.sh            # into this repository
#   ./seed-demo.sh --reset    # first delete every issue and milestone ref
#   GIT_ISSUE=/path/to/git-issue ./seed-demo.sh
#
# Only local refs are written; nothing is pushed.
set -euo pipefail
cd "$(dirname "$0")"

GI=${GIT_ISSUE:-git-issue}
command -v "$GI" >/dev/null || GI=../../zig-out/bin/git-issue

if [[ ${1:-} == --reset ]]; then
  git for-each-ref --format='delete %(refname)' refs/issues refs/milestones refs/issuez-guard refs/issuez-cache |
    git update-ref --stdin
elif [[ -n $(git for-each-ref refs/issues refs/milestones) ]]; then
  echo "issues or milestones exist already; run with --reset to replace them" >&2
  exit 1
fi

# A date `n` days from today.
d() {
  if date -v+0d +%F >/dev/null 2>&1; then
    date -v"${1}"d +%F
  else
    date -d "${1} days" +%F
  fi
}

git config issue.workflowStates "backlog,ready,in-progress,review"
git config issue.doneStates "wontfix,duplicate"
git config issue.workDays "mon,tue,wed,thu,fri"
git config issue.hoursPerDay 8

# The created issue's short ID, from "Created issue <id>".
new() { "$GI" create "$@" | sed -n 's/^Created issue //p'; }
ms() { "$GI" milestone create "$@" | sed -n 's/^Created milestone \([0-9a-f]*\):.*/\1/p'; }
close() { "$GI" state "$1" --close "${@:2}" >/dev/null; }
say() { "$GI" comment "$1" -m "$2" >/dev/null; }

ADA=ada@lumen.dev
GRACE=grace@lumen.dev
LINUS=linus@lumen.dev
MARGARET=margaret@lumen.dev

# Milestones, one of each kind.
M09=$(ms "v0.9 Preview" --due "$(d -30)" -m "The first build for friends and family.")
M10=$(ms "v1.0 Launch" --due "$(d +16)" -m "Everything for the public launch: a fast library, a stable app, signed builds.")
M11=$(ms "v1.1 Sharing" --due "$(d +5)" -m "Share photos and albums with people who don't use Lumen.")
MBETA=$(ms "Beta feedback" --due "$(d -3)" -m "Fix what the beta testers found before the launch freeze.")
MDOCS=$(ms "Docs revamp" -m "New user guide and API reference. No date yet.")
M20=$(ms "v2.0 Plugins" --due "$(d +120)" -m "A plugin API. Planning only.")
MDESK=$(ms "Desktop port" --due "$(d +60)" -m "Dropped: the web app covers desktops.")

# v0.9 Preview: done and completed.
a=$(new "Basic photo viewer" --milestone-id "$M09" -a "$ADA" -l viewer --start "$(d -60)" --due "$(d -45)" --estimate 24h)
b=$(new "Invite-only download page" --milestone-id "$M09" -a "$GRACE" -l web --start "$(d -44)" --due "$(d -38)")
c=$(new "Feedback form" --milestone-id "$M09" -a "$GRACE" -l web --due "$(d -32)" --estimate 4h)
for x in $a $b $c; do close "$x"; done
"$GI" milestone complete "$M09" >/dev/null

# v1.0 Launch: mostly done, on track.
lib=$(new "Photo library" --milestone-id "$M10" -p high -l epic \
  -m "Import, browse and scroll through large libraries. Sub-issues inherit the milestone.")
imp=$(new "Import from folders" --parent "$lib" -a "$ADA" -l import --start "$(d -20)" --due "$(d -12)" --estimate 16h --workflow review)
thumb=$(new "Thumbnail cache" --parent "$lib" -a "$LINUS" -l performance --start "$(d -14)" --due "$(d -6)" --estimate 24h)
grid=$(new "Library grid view" --parent "$lib" -a "$ADA" -l ui --start "$(d -5)" --due "$(d +2)" --blocked-by "$thumb" --workflow review -p medium)
scroll=$(new "Fast scrolling for 50k photos" --parent "$lib" -a "$LINUS" -l performance -p high \
  --start "$(d -2)" --due "$(d +6)" --estimate 32h --workflow in-progress \
  -m "Profile with the 50k-photo test library. Target: 120 fps on a 2020 laptop.")
close "$imp"
close "$thumb"
say "$scroll" "Recycling cells halves the frame time; decoding is next."
say "$scroll" "Decoding off the main thread: 140 fps on the test machine."

crash=$(new "Crash reporter" --milestone-id "$M10" -a "$MARGARET" -l stability -p high --due "$(d +10)" --estimate 16h --workflow ready \
  -m "Start comes from the estimate: two working days before the due date.")
sign=$(new "Sign and notarize the macOS build" --milestone-id "$M10" -a "$MARGARET" -l release -p critical \
  --start "$(d +3)" --due "$(d +8)" --blocked-by "$scroll" --workflow ready \
  -m "Starts before its blocker is done: the timeline warns.")
shots=$(new "Store screenshots" --milestone-id "$M10" -a "$GRACE" -l release --start "$(d +12)" --due "$(d +20)" \
  -m "Ends after the milestone is due: the timeline warns.")
notes=$(new "Release notes" --milestone-id "$M10" -a "$GRACE" -l docs --start "$(d +13)" --workflow backlog \
  -m "A start without a due date: open-ended on the timeline.")
for t in "Settings screen" "Dark mode" "Keyboard shortcuts" "Onboarding tour" "Undo for deletes" "App icon" "Crash-free startup"; do
  close "$(new "$t" --milestone-id "$M10" -l ui --start "$(d -25)" --due "$(d -9)")"
done
tele=$(new "Telemetry opt-in dialog" --milestone-id "$M10" -l privacy)
"$GI" state "$tele" --state wontfix -m "No telemetry at all for 1.0." >/dev/null

# v1.1 Sharing: due soon, little done: at risk.
share=$(new "Share sheet" --milestone-id "$M11" -a "$ADA" -l sharing -p high --start "$(d -3)" --due "$(d +4)" --estimate 24h --workflow in-progress)
zip=$(new "Export albums as zip" --milestone-id "$M11" -a "$LINUS" -l sharing --start "$(d +1)" --due "$(d +5)" --estimate 12h --workflow ready)
links=$(new "Shared links with expiry" --milestone-id "$M11" -l sharing -p critical --estimate 24h \
  -m "No dates yet: under \"without dates\" on the timeline. In edit mode, Enter schedules it from today.")
new "Link preview images" --milestone-id "$M11" -l sharing --blocked-by "$links" --estimate 6h >/dev/null
close "$(new "Copy to clipboard" --milestone-id "$M11" -l sharing --start "$(d -8)" --due "$(d -7)")"

# Beta feedback: due date passed, open work: overdue.
triage=$(new "Triage beta crash reports" --milestone-id "$MBETA" -a "$MARGARET" -l stability --start "$(d -10)" --due "$(d -4)" --workflow in-progress)
say "$triage" "37 reports so far, 5 distinct crashes."
heic=$(new "Fix HEIC rotation" --milestone-id "$MBETA" -a "$LINUS" -l bug -p critical --due "$(d -2)" --workflow ready)
say "$heic" "Only photos from one phone model; EXIF orientation 6 is applied twice."
close "$(new "Survey results summary" --milestone-id "$MBETA" -a "$GRACE" --start "$(d -9)" --due "$(d -6)")"
dup=$(new "HEIC photos upside down" --milestone-id "$MBETA" -l bug)
"$GI" state "$dup" --state duplicate -m "Same as the HEIC rotation bug." >/dev/null

# Docs revamp: no due date.
new "Getting started guide" --milestone-id "$MDOCS" -a "$GRACE" -l docs --estimate 6h --workflow ready >/dev/null
api=$(new "API reference" --milestone-id "$MDOCS" -l docs)
gen=$(new "Generate it from doc comments" --parent "$api" -a "$LINUS" -l docs --estimate 8h)
new "Publish to the website" --parent "$api" -l docs --blocked-by "$gen" >/dev/null

# Desktop port: had work, then retired.
new "Windows installer" --milestone-id "$MDESK" -l desktop --estimate 16h >/dev/null
"$GI" milestone retire "$MDESK" >/dev/null

# v2.0 Plugins stays empty.
: "$M20"

# No milestone: the backlog.
new "Investigate GPU decoding" -l research -p medium -m "Could make thumbnails 3x faster." >/dev/null
new "Upgrade the image library" -a "$LINUS" -l maintenance --due "$(d +30)" --workflow backlog >/dev/null
new "Tidy CI scripts" -l maintenance -p low >/dev/null
new "Tooltip flickers on hover" -l bug -p low --milestone "someday" \
  -m "A milestone written as plain text, as upstream writes it: no catalog link." >/dev/null

"$GI" milestone ls --all
echo
echo "Seeded $("$GI" ls -a | wc -l | tr -d ' ') issues. Try: git issue tui, then 3 for milestones, 4 for the timeline."
