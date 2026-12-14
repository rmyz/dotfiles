# Nightshift onboarding and EBT click tags

Status: draft

## Reach
`/app/nightshift` in the default space only (other spaces show "only works in the default space"). `?onboarding=1` forces the onboarding on any state. Detection page: `/app/nightshift/detections/events`. Needs `nightshift.enabled`, `xpack.nightshift_investigations.enabled`, `telemetry.localShipper: true` in `config/kibana.dev.yml`. Role: `elastic`, trial license.

## Data
- Service account roles (needed before "Enable Elastic nightshift" works): `node -r @kbn/setup-node-env x-pack/solutions/observability/plugins/nightshift_investigations/scripts/create_service_account_roles.ts`.
- Automation for the automate step: `POST /internal/nightshift/automations` (headers `kbn-xsrf: x`, `x-elastic-internal-origin: kibana`, `elastic-api-version: 1`) body `{"name":"x","isEnabled":true,"trigger":{"rows":[{"kind":"alert","ruleNamePattern":"zzz-no-match"}]},"execution":{},"completions":[{"action":"create_investigation"}],"runtime":{}}`. Delete with `DELETE /internal/nightshift/automations/<id>`.
- A trial investigation comes from clicking Investigate on a suggestion. It takes about 1 minute to turn into "View results".

## Doctor
`GET /internal/nightshift/onboarding` returns `{"agent_installed":true,...}` and the onboarding page shows the "Get started" stepper.

## Drive
EBT click events: the local shipper writes them to `ebt-kibana-browser` with `event_type: click`. `properties.target` is the DOM ancestor chain as `name=value` strings. Filter the `data-ebt-action|element|detail=` entries. Query:
`POST ebt-kibana-browser/_search {"sort":[{"timestamp":"asc"}],"query":{"bool":{"filter":[{"term":{"event_type":"click"}},{"range":{"timestamp":{"gte":"<time before click>"}}}]}}}`
(`ebt-kibana-browser-click-with-action` is not populated by the local shipper.) Events arrive within about 1 s.
1. Real mouse click: `agent-browser eval` the element centre (`getBoundingClientRect`), then `agent-browser mouse move x y`, `mouse down`, `mouse up`. Expect one event per click.
2. Setup prompt: `[data-test-subj=nightshiftSetUpServiceAccount]` then steps Add data (Proceed), Connect other sources (Skip this step), Run your first investigation, Create first automation.
3. Step links: `[data-test-subj=nightshiftOnboardingStepLink-<addData|connectSources|investigate>]` jump back to a step.
4. Investigate step: `nightshiftOnboardingSuggestionInvestigateButton`, custom question `nightshiftOnboardingCustomPrompt` then `nightshiftOnboardingInvestigateButton`, `nightshiftOnboardingProceedToAutomationButton`.
5. Automate step: `nightshiftOnboardingTrialInvestigationOpen` (View results), `nightshiftOnboardingCreateAutomation`, `nightshiftOnboardingEditAutomation` (opens detail flyout; `automationActionsButton` then `automationDeleteButton` opens the delete modal with `nightshiftOnboardingDeleteAutomationCancel` and `...Confirm`), `nightshiftOnboardingDoneButton` or `nightshiftOnboardingFinishButton`.
6. Intro banner (only on the first three steps): `nightshiftOnboardingIntroVideoPreview`, `nightshiftOnboardingIntroVideoClose`, `nightshiftOnboardingIntroBannerDismiss`.
7. Compare the attributes on the button (`dataset.ebtAction`, `ebtDetail`) before the click with the recorded event. They must match for buttons whose step changes on click.

## Gotchas
- A tab can stop receiving mouse input after a reload. Open a new tab (`agent-browser tab new <url>`, close the old one) and set the viewport to 1920x1080 again.
- The onboarding hides once the space has an automation, or after Done or Skip (local storage). Use `?onboarding=1` and `agent-browser eval "localStorage.clear()"`.
- The click tracker reads `data-ebt-*` on `window` after React has flushed the click's state update. A button that re-renders into another step on click reports the new step's tags.
- Try again needs a failed or empty suggestions run. Mock it: `agent-browser network route "**/internal/nightshift/onboarding" --body '{"agent_installed":true,"execution":{"execution_id":"m","started_at":"2026-11-25T10:00:00Z","finished_at":"2026-11-25T10:01:00Z","status":"failed"}}'`, then `network unroute`. Disclose the mock.
- The detection no-sources callout needs zero sources and detection history. Mock `**/detection/_overview?from=201*` with `{"entities":0,"knowledge_indicators":0,"active_rules":0,"detections":3,"significant_events":1}`.
- `agent-browser click @ref` can be swallowed. Use the mouse sequence above.
- Do not use `cat > /dev/null` in a shell step: it waits for stdin.
