# Agent workflow

This file owns: the protocol for agents that work in parallel (section 1), and the Codex swarm: worker roles, the task spec format, worktrees, the swarm scripts, merge gates, and image generation (sections 2 to 9).
Rules that bind every agent are in `AGENTS.md`. Deploy rules are in `DEPLOYMENT.md`.

## 1. Parallel agents

Two or more agents can work in this repository at the same time. Usually these are a Claude Code cloud session and Antigravity on the owner's computer. This section tells them how to share the work without conflicts.

### 1.1 Who works where

| Agent | Runs on | Can use | Cannot use |
|---|---|---|---|
| Owner | Own computer and accounts | Everything. Approves each deploy. | — |
| Claude Code (cloud) | A cloud container at claude.ai/code | The repository, `npm`, `gh` (repository scope), web search, a headless Chromium | The owner's computer, browser sessions, Cloudflare dashboard, Safari |
| Antigravity | The owner's computer | The local clone, the owner's `gh` login, a browser with the owner's sessions, local tools such as `wrangler` | Nothing more than the owner allows in its settings |
| Codex workers | The owner's computer, started by `scripts/agents/swarm.sh` | One worktree each | Commit, push, merge, deploy (sections 2 to 9) |

### 1.2 Task board

The task board is the GitHub issues of `zsoist/ExpertNetworks_Hub`. New tasks use `.github/ISSUE_TEMPLATE/task.md`.
`scripts/agents/bootstrap-board.sh` creates the labels below and the starter tasks. It is safe to run again. `DRY_RUN=1` prints the commands only.

| Label | Meaning |
|---|---|
| `agent:claude`, `agent:antigravity`, `agent:any` | Which agent should do the task. `agent:any` means the first free agent. |
| `status:claimed` | An agent works on the task now. The claim comment names the agent and the branch. |
| `status:blocked` | The task cannot continue. The last comment says why. |
| `owner-decision` | The task needs a decision or an approval from the owner. |
| `area:content`, `area:ui`, `area:compare`, `area:infra`, `area:docs` | The part of the repository that the task changes. |

Commands:

```bash
gh issue list --state open --label "status:claimed"          # what is in progress
gh issue list --state open --label "agent:antigravity"       # tasks for one agent
gh issue edit <n> --add-label "status:claimed,agent:antigravity"
gh issue comment <n> --body "Claimed by antigravity. Branch: antigravity/<n>-<short-name>"
```

### 1.3 Default lanes

A lane is a default, not a limit. An agent can take any task that is not claimed.

| Lane | Default agent | Why |
|---|---|---|
| Cloudflare dashboard, DNS, Pages settings, analytics | Antigravity | Needs the owner's browser session or `wrangler login`. |
| Visual design with a live dev server and real-browser checks | Antigravity | Runs on the owner's computer with a visible browser. |
| Anything that needs the owner's accounts or files | Antigravity | The cloud session has no access. |
| Content: news items and provider refreshes (`/add-news`, `/refresh-provider`) | Claude | Long research with many sources. Parallel-safe: one file for each item. |
| Code changes, refactors, CI, dependency updates, docs | Claude | Needs no local access. |
| Review of a pull request from the other agent | The agent that did not write it | A second opinion. |

### 1.4 Scope and locked files

- Each task issue lists its **Scope**: the files and folders that the task can change.
- Two claimed tasks must not have a file in common.
- The locked files in `AGENTS.md` ("Work in parallel", item 4) can be in only one claimed task at a time.
- New news files and new provider files do not conflict. Many content tasks can run at the same time.
- Two tasks that edit the same provider file conflict. Claim one provider per task.

### 1.5 Branch and pull request flow

1. Claim the issue (section 1.2).
2. Make the branch from the current `main`:

   ```bash
   git fetch origin
   git switch -c <agent>/<n>-<short-name> origin/main
   ```

3. Do the work. Commit often. Push the branch.
4. Before the pull request, rebase and run all checks:

   ```bash
   git fetch origin && git rebase origin/main
   npm ci && npm run verify && node .github/scripts/check-slugs.mjs && npm audit --audit-level=high
   ```

