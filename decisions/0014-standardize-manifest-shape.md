# 0014 — Standardize Manifest Shape Across Producers

- **Status:** Accepted (partially executed 2026-06-03 — see Outcome; amended 2026-10-26 for `inputs.index_coverage`; amended 2026-12-16 to allow a short record)
- **Date:** 2026-05-21
- **Deciders:** sole maintainer
- **Related:** [[0001-s3-as-contract-surface]], [[0004-cadence-aware-drift-detection]], [[0013-versioned-producer-outputs]]

## Context

`ARCHITECTURE.md` §3 "Producer Pattern" says every producer
publishes a manifest:

> **Manifest.** `MANIFEST.json` co-located with the artifact,
> listing files, sha256 sums, vintage, and generation timestamp.

Today two producers actually do, but their manifests **disagree on
shape**. A third producer (`bmf-master` and friends) doesn't emit a
manifest at all and writes a quality report instead. Net effect: the
ARCHITECTURE.md spec is aspirational; there is no single manifest
shape an agent or validator can rely on across producers.

### Current state, side by side

| Field | `sector-in-brief-data` `_manifest.json` | `bmf-lookups` `MANIFEST.json` |
|---|---|---|
| Filename | `_manifest.json` | `MANIFEST.json` |
| `vintage` | `"2026.05"` (dot) | `"2026_05"` (underscore) |
| Timestamp | `built_at`, local with tz offset | `generated_at`, UTC explicit |
| Build provenance | `git_sha` ✓ | absent |
| Input provenance | `inputs[]` array with `uri` + S3 ETag per input | `source.{workbook, extra_csv}` as filename strings |
| Per-file row count | `row_count` | `rows` |
| Per-file column count | absent | `cols` |
| Per-file schema info | `year_counts` (year breakdown) | `columns[]` (column names) |
| Per-file sha256 | ✓ | ✓ |
| Per-file bytes | ✓ | ✓ |

Each implementation has strengths the other lacks:
`sector-in-brief-data` carries `git_sha` + S3 ETags for inputs
(stronger lineage for debugging); `bmf-lookups` carries `columns[]`
per file (stronger schema validation for drift detection).
Neither is a strict superset.

Producers not yet emitting a manifest at all:

- `bmf-master` — writes `bmf_master_quality_report.json` instead
  (has row counts but no sha256 sums, no input provenance).
- `bmf-master-geocoded` — same pattern as `bmf-master`.
- `bmf-legacy` — same pattern.
- `core-990`, `core-legacy`, `core-panel` — write only quality reports today; manifests not yet emitted. `core-harmonized` is retired (intermediate-only build artifact, no contract per ADR 0015).
- `efile`, `merged` — not yet built.

### Why this matters

1. **Drift detection ([[0004-cadence-aware-drift-detection]])
   can't run cleanly across producers.** Each contract would need
   its own validator branch for whatever manifest shape (or
   absence of manifest) it happens to have. A unified shape lets
   one validator handle every contract.
2. **Idempotent re-publishing breaks down across producers.**
   `bmf-lookups` skips uploads whose sha256 is unchanged; the
   sector-in-brief pipeline doesn't read its own previous manifest
   for this purpose. Standardizing the manifest field set lets
   every producer adopt the same skip-decision logic.
3. **Cross-repo update agents ([[ARCHITECTURE.md]] §9 Loop 2) need
   a uniform target.** When a producer publishes a new vintage,
   the agent should be able to read one manifest schema and decide
   which consumers need pin bumps. Per-producer manifest shapes
   force per-producer agent prompts.
4. **The reference-implementation lesson from
   [[0013-versioned-producer-outputs]] generalizes.** Versioned
   subdirs without a per-vintage manifest leave the regression-
   checking question "are these the same bytes as last vintage?"
   answerable only by re-hashing. The manifest closes that loop
   cheaply.

## Decision

Standardize the manifest shape across all NCCS producers. Adopt the
union of the two current implementations' useful fields, resolve
name conflicts in favor of the more explicit version, and update
both reference implementations plus the unmigrated producers.

### Filename and location

```
s3://{bucket}/{key_prefix}/{vintage}/_manifest.json
s3://{bucket}/{key_prefix}/latest/_manifest.json
```

- **Filename: `_manifest.json`** (lowercase, underscore-prefixed).
  Rationale: the underscore prefix sorts metadata above data in
  `aws s3 ls` listings and visually distinguishes it from
  data files. `MANIFEST.json` (the uppercase form
  `ARCHITECTURE.md` §3 currently specifies) was an early
  convention; the newer producers settled on `_manifest.json`
  and the bias is to migrate the older one rather than push
  the newer two backward. `ARCHITECTURE.md` is updated in the
  follow-up of this ADR.
