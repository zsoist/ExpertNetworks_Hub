#!/usr/bin/env bash
# Creates the task-board labels and the starter task issues on GitHub.
# Safe to run more than once: labels are updated, and an issue is skipped
# when an open issue with the same title exists.
# Needs: gh, signed in with write access to the repository.
# Protocol: docs/AGENT-WORKFLOW.md, section 1.
set -euo pipefail

REPO="${REPO:-zsoist/ExpertNetworks_Hub}"
DRY_RUN="${DRY_RUN:-0}"

run() {
  if [ "$DRY_RUN" = "1" ]; then printf 'DRY RUN:'; printf ' %q' "$@"; echo; else "$@"; fi
}

label() { run gh label create "$1" --repo "$REPO" --color "$2" --description "$3" --force; }

label "agent:claude"      7C3AED "Task for Claude Code"
label "agent:antigravity" 1A73E8 "Task for Antigravity"
label "agent:any"         9AA0A6 "Any free agent can take it"
label "status:claimed"    FBBC04 "An agent works on it now"
label "status:blocked"    D93025 "Cannot continue; see the last comment"
label "owner-decision"    E8710A "Needs a decision or an approval from the owner"
label "area:content"      0F9D58 "News items and provider profiles"
label "area:ui"           00ACC1 "Pages, components, styles"
label "area:compare"      5E35B1 "Compare page files"
label "area:infra"        5F6368 "CI, dependencies, Cloudflare, DNS, GitHub settings"
label "area:docs"         795548 "Documentation"

issue() {
  local title="$1" labels="$2" body="$3"
  if gh issue list --repo "$REPO" --state open --search "\"$title\" in:title" --json title --jq '.[].title' | grep -Fxq "$title"; then
    echo "skip (exists): $title"; return
  fi
  run gh issue create --repo "$REPO" --title "$title" --label "$labels" --body "$body"
}

