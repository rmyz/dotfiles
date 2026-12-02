# Nightshift knowledge (indicators, wiki, memory)

Status: draft

## Reach
`/app/nightshift/knowledge` (tabs: `/knowledge_indicators`, `/wiki`, `/memory`). Role `elastic`. KI table URL state: `?search=<text>&type=match_query&selectedItem=<id>` (selectedItem opens the details flyout).

## Data
Run the one-time setup from `nightshift-automations.md` (roles, service accounts, `_enable`, `onboarding/enable`) first, or the page shows "Enable Elastic nightshift". Headers for internal APIs: `kbn-xsrf: x`, `x-elastic-internal-origin: kibana`, `elastic-api-version: 1`.
- Source: index one doc with `@timestamp` into any index, then `POST /internal/nightshift/sources` `{"title","description","esql":"FROM <index>"}`. Response `source.id` and `source.view_name` (`$.nightshift.sources.default.<slug>`).
- Features: `POST /internal/streams/<sourceId>/features/_bulk` `{"operations":[{"index":{"feature":{id,type:"entity",subtype:"service",title,description,properties:{name},confidence:90,tags:[],evidence:[],evidence_doc_ids:[]}}}]}`. Add `filter:{field,eq}` to a feature to get "Open in Discover".
- Queries: `PUT /internal/significant_events/queries/<id>` `{"title","esql":{"query":"FROM <view_name> | WHERE ..."},"severity_score":50,"description":"","source_id":"<sourceId>"}`. The PUT creates a backed rule, so Promote is disabled. Unback with `POST /internal/streams/queries/_demote` `{"queryIds":[...]}`.
- Wiki and memory indices do not exist on a fresh stack. Create `ai-index-idx-nightshift-wiki` and `ai-index-idx-nightshift-semantic-memory` with mappings `@timestamp` date, `type` and `tags` keyword, `attributes` flattened, then index docs with id `default:wiki_<type>_<slug>` or `default:memory_<slug>`.
  - Wiki doc: `type` (for example `service`), `title`, `description`, `content`, `tags:["wiki","<type>"]`, `attributes:{status:"established|tentative|archived",corroborations,slug,space_id:"default",version:1}`.
  - Memory doc: `type:"memory"`, `title`, `description`, `content`, `tags:["memory"]`, `attributes:{slug,space_id:"default",version:1,categories:[],references:[],created_at,updated_at,created_by,updated_by,impressions:0,conversions:0,last_impression_time}`. Add `attributes.archive_reason` (`manual`) for archived, `attributes.conversation_id` for a source task link.

## Doctor
`GET /internal/streams/_features` returns the seeded features, and `GET /internal/nightshift/wiki/pages` and `GET /internal/nightshift/memory/pages` return the seeded pages.

## Drive
1. KI tab: set `?search=<prefix>`. Rows have checkboxes (`aria-label="Select row N"`). Toolbar: `significantEventsAppBulkExcludeButtonButton`, `...KnowledgeIndicatorsToolbarRestoreButton` (shown on the Excluded filter), `...PromoteButton` (needs Type filter = Match query and an unbacked query), `...DeleteButton` (opens `significantEventsAppDeleteTableItemsModalDeleteButton`).
2. Row menu: `button[aria-label="Knowledge indicator actions"]`, items are `.euiContextMenuItem` (Exclude, Restore, Promote, Make expiring, Delete).
3. Flyout: click the KI title button in the row. Actions: `significantEventsAppKnowledgeIndicatorDetailsFlyoutActionsButton`, close `...FlyoutCloseButton`. Body link `significantEventsAppFeatureDetailsFlyoutOpenInDiscover`.
4. Wiki: click a page button in the sidebar. `nightshiftWikiPageRestore` (archived pages), `nightshiftWikiPageArchive` (opens `nightshiftWikiArchiveConfirm`, buttons `nightshiftWikiPageViewCancelButton`, `nightshiftWikiPageViewArchiveButton`).
5. Memory: `nightshiftMemoryArchiveToggle` (toggles archive/restore), `nightshiftMemoryDeleteButton` (opens `nightshiftMemoryDeleteConfirm`, buttons `nightshiftMemoryPageViewCancelButton`, `nightshiftMemoryPageViewDeletePermanentlyButton`), source task link `nightshiftMemorySourceTaskLink`. Archived pages need the Archived filter.
6. EBT clicks: with `telemetry.localShipper: true`, read DOM `data-ebt-action` / `data-ebt-element` / `data-ebt-detail`, then query ES index `ebt-kibana-browser` for `event_type: click` and `match_phrase` on `properties.target` with `data-ebt-action=<value>`, sorted by `timestamp` desc. Events arrive 10 to 20 seconds after the click.

## Gotchas
- `agent-browser click` is unreliable on EUI controls: use `eval` with `el.click()` and `document.querySelector('[data-test-subj=...]')`. Wrap multi-statement `eval` bodies in an IIFE, or a second `const` redeclaration throws.
- Select checkboxes and Promote: selection survives filter changes, but Promote only renders when the Type filter is exactly Match query.
- Excluding, deleting and promoting mutate seed data. Re-seed (features bulk index, `PUT queries`, then `_demote`) between runs.
- Wiki restore turns an archived page into `tentative`, not `established`.
- Clicking the memory source task link or Open in Discover navigates away. Add `a.addEventListener('click', e => e.preventDefault())` before `el.click()` to stay on the page; the EBT listener still sees the click.
- The Knowledge tabs (`data-test-subj=nightshiftKnowledgeTab-<id>`) carry `data-ebt-action`, `data-ebt-element` and `data-ebt-detail` (the tab id).
- `selectedItem=<id>` opens a query flyout by its query id. Feature ids are uuids: click the title button instead.
- A flyout Delete on a rule-backed query demotes the rule (the query stays as an unbacked KI) and its confirm tag is `confirmDeleteRule`. An unbacked query or a feature uses `confirmDeleteKnowledgeIndicators`.
- `agent-browser press Escape` may not close EUI modals in headless mode. Dispatch `new KeyboardEvent('keydown',{key:'Escape',code:'Escape',keyCode:27,which:27,bubbles:true})` on `document.activeElement`; a dispatch on `document` does nothing.
- The memory source task link action is `viewMemorySourceTask`. The wiki archive and memory delete confirm dialogs focus the confirm button on open.
- A daemon version mismatch restarts agent-browser and drops the login: sign in again at `/login`.
- Dev Kibana mid-session HMR can reset the page; reopen the URL and wait about 8 seconds before querying the DOM.