- **One manifest per vintage**, mirrored into `latest/` alongside
  the vintage data per [[0013-versioned-producer-outputs]]. The
  mirror is byte-identical.

### Schema

```json
{
  "vintage": "v2026.05",
  "built_at": "2026-05-21T13:09:18Z",
  "git_sha": "1b8ff6e",
  "inputs": [
    {"uri": "s3://nccsdata/geocoding/bmf-master/merged/bmf_master_geocoded.parquet", "etag": "\"abc...\""},
    {"uri": "repo://data/lookup/bmf_code_lookup.xlsx", "sha256": "def..."}
  ],
  "files": {
    "bmf_master.parquet": {
      "file": "bmf_master.parquet",
      "sha256": "...",
      "bytes": 12345678,
      "row_count": 1234567,
      "columns": ["ein", "name", "subsection_code", "..."],
      "year_counts": {"1989": 1234, "1990": 1235}
    }
  }
}
```

**Top-level fields:**

- `vintage` — string, the contract's vintage tag in the canonical
  format from [[0013-versioned-producer-outputs]] (e.g.
  `"v2026.05"`, `"v2026"`, `"v2026.05.21"`).
- `built_at` — string, ISO 8601 UTC with `Z` suffix
  (e.g. `"2026-05-21T13:09:18Z"`). Always UTC; no local-time
  offsets. Field name borrowed from `sector-in-brief-data`
  (active voice); UTC convention borrowed from `bmf-lookups`.
- `git_sha` — string, short git SHA of the producer repo at build
  time. NA-permitted only for builds that genuinely have no git
  context (rare; flag in the migration if a producer can't supply
  this).
- `inputs` — array of objects, each describing one input artifact
  the build consumed. Two shapes:
  - S3 input: `{"uri": "s3://...", "etag": "..."}` — the ETag is
    the S3 object's strong-consistency identifier for caching.
  - Local-repo input: `{"uri": "repo://path/inside/repo", "sha256": "..."}` —
    for producers that read files from their own repo (e.g.
    `bmf-lookups` reading `data/lookup/bmf_code_lookup.xlsx`).
  External HTTP inputs (e.g. the SOI 990PF xlsx in
  `sector-in-brief-data`) use the `uri` and a `sha256` of the
  fetched bytes. The validator differentiates by URI scheme; the
  contract YAML records expected input shapes per producer.
- `files` — object, one key per output artifact. The keys are the
  artifact filenames as they appear at the vintage prefix.

**Per-file fields:**

- `file` — string, redundant with the key but explicit for tools
  that consume the array form. Keep.
- `sha256` — string, sha256 of the file bytes.
- `bytes` — integer, byte size.
- `row_count` — integer, row count for tabular artifacts. NA for
  non-tabular files (a CSS file, a README).
- `columns` — array of strings, column names in publication order.
  For non-tabular files (manifests, READMEs), omit the field or
  set it to `null`.
- `year_counts` — object, `{"YYYY": int}` mapping. Optional;
  emit when the artifact has a temporal dimension and the
  producer knows the year column.

### Field-name decisions, where the two implementations disagreed

| Decision | Adopted | Rejected | Why |
|---|---|---|---|
| Timestamp key | `built_at` | `generated_at` | Active voice; "built" matches the build-step framing in CI |
| Timestamp tz | UTC `Z` | local with offset | One canonical interpretation; no DST math |
| Vintage format | `v{YYYY.MM}` per [[0013]] | `YYYY_MM` | See [[0013-versioned-producer-outputs]] |
| Row count | `row_count` | `rows` | Snake_case consistency with rest of schema |
| Column list field | `columns[]` (array of strings) | implicit / `year_counts` | Direct schema signal; drift detector compares column sets directly |
| Column count | derived from `len(columns)` | explicit `cols` | DRY — no redundant fields |
| Input provenance | `inputs[]` with `uri` | `source.{name: path}` | Uniform shape for any number of inputs of any kind |
| Filename | `_manifest.json` | `MANIFEST.json` | Sorts above data; signals metadata |

### What is *not* in the manifest (deliberately)

- **Schema types per column.** Parquet and CSV carry types
  inline; the manifest records column *names* and existence, not
  types. Type drift is detected by reading the file's own metadata,
  not the manifest.
- **Validation pass/fail.** Quality reports
  (`bmf_master_quality_report.json` etc.) stay as separate
  sibling files. The manifest is for byte-level identity +
  provenance; the quality report is for build correctness. They
  serve different agents.
