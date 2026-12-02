# rmyz-stack setup guide

The rmyz-stack is a set of agent skills for Kibana work. Its main flow, kship, takes one task (issue link, PR number, or text) to a draft PR on `elastic/kibana`. It runs without approval stops, in three agent sessions: plan, implement, review.

Other flows: `review-pr`, `unblock-pr`, `request-reviews`, `teardown`. They share the same building blocks. Open [rmyz-stack.html](rmyz-stack.html) for the diagram of how everything connects.

Source repo: https://github.com/rmyz/dotfiles/tree/main/agents (skills in https://github.com/rmyz/dotfiles/tree/main/agents/skills).

## What you need first

- [Orca](https://github.com/stablyai/orca) app, running. kship creates worktrees and terminals through the `orca` CLI.
- One agent CLI: Claude Code, Codex, OpenCode, pi, or Cursor. `spawn-session.sh` detects which one you run.
- A Kibana clone with remotes `origin` (your fork) and `upstream` (`elastic/kibana`).
- `gh` CLI, logged in.
- `agent-browser` CLI (used for QA demos).
- Optional: CodeGraph (`codegraph init` in the Kibana repo). Skills use it when `.codegraph/` exists.
- For the cross-model review only: OpenCode with the four reviewer agents (see "Cross review").

## Files to copy

Copy the folder `agents/skills/` to `~/.agents/skills/`. Skills call each other by the path `~/.agents/skills/<name>`, so the location matters. Also copy `agents/REVIEW.md` to `~/.agents/REVIEW.md`.

Required skills:

| Skill | Role |
|---|---|
| `kship` | Entry point. Holds shared rules. |
| `init-worktree` | Creates the Kibana worktree, bootstraps it, starts the plan session. |
| `ship-plan` | Phase 1. Investigates, writes the plan file. |
| `ship-implement` | Phase 2. Implements the plan. |
| `ship-review` | Phase 3. Verifies, reviews, creates the draft PR with a QA demo. |
| `spawn-session` | Starts the next phase in a new Orca terminal. |
| `kibana-dev-stack` | Starts Elasticsearch, Kibana, Storybook in Orca tabs. |
| `kibana-verify` | Recipes to prove a change works in the running app. |
| `cross-review` | Multi-model review used by `ship-review`. |
| `create-pr` | Opens the draft PR. |
| `orca-cli` | Orca CLI guide. Install the version that matches your Orca app. |
| `agent-browser` | Browser automation for demos. |

Optional: `teardown` (remove a finished worktree), `unblock-pr`, `review-pr`, `request-reviews`.

Symlink option: `agents/symlinks.sh` links `skills/` and `REVIEW.md` into `~/.agents/`. Run it from the `agents` folder.

Also copy the rules from `agents/AGENTS.md` into your agent's global instructions (for Claude Code: `~/.claude/CLAUDE.md`). The skills assume them.

## Edit before you use it

- `create-pr/SKILL.md`: replace the example fork owner `rmyz` and the team labels with yours.
- `AGENTS.md` "Kibana" section: replace remotes, team name, labels, Slack channel.
- `init-worktree/SKILL.md`: set Orca's project setting "Worktree Location" to the parent folder of your Kibana clone. Turn "Nest Workspaces" off. Worktrees are named `kibana-<branch>`.
- Check `kibana-dev-stack/scripts/*.sh` for ports and commands that fit your machine.

## How it works

1. You tell your agent: "use kship on <issue link | PR | task>".
2. `kship` loads `init-worktree`. It fast-forwards `main`, creates the worktree, runs bootstrap in an Orca tab, and starts a `[PLAN]` session there. The first session ends.
3. `[PLAN]` investigates, writes a short Markdown plan, and spawns `[IMPLEMENT]`. It never starts servers.
4. `[IMPLEMENT]` codes the plan, records deviations, and spawns `[REVIEW]`.
5. `[REVIEW]` checks the acceptance criteria, runs `cross-review`, applies confirmed fixes, runs lint, types, and tests, starts servers if needed (`kibana-dev-stack`), records a QA demo, and creates the draft PR with `create-pr`.

Handoff between phases is only: branch, worktree path, plan file path.

Rules worth knowing:

- Every process runs in its own visible Orca tab. Tabs stay open. Close them yourself.
- One Elasticsearch and one Kibana per worktree. None from the primary `main` worktree.
- kship stops only for a real blocker: unclear requirements, a failing check it cannot fix, an unresolvable conflict.
- The card status and comment in Orca show the current phase.

## Cross review

`cross-review` runs four reviewers on different models in OpenCode. From any other agent it shells out to `opencode run`. To use it:

- Install OpenCode.
- Copy `agents/opencode/agents/reviewer-*.md` to `~/.config/opencode/agents/`.
- Copy `agents/opencode/opencode.json` and edit the model names to ones you can use. The four reviewers use `github-copilot/...` models: `claude-opus-5.5`, `gemini-4-neon`, `gpt-6.2-sol`, `grok-4.7`. One GitHub Copilot login covers all four.

Without OpenCode, remove the `cross-review` step from `ship-review/SKILL.md`.

## Check it works

1. `orca status --json` returns the app state.
2. Start your agent in the Kibana clone and ask: "use kship to add a trivial log line in <small plugin>".
3. Watch the Orca tabs: bootstrap, then the `[PLAN]`, `[IMPLEMENT]`, `[REVIEW]` sessions.
4. Clean up with `teardown` when the PR is done.

## Known limits

- Orca is required. Outside Orca, `spawn-session.sh` only prints the command for the next session.
- The skills assume Elastic's Kibana repo layout and team workflow.
