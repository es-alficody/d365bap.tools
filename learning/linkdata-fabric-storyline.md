# Link data — Fabric storyline (iteration file)

Active iteration file. Synapse lives in `linkdata-synapse-storyline.md` (parked until Fabric naming is done).

## Vocabulary (open question)

- Maker portal (`make.powerapps.com`) left nav says **Link data** (verified in browser 2026-12-06).
- PPAC name possibly **Data Link** (unverified — user recollection). **TODO:** confirm where "Data Link" appears before blessing a `PpeDataLink*` noun.

## Discovery sequence — current state of an env and its Fabric configuration

Read top to bottom: the order a discovery flow needs.

| # | Concept (people language) | Current cmdlet | Candidate name(s) | Shared w/ Synapse? | State |
|---|---|---|---|---|---|
| 1 | Find the environment — which env, region, island | `Get-BapEnvironment` | — (keep) | ✅ shared | exists |
| 2 | Show the lake connection — is a lake attached, which one, lakehouse info | `Get-PpeLinkData` (renamed from `Get-PpeLakeDetail`; file+function+examples+manifest, no signature change) | fabric-only | exists, renamed — **DECIDED** |
| 3 | Show the Fabric target — workspace/capacity, migration status, eligible or not | — (gap: `fabric/workspaces`, `fabricShortcutMigration/eligibility`, `…/status`, `…/getclientidfromep` observed) | `Get-PpeFabricInstance` (or similar) | fabric-only | gap — **PARKED to a separate conversation** |
| 4 | List linkable Finance & Ops tables — what FnO tables can go into the link | `Get-PpeLinkDataFinOpsTable` (renamed from `Get-PpeFnOTable`; ERP-full `FinOps` suffix, consistent with decided `Get-PpeLinkData`) | ✅ shared | exists — **DECIDED** |
| 5 | List linkable Dataverse tables — what Dataverse tables can go into the link | `Get-PpeLinkDataDataverseTable` (renamed from `Get-PpeDataLinkDataverseTable` to lock the `LinkData` family, 2026-12-06) | ✅ shared | exists — **DECIDED** |
| 6 | Show existing Fabric links — what links exist, what they contain, shortcut state | partly `Get-PpeSynapseLinkProfile` (`LinkedToFabric` flag) | `Get-PpeLinkDataProfile` | shared (profile part) | **gap (partly)** — shortcut-level membership unconfirmed, needs lake-enabled env |
| 7 | Show the lake folders behind it — container, CDM path, attached databases | `Get-PpeDataLakeFolder` | — | ? | **PARKED — wait until Fabric relevance is confirmed** |

Discovery path diagram: [linkdata-fabric-discovery.html](linkdata-fabric-discovery.html) — the call order above, zero to full overview.

## Recon findings — Fabric-linked env (2026-12-06, sanitized package from partner thread)

Dataverse gives full coverage; Athena returned HTTP 500 with empty body on **every** endpoint **even though this env is Fabric-linked** (active sync today). So the 500s are an auth/request problem on our side, not "no lake". Athena cmdlets stay unvalidated.

- **Two profiles**: classic `cds_*` (`LinkedToFabric:false`, no Delta/incremental) and `CDS2_*` (`LinkedToFabric:true`, `EnabledForDeltaLake:true`, `EnabledForIncrementalUpdate:true`). The Fabric link **is** a `synapselinkprofile`.
- **Lake folder flags it**: the `cds2_workspace` folder carries `extendedproperties = {"IsActiveFabricProfile":true}`. 20 folders total; only `cds2_workspace` has a `synapsedatabase` (named `cds2_workspace`, with `workspacename`, `serverlesssqlendpoint`, `lakehouseid`).
- **External states are the FnO/Fabric table sync**: rows for standard FnO tables (`custtable` 13k rows, synced today; `ledgerchartofaccounts`) carry `entityname`, `tablestate`, `tablestatev2`, `trinostate`, `lakehouseshortcutstate`, `lastsyncstate`, `recordcount`, `lastsynchronizedon`, `synapsedatabasename`, `synapseworkspacename` + expanded `datalakefolder`. All fields our `Get-PpeSynapseExternalTable` projects — validated.
- **Profile entities**: 126 total (our nextLink pagination was the right call — the test env only had 5). `entitysource=1` marks FnO-sourced tables (e.g. `mainaccount`) vs `0` for Dataverse. Our `EntitySource` output covers the split.
- `$top=0` returns 400 ("Invalid value for $top") — use `$count=true&$top=1` for counts (our cmdlets never use `$top=0`; note for future recon scripts).
- Schedules: `Snapshot` (type 0, 240 min) on classic profile, `IncrementalUpdate` (type 1, 15 min) on Fabric profile — no cmdlet yet, low priority gap.

## Naming impact (for the step-2 decision)

- The Fabric link is fully visible in Dataverse: profile flag + folder flag + external-state rows. That strengthens `Get-PpeFabricProfile` (the link **is** a profile) and the step 2+6 merge case (one cmdlet over profiles + members).
- `Get-PpeLakeDetail` (Athena `lakedetails`) remains the only source for lakehouse info — but is unproven until the Athena auth problem is cracked (browser capture of a working Link-data page, or corrected audience/headers).
- Proposed small code change (no signature impact — output properties only): parse `extendedproperties` JSON in `Get-PpeSynapseLinkProfile` into computed `LinkedToFabric`, `DeltaLakeEnabled`, `IncrementalEnabled` flags so Fabric vs classic is visible in the table view. Awaiting go-ahead with the naming decision.

