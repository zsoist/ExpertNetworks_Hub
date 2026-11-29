---
description: Pick and claim a task from the shared task board, then make its branch.
---

# Start a task

The protocol is in `docs/AGENT-WORKFLOW.md`, section 1. Read it first. This workflow is the checklist.

1. Make sure that the clone is this repository and is current:
   `git remote get-url origin` must contain `zsoist/ExpertNetworks_Hub`. Then run `git fetch origin`.
2. List the work in progress: `gh issue list --state open --label "status:claimed"`.
3. List the open tasks for you: `gh issue list --state open --label "agent:antigravity"` and `--label "agent:any"`.
4. Pick one task. Its **Scope** must not share a file with a claimed task. A locked file (`AGENTS.md`, "Work in parallel", item 4) must not be in another claim.
5. Claim it: add the labels `status:claimed,agent:antigravity`, and write the comment "Claimed by antigravity. Branch: antigravity/<n>-<short-name>".
6. Make the branch: `git switch -c antigravity/<n>-<short-name> origin/main`.
7. Run `npm ci`. Then start the work. Stay inside the Scope.
