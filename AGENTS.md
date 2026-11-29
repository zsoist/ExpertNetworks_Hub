# AGENTS.md

Instructions for every AI agent that works in this repository: Claude Code, Antigravity, Codex, and any other tool.
Antigravity and Codex load this file automatically. `CLAUDE.md` imports it for Claude Code.
Two or more agents can work at the same time. Before you start a task, read "Work in parallel" below.
Keep it short. Put details in `docs/`.

## What this repository is

- A static Astro site for <https://expertnetworks.net>.
- The repository is the CMS. Content is JSON in `src/content/`.
- There is no server, no API, no database, no admin panel, and no React.
- A push to the production branch deploys the live site. See `docs/DEPLOYMENT.md`.

## Terms

| Term | Meaning |
|---|---|
| provider | A company that the site profiles. This is the only term for the entity in the docs. |
| network | The name for a provider in code and URLs: `src/content/networks/`, `relatedNetworks`, `/networks`. |
| slug | The identifier of a provider or news item. It is the `slug` field and the file name without `.json`. |
| production branch | The Git branch that Cloudflare Pages deploys to the live site. It is not `main`. |

## Rules

1. `src/content.config.ts` is the source of truth for content shape. Change the schema before you add a field.
2. Do not write a fact that you did not read in a public source in this session. See `docs/CONTENT-GUIDE.md`.
3. Do not push to the production branch without the explicit approval of the owner. Get approval for each deploy.
4. Run `npm run verify` after each change to code or content.
5. Run `node .github/scripts/check-slugs.mjs` after each change in `src/content/`.
6. Describe only what the code does now. Do not describe the site as SSR, API-driven, or CMS-backed.
7. Keep the site static. A server, an adapter, or a runtime service is an architecture change. Ask the owner first.
8. Keep each fact in one doc. Link to the doc that owns the fact. See the doc map below.
9. When you change behavior, update the doc that owns that behavior in the same commit.

## Doc map

Each fact has one owner. Read the owner before you work on that topic.

| File | Owns |
|---|---|
| `README.md` | Purpose of the project, quick start, links. For human readers. |
| `AGENTS.md` | Agent rules, terms, repository map, commands, pitfalls. Shared by all agent tools. |
| `CLAUDE.md` | Imports `AGENTS.md`. Adds only Claude-specific notes (orchestrator role). |
| `docs/AGENT-WORKFLOW.md` | Multi-agent model: parallel work protocol (task board, claims, locked files, lanes), Codex worker roles, task specs, swarm scripts, merge gates, image generation. |
| `docs/ARCHITECTURE.md` | Build pipeline, page and component responsibilities, client scripts, compare page design. |
| `docs/CONTENT-GUIDE.md` | Sourcing rule, schema field reference, procedures for providers, news items, and compare config. |
| `docs/DEPLOYMENT.md` | Branches, Cloudflare Pages, Node version, CI, deploy procedure, dependency updates, known issues. |
| `docs/SECURITY.md` | Security posture, header policy rules, audit history. |
| `docs/TROUBLESHOOTING.md` | Symptoms, causes, and corrections. |
| `docs/archive/` | Historical files. Not maintained. Do not use them as a source of current facts. |

## Repository map

| Path | Content |
|---|---|
| `src/content.config.ts` | Zod schemas for the `networks` and `news` collections. |
| `src/content/networks/*.json` | One file for each provider. |
| `src/content/news/*.json` | One file for each news item. |
| `src/content/compare.json` | Compare page defaults, presets, matrix rows, and compare-only provider data. |
| `src/pages/` | Routes. One `.astro` file for each page. `networks/[slug].astro` makes one page for each provider. |
| `src/layouts/BaseLayout.astro` | Metadata, JSON-LD, header, footer, shared browser script. |
| `src/components/` | `Header`, `Footer`, `ParticleHero`, `TrackedNetworksMarquee`, `VsComparison`. |
| `src/lib/compare-v2.ts` | Compare view-model and HTML renderer. Used at build time and in the browser. |
| `src/scripts/compare-page.ts` | Compare page browser controller. |
| `public/_headers` | Security headers, CSP, and cache rules for Cloudflare Pages. |
| `scripts/verify-dist-links.mjs` | Internal link check on `dist/`. |
| `.github/scripts/check-slugs.mjs` | Cross-file slug check on `src/content/`. |
| `.github/workflows/verify.yml` | CI workflow. |
| `.claude/skills/` | Project skills: `add-news`, `refresh-provider`, `deploy`. `.agents/skills` links here for Codex. |
| `.agents/roles/` | Role prompts for Codex workers: builder, reviewer, tester, verifier, monitor, designer. |
| `.agents/tasks/` | Task specs for Codex workers. `_TEMPLATE.md` is the format. |
| `.agents/workflows/` | Antigravity slash commands: `/start-task`, `/ship`. Each one points to the doc that owns the procedure. |
| `.github/ISSUE_TEMPLATE/task.md` | Task format for the shared task board (GitHub issues). |
| `.agents/schemas/` | JSON Schema for the final report of each worker. |
| `scripts/agents/` | `swarm.sh` (dispatch, fan-out, review, status, clean), `gate.sh` (all checks in one command), `bootstrap-board.sh` (task-board labels and starter tasks). |