5. Open a pull request into `main`. Write `Closes #<n>` in the body.

   ```bash
   gh pr create --base main --fill --body "Closes #<n>"
   ```

   If your session may not open pull requests, push the branch and write "Ready for PR: `<branch>`" on the issue. The owner or the other agent opens it.

6. Wait for the `verify` check on the pull request:

   ```bash
   gh pr checks <pr> --watch
   ```

7. If the pull request changes a locked file, ask the other agent for a review on the pull request. Wait for its comment.
8. Merge with a merge commit, and delete the branch:

   ```bash
   gh pr merge <pr> --merge --delete-branch
   ```

9. Remove `status:claimed` from the issue if it stays open. Write the result on the issue.

A merge into `main` does not change the live site. A deploy is a separate step. See `DEPLOYMENT.md`, section 5.

### 1.6 Conflicts and handoffs

| Situation | Action |
|---|---|
| Your rebase has conflicts in files that the other agent changed | Keep their version unless your task needs the line. Run the checks again. If you are not sure, stop and ask on the pull request. |
| You need a file in a claimed Scope | Write a comment on that issue. Do not edit the file. |
| You stop before the task is done | Push the branch. Write the next step on the issue. Keep the claim, or remove it if another agent can continue. |
| A claim has no activity for 24 hours | Ask on the issue. If there is no answer, the owner can remove the claim. |
| Two agents claimed the same issue | The first claim comment wins. The other agent stops and picks a different task. |
| A task needs the owner | Add `owner-decision`. Write one clear question. |

## 2. Codex swarm model

| Layer | Who | Does | Does not |
|---|---|---|---|
| Owner | The repository owner | Sets goals. Approves each deploy. | — |
| Orchestrator | Claude (Opus / Fable) in chat or Claude Code | Plans, writes task specs, dispatches, reads reports, reviews, integrates. | Large edits that a worker can do. Deploy without approval. |
| Workers | Codex CLI (`codex exec`), one process per task | Build, review, test, verify facts, monitor, design. | Commit, push, merge, deploy, edit outside Scope. |
| Gate | `scripts/agents/gate.sh` + CI | Decides if a branch can merge. | — |

Why this split: the orchestrator holds context and judgment; workers are cheap, parallel, and isolated. A worker's report is a claim. The gate and a review are the evidence.

## 3. Lifecycle of one task

```
task spec ──> swarm run ──> worktree agent/<id> ──> codex exec (role prompt + spec)
     │                                                     │
     │                                    result.json (schema) + auto-commit
     │                                                     │
     └────────── swarm review (codex review) ── swarm gate ── integrate ── /deploy (owner)
```

1. **Spec.** `scripts/agents/swarm.sh new <id> <role>` copies `.agents/tasks/_TEMPLATE.md`. Fill Goal, Scope, Acceptance criteria. Parallel tasks must have disjoint Scopes.
2. **Run.** `swarm.sh run <id>` creates worktree `$SWARM_WT_DIR/<id>` on branch `agent/<id>` from the production branch, links `node_modules`, and runs Codex with `.agents/roles/_common.md` + the role prompt + the spec.
3. **Report.** Codex ends with JSON that matches `.agents/schemas/result.schema.json`. The script writes it to `.agents/runs/<id>/result.json` and commits the worktree changes if `status` is `done` or `partial`.
4. **Review.** `swarm.sh review <id>` runs `codex exec review --base <production branch>` in the worktree. Output: `.agents/runs/<id>/review.md`.
5. **Gate.** `swarm.sh gate <id>` runs `gate.sh` in the worktree.
6. **Integrate.** `swarm.sh integrate <id>...` merges agent branches with `--no-ff` into `integration/<date>` and runs the gate. It refuses the production branch.
7. **Deploy.** The owner runs `/deploy integration/<date>`. See `DEPLOYMENT.md` section 5.
8. **Clean.** `swarm.sh clean <id>` or `clean --all` removes worktrees and deletes merged agent branches.

## 4. Roles

