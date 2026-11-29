---
description: Finish a claimed task. Rebase, run all checks, open the pull request into main, merge when CI passes.
---

# Ship a task

The procedure is in `docs/AGENT-WORKFLOW.md`, section 1.5. This workflow is the checklist.

1. Commit all work. Run `git status`. The tree must be clean.
2. Rebase: `git fetch origin && git rebase origin/main`. Resolve conflicts as section 1.6 says.
3. Run all checks. Stop if one fails:
   `npm ci && npm run verify && node .github/scripts/check-slugs.mjs && npm audit --audit-level=high`
4. For a UI change, start `npm run dev`, open the changed pages in the browser at desktop and phone widths, and look for console errors.
5. Push the branch. Open the pull request: `gh pr create --base main --fill --body "Closes #<n>"`. Fill in the pull request template.
6. Wait for CI: `gh pr checks <pr> --watch`. The `verify` check must pass.
7. If the pull request changes a locked file, ask Claude for a review in a pull request comment. Wait for the review.
8. Merge: `gh pr merge <pr> --merge --delete-branch`.
9. Write the result on the issue.
10. A merge does not deploy. To deploy, ask the owner for approval, then follow `docs/DEPLOYMENT.md`, section 5.