## Naming rounds (step 2)

### Round 1 — rejected by user: Link / Profile / Detail
Reason: for technical super-users, names must make sense from the ERP landscape — not internal API names. (`Get-PpeFabricLink`, `Get-PpeFabricProfile`, `Get-PpeFabricDetail` all framed the platform side, not the ERP admin's mental model.)

### Round 2 — ERP-vocabulary candidates (DECIDED: `Get-PpeLinkData`)
Round 1 rejected (platform-framed, not ERP-framed). Round 2 weighed `Get-PpeDataLink` (portal's own word; ambiguous on dual-link envs; PPAC "Data Link" wording still unverified), `Get-PpeLakeLink` (ERP word for where data lands; silent on Fabric), `Get-PpeEntityStoreLink` (native super-user concept, successor framing; longest; legacy-confusion risk). Picked `Get-PpeLinkData` — the Link data page's own name, source-neutral.
Follow-up: step-6 `DataLinkProfile` idea now has inconsistent word order (`LinkData` vs `DataLink`) — align when step 6 is iterated. The cmdlet is still Athena-only (500s everywhere); Dataverse backing and/or Athena auth remain open.
- `Get-PpeDataLink` — "Show the data link." The portal concept's own word; shortest; family potential with a step-6 `DataLinkProfile` (links → link details, like Solution → SolutionHistory). Open: PPAC "Data Link" wording unverified (web search inconclusive); singular is ambiguous when an env carries both Synapse and Fabric links (a dual-link env has both).
- `Get-PpeLakeLink` — "Show the lake link." Lake = the ERP person's word for where data lands (ADLS then, OneLake now); no vendor jargon to age out. Risk: Fabric purists read shortcuts, not a lake link; says nothing Fabric-specific to a Fabric-first audience.
- `Get-PpeEntityStoreLink` — "Show the entity-store link." Entity store is the ERP super-user's native concept (in-box operational store, Power BI direct); this link family is its successor. Risks: longest name; confusion with the legacy in-box Entity Store now being retired; means nothing to Fabric-only newcomers.

### Round 2 — step 4 candidates (DECIDED: `Get-PpeLinkDataFinOpsTable`, full ERP term over the `FnO` abbreviation)
ERP lens, same as step 2: `Get-PpeLinkDataFinOpsTable` (consistent with decided `Get-PpeLinkData`; spells out Finance & Operations instead of abbreviating FnO; longest at 26 chars), `Get-PpeDataLinkFnOTable` (user's earlier words; revives the LinkData-vs-DataLink order question), keep `Get-PpeFnOTable` (zero churn; already ERP-sensible — "Finance and operations tables" is the MS Learn term; but says nothing about Link-data membership). Note the asymmetry this round surfaces: the catalog source (Athena `fnoTables`) is unproven everywhere, while *linked* FnO tables are already visible via `entitysource=1` profile entities.

### Round 1 — step 5 candidates (DECIDED, then realigned 2026-12-06: `Get-PpeLinkDataDataverseTable` — `LinkData` family locked; `DataLink` order dropped)
ERP lens, same as steps 2/4: `Get-PpeLinkDataTable` (family-consistent; ERP-correct word "tables", sidestepping the DMF "data entities" collision; short; new thin wrapper to maintain), `Get-PpeDataLinkDataverseTable` (user's earlier words; fully explicit at 29 chars; revives the LinkData-vs-DataLink order question), keep `Get-PpeOdataEntity` (zero churn; proven; already does the catalog job — but says nothing about Link data and "entity" collides with F&O data entities in ERP heads). Unlike step 4, the catalog leg here is proven Dataverse reads; only the linked-set join is future work.

## Naming convention (LOCKED 2026-12-06)

`PpeLinkData*` for the Link-data family: `Get-PpeLinkData`, `Get-PpeLinkDataFinOpsTable`, `Get-PpeLinkDataDataverseTable`, future `Get-PpeLinkDataProfile` (step 6). The `DataLink` word order is dropped. `PpeSynapseLink*` stays for the Synapse side.

- Step 2 candidates and their shades: **Link** (the configured link object; portal says "Fabric Links"), **Connection** (the attached lake/endpoint; setup wizard says "configure a connection" — but "connection" already means API connectors in PP, collision risk), **Detail** (most literal to the `lakedetails` payload), **Profile** (pairs with the `SynapseLinkProfile` family and the `LinkedToFabric` profile flag — but collides conceptually with step 6's `DataLinkProfile`; resolve the two together).
- `PpeSynapseLink*` stays for the Synapse side (see parked file).

## Parked (do not work here)

- `Get-PpeFabricInstance` and everything about the Fabric target — separate conversation.
- Lake folders on Fabric — wait for relevance proof.
- Synapse storyline — `linkdata-synapse-storyline.md`, resume after Fabric naming lands.

## Decision log

| Date | Decision |
|---|---|
| 2026-12-06 | Root locked: `PpeLinkData*` family for all Link-data cmdlets; `DataLink` order dropped |
| 2026-12-06 | Step 2: `Get-PpeLinkData` (show the lake connection) |
| 2026-12-06 | Step 4: `Get-PpeLinkDataFinOpsTable` (full ERP term over `FnO`) |
| 2026-12-06 | Step 5: `Get-PpeLinkDataDataverseTable` (renamed from `Get-PpeDataLinkDataverseTable` for family order) |
| 2026-12-06 | Step 6 direction: `Get-PpeLinkDataProfile` (gap — shortcut membership unconfirmed, needs lake-enabled env) |
