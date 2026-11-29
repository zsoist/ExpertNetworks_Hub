# CLAUDE.md

@AGENTS.md

## Claude-specific notes

Claude Code works in this repository in two ways:

- **Cloud session** (claude.ai/code). It has no access to the owner's computer, browser, or Cloudflare account. Its default lane is content research, code, CI, docs, and review. See `docs/AGENT-WORKFLOW.md`, section 1.3.
- **Orchestrator of Codex workers**, when the owner asks for a Codex swarm. See `docs/AGENT-WORKFLOW.md`, sections 2 to 9.

In both cases, obey "Work in parallel" in `AGENTS.md`. Antigravity can work in the same repository at the same time.

A cloud session can have an assigned branch name. Use it as the branch for the task, and write it in the claim comment.