issue "Sync main with production and add the parallel-agent protocol" "agent:antigravity,area:infra,owner-decision" \
"## Goal
\`main\` contains everything that is live, plus the parallel-agent protocol. After this, all work starts from \`main\`.

## Scope
- Pull request from \`claude/fix-compare-networks-4VuOG\` into \`main\`. No file edits.

## Acceptance criteria
- [ ] The pull request has a passing \`verify\` check.
- [ ] The owner approved the merge. Merged with a merge commit.
- [ ] \`git log --oneline origin/main..origin/claude/expert-network-sources-6oGs1\` prints nothing.
- [ ] PR #63 is closed with a comment that its commit is in \`main\`.

## Notes
This merge does not deploy. The branch contains the production branch, PR #63 (agent swarm), and the protocol in \`docs/AGENT-WORKFLOW.md\`, section 1."

issue "Apply the free-plan Cloudflare settings" "agent:antigravity,area:infra,owner-decision" \
"## Goal
The zone uses the free-plan settings below. No paid feature. No cost.

## Scope
- Cloudflare dashboard for expertnetworks.net and the Pages project. No repository files, except \`docs/DEPLOYMENT.md\` to record what changed.

## Acceptance criteria
- [ ] DNSSEC on.
- [ ] \`www\` record (AAAA \`100::\`, proxied) and a redirect rule www to apex. \`curl -sI https://www.expertnetworks.net/\` returns 301 to the apex.
- [ ] Email anti-spoofing: TXT \`@\` = \`v=spf1 -all\`; TXT \`_dmarc\` = \`v=DMARC1; p=reject; sp=reject; adkim=s; aspf=s\`; MX \`@\` = \`.\` priority 0. Skip if the owner plans to use email on this domain.
- [ ] Speed: Early Hints on; HTTP/3 and 0-RTT on. Compression rule: Zstandard on.
- [ ] SSL/TLS: Always Use HTTPS on; minimum TLS 1.2; TLS 1.3 on.
- [ ] Security: Bot Fight Mode on. \"Block AI bots\" stays off.
- [ ] Pages project: \`NODE_VERSION=22\` in the Preview environment. A preview build on a task branch succeeds (closes DEPLOYMENT.md 8.1).
- [ ] The owner confirmed each change before it was saved.

## Notes
Do not add a cache-everything rule. Do not enable anything marked Pro or paid."

issue "Protect main: require the verify check" "agent:antigravity,area:infra,owner-decision" \
"## Goal
GitHub refuses a merge into \`main\` unless the \`verify\` check passes.

## Scope
- GitHub repository settings (branch protection or a ruleset for \`main\`). No files.

## Acceptance criteria
- [ ] A ruleset for \`main\` requires a pull request and the \`verify\` status check, and blocks force pushes and deletion.
- [ ] Dependabot pull requests still open and run \`verify\`.
- [ ] \`docs/DEPLOYMENT.md\`, section 4, records the rule (separate small pull request)."

issue "Decide: make main the Cloudflare production branch" "owner-decision,area:infra" \
"## Question for the owner
Cloudflare Pages deploys \`claude/expert-network-sources-6oGs1\`. Should it deploy \`main\` instead?

- Yes: a merge into \`main\` deploys. The extra \"push main to production\" step goes away. Per-deploy approval then happens at the merge.
- No: keep the current two-step flow in \`docs/DEPLOYMENT.md\`, section 5.

If yes: change the production branch in the Pages dashboard, then update \`docs/DEPLOYMENT.md\` sections 1 and 5 and the \`deploy\` skill."

issue "Real-device QA of the November UI on Safari and iPhone" "agent:antigravity,area:ui" \
"## Goal
The November UI works in Safari (macOS) and on an iPhone. Every defect is an issue.

## Scope
- No file edits. One new issue for each defect, with a screenshot and the page URL.

## Acceptance criteria
- [ ] Checked on https://expertnetworks.net: \`/\`, \`/networks/\`, \`/networks/glg/\`, \`/compare/\`, \`/news/\`, \`/expert-network-pricing/\`.
- [ ] Checked: page transitions, Cmd+K search, menu drawer, compare horizontal scroll, directory filter sheet on the phone.
- [ ] Result written on this issue.

## Notes
Only Chromium was tested so far. The owner may need to hold the phone."

issue "Resolve expert-count conflicts for Zintro and Astute Connect" "agent:claude,area:content" \
"## Goal
The expert counts for Zintro and Astute Connect agree with the best current public source, or the profile states the conflict.

## Scope
- \`src/content/networks/zintro.json\`
- \`src/content/networks/astute-connect.json\`

## Acceptance criteria
- [ ] \`npm run verify\` and \`node .github/scripts/check-slugs.mjs\` pass.
- [ ] Each changed number has a source read in the session, recorded in \`sourceNotes\`, with the matching \`confidence\` value.

## Notes
Zintro: Research Live (Sep 2026) says about 130,000 professionals; the profile says 1M+. Astute Connect: its January 2026 release says over 4 million experts; the profile says 75K+."

issue "Run the slug check in CI" "agent:claude,area:infra" \
"## Goal
CI fails when \`node .github/scripts/check-slugs.mjs\` fails.

## Scope
- \`.github/workflows/verify.yml\` (locked file)
- \`docs/DEPLOYMENT.md\`, section 4

## Acceptance criteria
- [ ] A new step runs the slug check after the build.
- [ ] The \`verify\` check passes on the pull request.
- [ ] Antigravity reviewed the pull request (locked file)."

issue "Re-verify the providers not checked in November" "agent:claude,area:content" \
"## Goal
Each provider whose \`lastUpdated\` is before 2026-11-01 is re-verified, or the issue lists why it could not be.

## Scope
- \`src/content/networks/*.json\` for those providers only. Claim them in batches of up to 5 in comments, so that other content tasks can run.

## Acceptance criteria
- [ ] \`npm run verify\` and the slug check pass.
- [ ] Each changed fact has a source read in the session. \`lastUpdated\` changes only on re-verified profiles.

## Notes
List them: \`grep -L '\"lastUpdated\": \"2026-11' src/content/networks/*.json\`. Use the \`refresh-provider\` skill."

issue "News sweep since 2026-11-04" "agent:claude,area:content" \
"## Goal
Material provider and industry news since 2026-11-04 is on \`/news/\`.

## Scope
- New files in \`src/content/news/\` only.

## Acceptance criteria
- [ ] Each item comes from a source read in the session (\`add-news\` skill).
- [ ] \`npm run verify\` and the slug check pass."

issue "Delete the stale March 2026 branches" "owner-decision,area:infra" \
"## Question for the owner
\`docs/DEPLOYMENT.md\`, section 8.3, lists five remote branches from March 2026. \`claude/create-single-page-Ypxhc\` has 6 commits that are in no other branch. Delete all five, or keep that one?"

echo "Board ready: https://github.com/$REPO/issues"