| Role | Prompt | Sandbox | Edits | Typical task |
|---|---|---|---|---|
| builder | `.agents/roles/builder.md` | workspace-write | Files in Scope | Feature, page, content, refactor, docs |
| reviewer | `.agents/roles/reviewer.md` | read-only | None | Second opinion on a diff before merge |
| tester | `.agents/roles/tester.md` | workspace-write | `scripts/`, `.github/scripts/` | Add a check; exercise built pages |
| verifier | `.agents/roles/verifier.md` | workspace-write | Content in Scope | Re-check facts in provider and news JSON |
| monitor | `.agents/roles/monitor.md` | workspace-write | None | Live-site health, headers, freshness |
| designer | `.agents/roles/designer.md` | workspace-write | `public/images/` and UI files in Scope | Generated images, visual polish |

All roles get network access in the sandbox (`sandbox_workspace_write.network_access=true`) so they can read sources and run `npm audit`.

## 5. Commands

| Command | Function |
|---|---|
| `swarm.sh new <id> [role]` | Create `.agents/tasks/<id>.md` from the template. |
| `swarm.sh run <id\|file>` | Run one task in its worktree. Blocks until Codex ends. |
| `swarm.sh fanout <id>...` | Run several tasks in parallel, at most `SWARM_MAX_PAR` at a time. Prints status at the end. |
| `swarm.sh review <id> [base]` | Codex code review of `agent/<id>` against the production branch. |
| `swarm.sh gate <id> [--quick]` | Run the merge gate inside the task's worktree. |
| `swarm.sh integrate <id>...` | Merge agent branches into `integration/<date>` and run the gate. |
| `swarm.sh status` | One line per task: role, report status, commits ahead, summary. |
| `swarm.sh clean <id>\|--all` | Remove worktrees; delete agent branches that are merged. |
| `gate.sh [--quick]` | Build, link check, astro check, slug check, npm audit. `--quick` skips the audit. |
| `monitor.sh [url]` | Live status codes, security headers vs `public/_headers`, news freshness. |

## 6. Configuration

| Variable | Default | Meaning |
|---|---|---|
| `SWARM_MAX_PAR` | `3` | Parallel Codex workers. 3 is the safe limit on the 16 GB MacBook Air. |
| `SWARM_BASE` | `origin/<production branch>` | Start point of new agent branches. |
| `SWARM_WT_DIR` | `~/.cache/expertnetworks/worktrees` | Worktree location. Outside the repo so `astro check` and Astro do not scan it. |
| `CODEX_MODEL` | Codex default (`~/.codex/config.toml`) | Model for workers. |
| `CODEX_EFFORT` | Codex default | `model_reasoning_effort` for workers. Use `low` for monitor, `high` for builder and reviewer. |
| `INTEGRATION_BRANCH` | `integration/<YYYYMMDD>` | Target of `integrate`. |

Run logs are in `.agents/runs/<id>/` (git-ignored): `prompt.md`, `events.jsonl`, `stderr.log`, `result.json`, `changes.txt`, `review.md`.

## 7. Task spec rules

- One observable result per task. If the Goal needs "and", split it.
- Scope lists paths. Disjoint Scopes for tasks that run together. Two tasks that both touch `src/content/compare.json` or `src/lib/compare-v2.ts` must run one after the other (`depends_on`).
- Every acceptance criterion maps to a command or a visible result.
- Content tasks list their sources. The worker reads them in the task.
- Good sizes: one provider refresh, one news batch of up to 5 items, one page, one component.

## 8. Image generation

- Codex has the `image_generation` feature and the global `imagegen` skill. Use the **designer** role.
- Raw images go to `.agents/runs/<id>/images/`. Only the chosen, optimized file goes into `public/images/`.
- No generated provider logos, real people, or trademarks. Alt text for every image.

## 9. Failure handling

| Symptom | Action |
|---|---|
| `result.json` missing or empty | Read `.agents/runs/<id>/stderr.log` and the end of `events.jsonl`. Usually auth, model, or sandbox. |
| `status: blocked` | The Scope was too small or a dependency is missing. Fix the spec, then `run` again; the worktree and branch are reused. |
| `out_of_scope` not empty | Do not merge. Revert the extra files in the worktree or widen the spec on purpose. |
| Gate fails after `integrate` | `git merge --abort` is not possible after the merge commit; `git reset --hard <previous sha>` on the integration branch, then integrate the branches one by one. |
| Worktree locked | `git worktree prune`, then `swarm.sh clean <id>`. |