- **External-consumer pins.** Consumers track their own pins in
  their own repos (and in the `consumers[]` block of the contract
  YAML). The manifest looks inward at what was built, not outward
  at who's using it.

### Scope

In-scope for this ADR:

- Migrate `bmf-lookups` from `MANIFEST.json` to `_manifest.json` and
  reshape the JSON to the unified schema.
- Migrate `sector-in-brief-data`'s `_manifest.json` to add the
  `columns[]` per file and switch `built_at` to UTC `Z` format.
- Add manifests to `bmf-master`, `bmf-master-geocoded`, `bmf-legacy`.
- Add manifests to `core-990`, `core-legacy`, and `core-panel`.

Out of scope:

- Producers not yet built (`efile`, `merged`). Apply the spec at
  build time.
- Per-column type schemas (deferred; revisit if drift detection
  needs them).

### Migration plan

Sequenced after [[0013-versioned-producer-outputs]] lands per
producer — vintage subdirectories are the precondition for
per-vintage manifests.

1. **`bmf-lookups`.** Rewrite `R/publish_lookups.R` to:
   (a) emit `_manifest.json` instead of `MANIFEST.json`;
   (b) rename `generated_at` → `built_at` with UTC `Z` formatting;
   (c) add `git_sha`;
   (d) restructure `source.{workbook, extra_csv}` to `inputs[]`
       with `repo://` URIs and sha256 of source files;
   (e) rename `rows` → `row_count`, drop `cols`;
   (f) keep `columns[]` as-is.
   The old `MANIFEST.json` stays readable for one deprecation
   window via a server-side copy on first migration publish.
2. **`sector-in-brief-data`.** Update `R/manifest.R`:
   (a) reformat `built_at` to UTC `Z`;
   (b) add `columns[]` per file (read from `arrow::schema()` of
       each output);
   (c) keep `year_counts` as the optional time-series breakdown.
3. **`bmf-master` + `bmf-master-geocoded`.** Extend
   `write_master_outputs()` and `master_geocoding.R`'s output
   write to emit `_manifest.json` alongside the parquet/CSV/dict.
   Reuse the (refactored) `bmf-lookups` helper logic.
4. **`bmf-legacy`.** Same pattern; piggyback on whatever helper
   the BMF master writes (the legacy pipeline reuses
   `nccs-data-bmf/R/config.R` helpers).
5. **`core-990`, `core-legacy`, `core-panel`.** Extend
   `R/08_upload.R` (and `R/run_build_panel.R` for the panel
   producer) to emit `_manifest.json` alongside the per-partition
   CSV outputs. All three share `R/08_upload.R`'s sync logic so a
   single helper covers them.

### Implementation notes

Worth lifting into a small shared helper *inside each producer
repo* (no cross-repo dependency — the helper is ~50 lines):

- `write_manifest(vintage, output_dir, outputs, inputs, ...)` —
  takes the local output directory, a named list of output
  metadata, and an input list; writes `_manifest.json`.
- `read_existing_manifest(s3_uri)` — fetches the existing vintage
  manifest for sha256-keyed skip decisions.
- `is_unchanged(existing_manifest, file, sha256)` — boolean for
  upload skip.

`bmf-lookups`'s `.read_remote_manifest` and `.hash_unchanged`
already cover (b) and (c); generalize them.

## Outcome (2026-06-03)

Reference implementation built and first two producers migrated via
nccs-data-bmf PR #14 (merged 2026-06-03, merge commit `5248ae4`):

- **`R/manifest.R`** (new) is the shared reference helper:
  `write_manifest()` emits the ADR 0014 shape, plus `git_short_sha()`,
  `manifest_input_repo()`, `read_existing_manifest()`,
  `manifest_unchanged()`.
- **`bmf-lookups` — LIVE & verified.** `_manifest.json` published to
  `s3://nccsdata/lookups/bmf/2026_05/` and `.../latest/` (6403 B each;
  shape validated against this ADR — PASS).
- **`bmf-legacy` — code landed, not yet emitted.**
  `run_legacy_pipeline.R` now writes a per-vintage `_manifest.json`
  (no `latest/`); appears on the next legacy run.

**Deviations recorded (in the contracts):**

1. **The dual-write is a *name* alias, not a *shape* shim.** During the
   90-day window (ends **2026-09-01**) `bmf-lookups` still writes the
   old filename `MANIFEST.json`, but with the **new** `_manifest.json`
   bytes — not the old `generated_at`/`source{}`/`rows`/`cols` shape. A
   consumer still reading `MANIFEST.json` by name therefore receives the
   new field set and must migrate. (The ADR text above implied byte
   continuity of the old *shape*; in practice continuity is of the
   *filename* only.) Flagged in `bmf-lookups.yml`.
