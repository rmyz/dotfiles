---
name: ship-plan
description: Ship phase 1. Investigate a Kibana task in an existing feature worktree, write a short Markdown handoff, then spawn the implement session. Ship runs init-worktree, which starts this phase in the new worktree.
disable-model-invocation: true
---

# Ship: plan

Phase 1 of `ship`. The invariants, stops, and session rules in
`~/.agents/skills/kship/SKILL.md` apply; read that file first.

In OpenCode, this phase runs as the `ship-plan` agent and delegates routine I/O
(code inspection, CodeGraph queries, and commands) to the `build` subagent. Write
only the Markdown handoff.

## Guard

The working directory must be a Kibana feature worktree: inside a git worktree whose
current branch is not `main`. If it is not, stop and tell the user to run
`/init-worktree`.

Run ship's "First actions" step 1 from `~/.agents/skills/kship/SKILL.md`. The
`Worktree` path in the invocation prompt is the payload.

## Investigate

The invocation prompt is the full intake: a task description, issue link, PR, Slack
thread, screenshot, or Figma URL. Read everything it provides. If it has no task
input, ask once. Otherwise do not ask for more context.

Trace the affected flow end to end before proposing a solution. Prefer
`codegraph_explore` over grep-and-read loops. Read existing tests and patterns. Name
every expected file change and identify the smallest coherent implementation. Also
inspect affected Scout configs and state whether their required server settings are
compatible with the worktree's development stack. Record their exact config paths, or
state that no Scout config applies.

## Size the change

Estimate the changed lines. Above 500, split the work into slices. Each slice must
ship on its own: a refactor first, a feature behind a flag, or a server change with
no UI yet. Plan only the first slice and list the others under `Follow-ups`. Keep
one PR only when every split would merge unfinished or broken work. Record that
reason under `Size` in the plan.

## Plan the verification

Passing every acceptance criterion is the goal of the whole task, so plan the
verification from the criteria. Write them as a numbered list under
`## Acceptance criteria`, one observable behavior per item, with ids `AC1`, `AC2`, and
so on by position. Take them from the issue or task description. When the task has
none, derive them and mark them as derived. Do not split or merge them later.

Under `## Verification`, give every criterion at least one check and what passing
looks like: a scoped jest file, a `curl` call with the expected response, or browser
steps with the expected screen. A criterion with no check is a plan defect: fix it
before you write the handoff. A criterion a user can observe in the app needs a
check that runs in the app (browser steps or a request), not only a jest file. For
UI and API checks, name the feature file in
`~/.agents/skills/kibana-verify/features/` for the area, or state that none exists.
The plan must cover every criterion. Never drop, merge, or defer one.
Later phases verify the change with `kibana-verify`, which reports each criterion
as `pass`, `fail`, or `blocked`.
For a bug fix, add the reproduction that fails before the fix. Each implementation
step ends with its cheapest check: one jest file,
`node scripts/type_check --project <tsconfig.json>`, or one request. Never plan the
full `type_check` as a step check.

## Write the plan file

Write a standalone plan outside the repository:

```bash
WORK_ID=$(git branch --show-current | tr / -)
mkdir -p "$HOME/Code/ai-generated/$WORK_ID/plans"
PLAN_FILE="$HOME/Code/ai-generated/$WORK_ID/plans/ship-plan.md"
```

Keep it short and readable by the next session. Include the task, the
`Acceptance criteria` section, the linked issue and whether the PR closes or addresses it (or has none),
the relevant flow, expected file changes, the verification recipe, `Size` and
`Follow-ups` when the change was split or kept large, Scout config paths and
compatibility, and any known risks or open questions. Resolve decisions from the
task context.

## Cross-check the plan

When the estimated change is above 100 lines or touches more than 3 areas, run `cross-review` in Plan mode on the plan file, with the task as the intent. Skip this step for smaller changes. Update the plan for each Act-on finding.
A finding that changes the acceptance criteria, size, or scope falls under
`Stop and ask`. List the Consider findings under `Risks` in the plan. If `opencode`
is unavailable, report a blocker.

## Stop and ask

After the plan file is final, stop and ask the user for confirmation when the plan
deviates from the task. Examples:

- The plan cannot cover every acceptance criterion.
- The change exceeds 500 lines and you propose a split or keep it as one PR.
- The task appears unnecessary or already done.
- The plan changes existing UI copy.

State the deviation and your recommendation. Wait for the answer. Do not spawn the
`[IMPLEMENT]` session until the user confirms.

Set the card status:

```text
ORCA worktree set --worktree path:<worktree-path> --workspace-status in-progress --comment "Plan written" --json
```

Spawn the `[IMPLEMENT]` session following ship's "Spawning the next phase" procedure,
with payload branch, worktree path, and plan file path. Then end this session.
