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
| 2 | Show the lake connection — is a lake attached, which one, lakehouse info | `Get-PpeLakeDetail` | `Get-PpeFabricLink` / `Get-PpeFabricConnection` / `Get-PpeFabricDetail` (or other) | fabric-only | exists — **rename OPEN, iterate here** |
| 3 | Show the Fabric target — workspace/capacity, migration status, eligible or not | — (gap: `fabric/workspaces`, `fabricShortcutMigration/eligibility`, `…/status`, `…/getclientidfromep` observed) | `Get-PpeFabricInstance` (or similar) | fabric-only | gap — **PARKED to a separate conversation** |
| 4 | List linkable Finance & Ops tables — what FnO tables can go into the link | `Get-PpeFnOTable` | `Get-PpeDataLinkFnOTable` | ✅ shared | exists — pending Data Link convention decision |
| 5 | List linkable Dataverse tables — what Dataverse tables can go into the link | `Get-PpeOdataEntity` | `Get-PpeDataLinkDataverseTable` | ✅ shared | exists — pending same decision; note: generic cmdlet, decide wrap vs reuse |
| 6 | Show existing Fabric links — what links exist, what they contain, shortcut state | partly `Get-PpeSynapseLinkProfile` (`LinkedToFabric` flag) | `Get-PpeDataLinkProfile` | shared (profile part) | **gap (partly)** — shortcut-level membership unconfirmed, needs lake-enabled env |
| 7 | Show the lake folders behind it — container, CDM path, attached databases | `Get-PpeDataLakeFolder` | — | ? | **PARKED — wait until Fabric relevance is confirmed** |

## Naming convention question (open)

User leaning: `PpeDataLink*` as the overall convention for cmdlets that have to do with Data Link **when talking about Fabric** (e.g. `Get-PpeDataLinkProfile`, `Get-PpeDataLinkFnOTable`, `Get-PpeDataLinkDataverseTable`), while the island-service detail cmdlets may keep `PpeFabric*` names (`Get-PpeFabricLink` / `Get-PpeFabricConnection` / `Get-PpeFabricDetail` for step 2 — to be iterated here).

- Step 2 candidates and their shades: **Link** (the configured link object), **Connection** (the attached lake/endpoint), **Detail** (the lake+herenow info incl. lakehouse). Pick after seeing a real `lakedetails` payload from a lake-enabled env.
- `PpeSynapseLink*` stays for the Synapse side (see parked file).

## Parked (do not work here)

- `Get-PpeFabricInstance` and everything about the Fabric target — separate conversation.
- Lake folders on Fabric — wait for relevance proof.
- Synapse storyline — `linkdata-synapse-storyline.md`, resume after Fabric naming lands.

## Decision log

| Date | Decision |
|---|---|
| | _none yet — fill as we iterate_ |