2. **`bmf-legacy` `inputs[]` is not yet ADR-conformant.** It records the
   source archive *prefix* (`s3://nccsdata/legacy/bmf/`) with a `uri`
   but no `etag`, so the S3-input `{uri, etag}` form is unmet. Open
   producer TODO; flagged in `bmf-legacy.yml`.

**Not yet migrated:** `bmf-master`, `bmf-master-geocoded` (next agent
replication of `R/manifest.R`); `core-990`, `core-legacy`, `core-panel`
(still quality-report-only). `sector-in-brief-data` already emitted a
compatible `_manifest.json` pre-ADR and is the shape's other origin.

## Amendment 2026-10-26: `inputs.index_coverage` (e-file Phase 0)

**Why.** The e-file Phase 0 build reads its filing index from a mirror
(the GivingTuesday data lake) rather than from the IRS. In 2026 the
mirror skipped whole IRS monthly batches and the June vintage was built
short by 37,211 in-scope filings without any record of it. The producer
now runs a coverage gate before extraction (nccs-data-efile #17 added
the check, #18 wired it into the build): it compares the build index,
batch by batch, against the IRS annual index files, and stops the build
if a batch the IRS had already published is more than 5 percent absent.
The manifest has to say that the check ran, against which IRS files, and
what it saw, or a consumer cannot tell a checked vintage from an
unchecked one.

**Decision.** The `inputs` block may carry, beside the per-input
provenance entries, one named object per upstream verification that
conditions what the build consumed. The first is `index_coverage`:

```json
"inputs": {
  "index_coverage": {
    "enabled": true,
    "passed": true,
    "as_of": "2026-10-09",
    "max_missing_share": 0.05,
    "min_batch_filings": 100,
    "irs_index_files": [
      {"url": "https://apps.irs.gov/pub/epostcard/990/xml/2026/index_2026.csv",
       "retrieved_at_utc": "2026-10-09T14:02:11Z", "bytes": 41873362,
       "sha256": "...", "rows": 512404}
    ],
    "batches": [
      {"xml_batch_id": "2026_TEOS_XML_08A", "published": "2026-09-16",
       "n_irs": 31204, "n_ambiguous": 0, "n_in_index": 31204,
       "missing_share": 0, "status": "ok"}
    ],
    "failed": []
  }
}
```

- `enabled`: bool. When `false` the object carries only `reason`
  (`"opted out in config"`); the opt-out is recorded, never silent.
- `passed`: bool. Always `true` in a written manifest: the gate is
  strict, so a failed build writes nothing.
- `as_of`: date of the build index snapshot. Batches the IRS
  published after it are reported with status `after_snapshot`, not
  failed, so the field is also the vintage's IRS cutoff.
- `max_missing_share`, `min_batch_filings`: the thresholds in force.
- `irs_index_files[]`: provenance of each IRS index file read:
  `url`, `retrieved_at_utc`, `bytes`, `sha256`, `rows`.
- `batches[]`: one row per IRS batch in scope: `xml_batch_id`,
  `published` (from the batch ZIP's `Last-Modified` header; `null`
  when the server gave none), `n_irs`, `n_ambiguous` (short-year
  returns at the scope boundary, excluded from the denominator),
  `n_in_index`, `missing_share`, `status` (`ok`, `missing`, `small`,
  `after_snapshot`, `no_batch_id`, with ` (date_unknown)` appended
  when no publication date was available).
- `failed[]`: batch ids under the threshold; empty in a written
  manifest.

**Scope note.** The e-file producer's `inputs` is an object keyed by
input name (`nodc_concordance_sha`, `gt_lake_snapshot_timestamp_utc`,
and so on), not the `inputs[]` array this ADR specifies. That
pre-existing deviation is recorded in `contracts/efile.yml` and is
not changed here. Other producers that verify an upstream before
consuming it should add a sibling object under the same rule rather
than a top-level field: the manifest records what was built from, and
a coverage check is a statement about an input.

**Related.** [[0017-efile-phase-0-vertical-slice]] (the gate itself,
Outcome addendum of the same date); backlog Z31, Z32; governance
release-note cutoff line (backlog U2).

## Amendment 2026-12-16: a short record where no program reads the full one

**Decision.** The build record is the file `_manifest.json`.

1. A data set needs the full record only when a named program reads it.
   The full record is the one under "Schema" above.
2. Any other data set needs only a short record: `vintage`, `built_at`,
   `git_sha`, and the `row_count` of each file. The file name and the
   field names stay the same.
3. The short record is added when the upload code of a data set next
   changes for another reason. A missing record is not a project of its
   own.
4. The records that exist today stay as they are, and the code that
   writes them does not change.

A short record looks like this:

```json
{
  "vintage": "2026_12",
  "built_at": "2026-12-08T19:52:19Z",
  "git_sha": "76df495",
  "files": {
    "example.parquet": {"file": "example.parquet", "row_count": 1234567}
  }
}
```

**Why.** This record asked every producer for the full form. On
2026-12-16 we searched the code of the NCCS repositories and the public
packages of the Nonprofit Open Data Collective for programs that read a
build record. These do:

| Data set | What reads the record, and why |
|---|---|
| Sector in Brief panel files | The dashboard shows the version and build date, and takes its range of years from `year_counts` |
| Geocoded Unified BMF | The `panel990` package compares the size of a download with `bytes`. The EIN index build takes its version from it. The upload skips unchanged files |
| Unified BMF | The upload refuses to replace a dated folder with a different build |
| BMF lookup tables | The script that copies these tables into the `nccsdata` package compares each file with `sha256`. The upload skips unchanged files |
| EIN index, and the BMF crosswalks | The upload skips unchanged files |
| Harmonized CORE, and the saved earlier CORE files | The upload checks the saved copies and updates the folder's record |

We found no reader for the other data sets. For those, the record helps
only a person who asks which code made a file, and the short form answers
that.

A record also finds no error unless a program compares it with
something. From 2026-09-15 to 2026-12-08, `unified/bmf/latest/` held an
old build with a correct record beside it, and nobody noticed. The
checks that stop a bad upload protect users more.

**What this means now.** The CORE files in `processed/core/`,
`processed_legacy/core/` and `processed_merged/core/` have no record
today. Each gets the short form when its upload code next changes.

**What we give up.** A person cannot use a short record to check that a
download is complete. If a program later needs that, the data set moves
to the full record.

**Option not chosen.** We could remove the records that nothing reads.
They cost almost nothing to write, and an outside user may rely on one.

## Consequences

**Positive:**

- One manifest schema across all producers — one validator path,
  one agent prompt, one consumer-facing shape.
- Drift detection can check column-set equality directly from
  manifests rather than re-reading parquet schemas.
- Provenance is uniform: every artifact has git SHA + input
  identities recorded.
- Idempotent re-publish generalizes — every producer can adopt the
  same sha256-skip pattern.
- The contract YAML's `schema.source` field can point at
  `_manifest.json` consistently across producers (currently it
  varies — some point at a CSV dictionary, some at the manifest).

**Negative:**

- Each producer needs a publish-script edit. Reference
  implementations (post-migration `bmf-lookups`, post-migration
  `sector-in-brief-data`) make each one a small lift.
- `bmf-lookups`'s `MANIFEST.json` → `_manifest.json` rename is a
  soft break for any consumer reading the manifest path directly.
  Server-side copy keeps the old path alive during the deprecation
  window.

## Deprecation window

Per [[0001-s3-as-contract-surface]] default: 90 days. During
migration, producers can emit both `MANIFEST.json` and
`_manifest.json` (server-side copy) for one deprecation window.
After that, only `_manifest.json` is canonical.

## Follow-up

1. **Update `ARCHITECTURE.md` §3 Producer Pattern** to reference
   `_manifest.json` (lowercase, underscore-prefixed) and link to
   this ADR's schema. The current text references
   `MANIFEST.json` and predates the convergence work.
2. **Update each producer's contract YAML** `manifest.path` field
   to the new path (`{vintage}/_manifest.json` plus the
   `latest/_manifest.json` mirror) as that producer migrates.
   Replace the `null` placeholders in `bmf-master`,
   `bmf-master-geocoded`, and `bmf-legacy` once their manifests
   land.
3. **Schema for the manifest itself.** A JSON Schema (`_manifest.schema.json`)
   in this repo would let the validator type-check manifests
   before semantic-checking them. Defer until the validator is
   being built; not blocking.
4. The cross-cutting "Standardize manifest shape across producers"
   note in `contracts/bmf-master.yml`, `contracts/bmf-master-geocoded.yml`,
   `contracts/bmf-legacy.yml`, and `contracts/bmf-lookups.yml` Open
   items can be replaced with a `[[0014-standardize-manifest-shape]]`
   reference once this ADR is accepted. Same for any future core
   contracts.
