# Link data — Synapse storyline (iteration file)

**Status: PARKED.** Resume after the Fabric naming iteration lands in `linkdata-fabric-storyline.md`.
Shared cmdlets (`Get-BapEnvironment`, FnO catalog, Dataverse tables, profile) take their final names from the Fabric decisions; this file then maps the Synapse-only steps around them.

## Draft discovery sequence (not yet iterated — skeleton from test-env recon)

| # | Concept (people language) | Current cmdlet | Shared w/ Fabric? | State on test env |
|---|---|---|---|---|
| 1 | Find the environment | `Get-BapEnvironment` | ✅ shared | works |
| 2 | Show the data-lake link — profile, lake folder mapping | `Get-PpeSynapseLinkProfile` | profile part shared | 1 profile → `cds_workspace` |
| 3 | Show linked Dataverse tables + sync state | `Get-PpeSynapseLinkTable` / `Get-PpeSynapseLinkTableState` | synapse-only | 5 tables, states present |
| 4 | Show FnO external tables — per-lake sync state | `Get-PpeSynapseExternalTable` (`-LakeName` filter, e.g. `cds2_*`) | catalog shared (`Get-PpeFnOTable`) | 0 rows (no FnO link on the test env) |
| 5 | Show the lake folders — container, CDM path, attached databases | `Get-PpeDataLakeFolder` | ? (parked on Fabric side) | 16 folders |

Discovery path diagram: [linkdata-synapse-discovery.html](linkdata-synapse-discovery.html) — the call order above, zero to full overview.

## To iterate later

- Concept names per step (same treatment as Fabric file).
- Whether Synapse keeps `PpeSynapseLink*` nouns throughout (current leaning: yes).
- Diagram node renames in `linkdata-synapse.html` / `.png` once names land.
- Validation on a lake/FnO-linked env: external-table rows, schedule shapes.
