# Nightshift landing and investigation flyout

Status: draft

## Reach
`/app/nightshift`. Card click opens the Agent Builder details flyout and sets `?investigationId=<id>`.

## Data
Investigations already on the stack: `GET /internal/investigations/investigations?per_page=20` (headers `elastic-api-version: 1`, `x-elastic-internal-origin: kibana`). Severity and status live in `.metadata`. Create more with the "Real significant event" request in the Data section of `nightshift-automations.md`.

## Doctor
The landing shows the severity tiles (Critical/High/Medium/Low).

## Drive
1. Click a card. URL gets `investigationId`, flyout shows Status/Severity/Assignees controls.
2. `aria-label="Change severity"` then menuitem Low. Expect `PUT .../investigations/<id>/severity` 200. Expect, without reload, tier list refetches (`severity=...` and `_severity_counts` GETs) and the card moving group.
3. `aria-label="Change status"` then Closed, confirm modal "Close investigation". Expect `PUT .../status` 200.
4. Close flyout (`aria-label="Close this dialog"`): URL param cleared.
5. Card assignee button (`aria-label="Add or change assignees"`), pick a user: `PUT .../assignees` 200, toast "Assignees updated".
Check refetches with `agent-browser network requests | grep -E "PUT|severity="`.

## Gotchas
- Closing declines proposals: destructive to seed data.
- Confirm the dev bundle is current: curl chunks listed by `agent-browser network requests` and grep the new symbol.

## Investigations list (`/app/nightshift/investigations`)
Selectors: `investigationsListSearch`, `investigationsListStatusFilter`, `investigationsListAssigneeFilter`, `investigationsListSeverityFilter`, `investigationsListDatePicker`, `investigationsListCount`, `investigationsListTable`, `investigationsListTitle-<id>`, date buttons `dateRangePickerPreviousButton|ZoomOutButton|NextButton`, `investigationsListDatePicker-refresh`.
Data: `node -r @kbn/setup-node-env x-pack/platform/plugins/shared/agentic_investigations/scripts/nightshift_seed_investigations.ts --kibana-url <kibana-url>` seeds 6 (default agent). For more than 20, POST `/api/agent_builder/conversations` with `template_id: "investigation"`, `agent_id: "elastic-ai-agent"`, `metadata: {status:"open",severity}`, then `_update` `.chat-conversations/_doc/<id>` `created_at`/`updated_at` as `kibana_system`. The list defaults to Last 48 hours and status Open.
Gotchas:
- The page shows the onboarding gate until the one-time setup in `nightshift-automations.md` Data steps 1-4 is done.
- `seed_nightshift_investigations.ts` needs the `nightshift.investigation` agent, which is missing until setup; its `--clean` runs first and deletes earlier seeds.
- `agent-browser press`/`keyboard` events and `agent-browser click` may not reach the page (no keydown fires, a title click opens no flyout), so Enter in the search does nothing. `eval` `.click()` still works. Drive search with a short Playwright script (`NODE_PATH=<repo>/node_modules node script.js`).
- Filter popovers opened with `eval` `.click()` do not close each other; stacked popovers are a harness artefact.
- Abort the list request to see the error state: `agent-browser network route "**/internal/investigations/investigations?*" --abort`, then `network unroute`.
