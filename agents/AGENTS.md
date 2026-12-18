---
alwaysApply: true
---

<!-- CODEGRAPH_START -->
## CodeGraph

In repositories indexed by CodeGraph (a `.codegraph/` directory exists at the repo root), reach for it BEFORE grep/find or reading files when you need to understand or locate code:

- **MCP tool** (when available): `codegraph_explore` answers most code questions in one call — the relevant symbols' verbatim source plus the call paths between them, including dynamic-dispatch hops grep can't follow. Name a file or symbol in the query to read its current line-numbered source. If it's listed but deferred, load it by name via tool search.
- **Shell** (always works): `codegraph explore "<symbol names or question>"` prints the same output.

If there is no `.codegraph/` directory, skip CodeGraph entirely — indexing is the user's decision.

OpenCode puts the MCP server's key in front of each tool's name, so it lists this tool as `codegraph_codegraph_explore` where other agents list `codegraph_explore`; if the server is registered under another key, that key replaces the first `codegraph_`.
<!-- CODEGRAPH_END -->

## Subagents

- State whether a delegated task is inspection-only or may edit files.
- Use one writing worker per worktree. Read-only workers may run in parallel.
- Subagents return concise results to the parent agent.

## Code

Apply these rules whenever writing or editing code.

- Never add code comments. A comment means the code is not clear; simplify the code instead.
- No defensive code on trusted internal paths: no try/catch, existence checks, or fallbacks that the surrounding code does not need.
- Never cast to `any` (or `as unknown as`) to silence a type error; fix the type.
- Prefer early returns over nested conditionals.
- Match the surrounding file's style and reuse its helpers instead of introducing parallel patterns.
- Never format files. The pre-commit hook runs formatting; manual formatting causes spurious diffs.
- Keep PRs below 500 changed lines. If a PR exceeds 500 lines, assess whether it can be split into smaller coherent changes. Keep it together only when every split would merge unfinished or broken work.
- When you add telemetry, use EBT click tracking. Fetch the [EBT click tracking guidelines](https://github.com/elastic/observability-dev/blob/main/docs/telemetry/ebt-click-tracking-guidelines.md) with `gh api` and follow them.
- After any iteration that changes files, end the response with a brief summary naming each changed file and what changed.

### Tests

A test must fail when a real regression ships. Every test costs CI time, and every refactor must update it. Coverage is not a goal.

- Before you add a test, name the regression it catches in one sentence. If you cannot, do not add it.
- Test behavior that can break: branches, parsers, round-trips, form-to-request mapping, validation, sorting and ranking, state transitions, races and cancellation, error paths, and permission or space isolation.
- Keep tests that pin a known workaround, for example a third-party rendering bug. Keep the comment that explains the bug.
- Do not test constants, defaults, or static config against their own values.
- Do not test static copy, i18n strings, URL strings, aria attributes, or "renders X" checks without logic behind them.
- Do not test that a mock receives the props or arguments the code passes straight through.
- Do not test toast, analytics, or telemetry calls on their own.
- Do not add `it.each` rows that exercise the same branch.
- Do not test dead code. If only a test uses a function, delete both.
- If a test needs many mocks to reach a few lines of logic, extract the logic into a function and test that function.
- Use the cheapest level that catches the regression: unit, then integration, then Scout or FTR. Add one test per behavior.
- Verify your own work with throwaway scripts or the browser. Commit a check only if it meets these rules.
- Before you delete a test, find another active test that covers the same behavior. A skipped suite is not coverage.

### UI copy

- Never modify or rephrase existing UI text, labels, buttons, tooltips, error messages, or other user-facing strings automatically.
- If a task requires a change to existing copy, stop and ask for explicit confirmation with the exact proposed text. Wait for approval before editing the code or localization bundle.
- New copy needs no confirmation. Write it, follow the surrounding wording, and list it in the changed-files summary.

## Workflow

- Delegate open-ended exploration to a subagent whenever the answer is not a single known file. Work from its summary; do not stream long chains of file reads and searches into the primary session.
- In skills with an investigation phase, run the investigation through subagents
  and keep only the conclusions in the main session.
- Use `agent-browser` for web pages and the app under test. Use Orca's embedded
  browser only when the task needs a browser tab inside an Orca worktree.
- Use the agent's file read, search, and edit tools instead of `cat`, `head`, `tail`, `find`, `grep`, `sed`, and `echo` redirection. Reserve the shell for real commands: git, yarn, curl, servers, and scripts.
- If the agent has no file read tool, read files with `rg`, `cat`, or `sed -n` in
  the shell. Never use Python to read or search files.
- Use the agent's patch or edit tools for normal file changes. Use Python only for
  bulk transformations or generated files.
- Run repeated multi-line shell procedures from a script file instead of
  retyping them; server scripts live in `~/.agents/skills/kibana-dev-stack/scripts/`.
- To wait on an Orca terminal, block on `orca terminal wait --for exit` (commands)
  or `--for tui-idle` (agent sessions). Never poll a terminal with `sleep` loops.
- For GitHub content, fetch `raw.githubusercontent.com` or use `gh api`. Never
  fetch `github.com` HTML pages; they waste thousands of tokens on page chrome.
- Store generated artifacts under `~/Code/ai-generated/<work-id>/`. `<work-id>` is the
  current branch name with `/` replaced by `-`, or the issue number when there is no
  branch. Put plans in `plans`, screenshots and recordings in `demo`, and other
  standalone files in `files`. Stores shared across work live
  under `~/Code/ai-generated/files/`. Create the destination directory before writing. Use `/tmp` only for ephemeral
  process state such as locks and sockets.


## Prose

Apply to every response and to any text written for others: docs, commit messages,
PRs, issues, reviews, and Slack messages.

- Write in ASD-STE100 Simplified Technical English: short sentences, active voice,
  one instruction per sentence, plain words.
- Lead with the answer or result. No greetings, preambles, recaps, or sign-offs. The changed-files summary is the one exception.
- Use the fewest words that keep the useful facts. Cut filler ("in order to",
  "it is important to note"), hedging, and adverbs.
- State facts, numbers, and mechanisms. Not feelings or promotion ("robust",
  "seamless", "powerful").
- Name the actor. "The loader parses the file", not "the file is parsed".
- No em dashes. Use a period or a comma.
- Use sentence case for headings. Bold only what the reader must not miss.
- Use bullets only when they make the text shorter or easier to scan. Do not repeat
  them in a summary.

## Kibana

Apply this section only when the working directory is a clone or worktree of
`elastic/kibana`. Ignore it everywhere else.

### Remotes

- `origin` is the fork (`rmyz/kibana`); `upstream` is `elastic/kibana`.
- Diff, branch, and sync against `upstream/main`, unless the user names another
  branch. Never use `origin/main`: it is thousands of commits stale and is never
  synced.
- The clone also carries many other contributors' remotes. Never infer the fork as
  "the remote that is not `origin`".

### Review rules

- Before you write or review code, read and apply `~/.agents/REVIEW.md`.

### Pull requests

- Always create pull requests using the `create-pr` skill. Never create or push branches to `upstream` (`elastic/kibana`). Always push feature branches to the fork `rmyz/kibana` (`origin`) and target `elastic/kibana:main`.
- Post `/ci` only on a draft PR, and only after pushing changes. Never comment `/ci` on a ready (non-draft) PR because CI runs automatically. Post it only with `~/.agents/skills/create-pr/scripts/post-ci.sh <PR>`, never with `gh pr comment` directly. The script skips PRs that are not open drafts.
- After you push changes to a branch with an open PR, compare the PR description with the new diff. If the description no longer matches the changes, update it with `gh pr edit --body-file`. Keep the PR template structure.

### Local services

- Each worktree runs its own Elasticsearch and Kibana. The primary `main` worktree
  starts neither. Start Elasticsearch first, wait until it is healthy, then start
  Kibana. Ports and launch commands live in
  `~/.agents/skills/kibana-dev-stack/SKILL.md`: Elasticsearch from `9200` (step 1),
  Kibana from `5601` (step 2).
- `kbn <port>` sets `--port=<port>` and `--dev.basePathProxyTarget=<port+1>`, so each
  instance uses two ports: `<port>` and `<port+1>`. Never pass `--no-base-path`.
  Kibana always serves under a 3-letter prefix before `/app/`, for example `/kpd/app`.
- Before starting Elasticsearch, Kibana, or Storybook, run the server in a new Orca
  terminal (`orca terminal create`), so the user can read the logs there.

### Team config

Team: nightshift-context-and-research. Used when opening PRs and filing issues.

- `TEAM_LABEL`: `Team:nightshift-context-and-research`
- Issue repo and PR target repo: `elastic/kibana`; PR base branch: `main`
- `RELEASE_NOTE_LABEL`: `release_note:skip` — always, the user can modify them if needed
- `BACKPORT_LABEL`: `backport:skip` — always, the user can modify them if needed
- Version labels: none. They are added manually — never pass a version label.
- Commit types: `feat`, `fix`, `perf`, `refactor`, `test`, `docs`, `chore`
- Public channel: [#nightshift-context-and-research](https://elastic.slack.com/archives/C0BDYNH8T52)