## Commands

| Command | Function |
|---|---|
| `npm ci` | Installs the locked dependencies. |
| `npm run dev` | Starts the local dev server. |
| `npm run build` | Builds the site into `dist/`. Validates all content against the schema. |
| `npm run verify:links` | Checks internal `href` and `src` values in `dist/`. Needs a build first. |
| `npm run check` | Runs `astro check` (TypeScript and template diagnostics). |
| `npm run verify` | Runs build, link check, and `astro check` in sequence. Default check before each merge. |
| `node .github/scripts/check-slugs.mjs` | Checks slugs, `relatedNetworks`, compare references, and logo paths. |
| `npm audit --audit-level=high` | Reports the advisories that make CI fail. |
| `scripts/agents/gate.sh` | Runs verify, slug check, and audit. The merge gate for every agent branch. |
| `scripts/agents/swarm.sh help` | Lists the swarm commands. See `docs/AGENT-WORKFLOW.md`. |

The required Node version is in `package.json` (`engines`). `.node-version` selects it for CI and Cloudflare Pages.

## Work in parallel

The full protocol is in `docs/AGENT-WORKFLOW.md`, section 1. The short form:

1. **The task board is GitHub issues.** Each task is one issue. Make an issue before you start work that has no issue.
2. **Claim before you edit.** Add the labels `status:claimed` and `agent:<your name>` to the issue. Write a comment with your branch name.
3. **Do not overlap.** Before you claim, read the open issues that have `status:claimed`. If the **Scope** of one of them includes a file in your Scope, do not start. Pick a different task or wait.
4. **Locked files: one claim at a time.** These files cause conflicts. Only one open claim can include each of them: `package.json`, `package-lock.json`, `src/content.config.ts`, `src/styles/global.css`, `tailwind.config.mjs`, `src/layouts/BaseLayout.astro`, `src/components/Header.astro`, `public/_headers`, `AGENTS.md`, `.github/workflows/`, and the four compare files (pitfall 4).
5. **One task, one branch, one pull request into `main`.** Start the branch from `origin/main`. Name it `<agent>/<issue number>-<short-name>`.
6. **Never change a branch that another agent owns.** Write a comment on its issue or pull request instead.
7. **The second agent to merge rebases.** Before you merge, rebase on `origin/main` and run the checks again.
8. **Report on the issue.** When you stop, write the status on the issue: done, blocked, or the next step. A question for the owner gets the label `owner-decision`.
9. **Deploys follow rule 3.** Merge into `main` is not a deploy. A deploy needs the owner's approval for that deploy. Ask in the issue or the chat, and wait.

Codex workers use task specs in `.agents/tasks/` and do not commit, push, merge, or deploy. See `docs/AGENT-WORKFLOW.md`, sections 2 to 4.

## Skills

| Skill | Use it to |
|---|---|
| `/add-news` | Add one news item from a public source. |
| `/refresh-provider` | Verify a provider profile again and update it. |
| `/deploy` | Deploy a verified branch to production. Only the owner starts this skill. |

## Pitfalls

1. **A push to `main` does not deploy.** The production branch is a different branch. See `docs/DEPLOYMENT.md`.
2. **A build can pass with a wrong slug.** The schema does not check `relatedNetworks` or `src/content/compare.json` references. Run the slug check.
3. **A build can pass with a broken UI.** Browser scripts find elements by `id`, class, and `data-*` attributes. If you rename one, update each selector that uses it.
4. **The compare page has three code files and one config file.** Keep `src/pages/compare.astro`, `src/lib/compare-v2.ts`, `src/scripts/compare-page.ts`, and `src/content/compare.json` aligned. Put render logic in `src/lib/compare-v2.ts` only.
5. **`public/_headers` contains the CSP.** A new external script, style, font, or embed needs a CSP change in the same commit. Do not remove the Cloudflare Web Analytics entries.
6. **File names in `public/` are case-sensitive in CI and on Cloudflare Pages.**
7. **CI fails on new high-severity advisories.** This can occur without a code change. See `docs/DEPLOYMENT.md`.
8. **Counts go stale.** Do not write the number of providers, news items, or pages in a doc. Give the command that produces the number.
