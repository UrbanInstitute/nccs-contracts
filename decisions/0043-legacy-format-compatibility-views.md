# 0043 - Legacy-Format Compatibility Views + Plug-and-Play Mapping Tables

- **Status:** Accepted (2026-07-26; maintainer decided after demand check). Amended 2026-12-08: Decision 2 changed, one name table for both old formats (see the Amendment section; decided by the maintainer on merge).
- **Date:** 2026-07-26
- **Deciders:** sole maintainer (demand confirmed: Jesse Lecy and Lewis
  Faulk prefer the legacy formats; acknowledged minority of users)
- **Related:** [[0016-no-canonical-cross-dataset-merge]], [[0035]] (frozen
  harmonized surface for the same constituency), [[0036]] (EIN2 bridge
  precedent: compatibility bridges over parallel products), [[0042]]
  (vintage/latest layout these adopt), [[0014]] (manifests)

## Context

NCCS stopped producing new vintages in the legacy NCCS file formats
(e.g. CORE-YYYY-501C3-NONPROFIT-PC). Established researchers who built
long-lived code against those shapes prefer them, though they are a
minority of users and the formats embed the defects the harmonized
rewrite fixed. The house pattern for this constituency has been
compatibility bridges, not parallel products (EIN2, the frozen
harmonized surface). Resuming the legacy pipelines proper would sign a
permanently poorer schema up for contracts, drift, and retention.

## Decision

1. **Mechanical compatibility views, not a pipeline.** At each merged
   CORE panel publish, `nccs-data-core` auto-generates legacy-shaped
   files: legacy filenames and column names via the REVERSED
   `*_crosswalk_FINAL` mappings, legacy tscope/fscope splits derived as
   explicit predicates (subsector x form) on the harmonized panel. No
   per-release curation; the generator script is the product.
2. **Plug-and-play mapping tables, published as data** (parquet + CSV +
   manifest + v{YYYY_MM}/ + latest/ per [[0042]]):
   - `legacy-column-map`: legacy_name, harmonized_name, family, dtype,
     coverage years, transform notes (the FINAL crosswalks turned
     outward).
   - `legacy-scope-map`: each legacy tscope/fscope as a machine-readable
     filter predicate on the harmonized panel.
   Together with EIN2 ([[0036]]) these make old-vs-new merges a pure
   join exercise.
3. **Format-compatible, not bit-identical: stated loudly.** View values
   are the harmonized, quality-gated values under old names; they will
   NOT match pre-rewrite downloads byte-for-byte. Every view ships this
   note in its dictionary and catalog entry.
4. **Scope: CORE families only.** BMF legacy format is out of scope
   until a named consumer requests it.
5. Views pass the standing validation gate ([[0042]] §4) against the
   merged panel they project (row parity per scope predicate, no NA
   coercion through the rename).

**6. Legacy-only column preservation (amended 2026-07-26 after full
crosswalk audit: 171 PZ + 82 PF unmapped legacy columns; narrowed
2026-07-28 to a single table).** ONE metadata table preserves the
per-(EIN, tax_year) curation worth carrying forward, published with the
standard vintage/latest layout and manifests:

- `core-legacy-classification-provenance`: reported NTEE per year,
  NTEESRC, confidence, OUTNCCS/OUTREAS scope flags (the time dimension
  ntee-resolved's per-EIN aggregate lacks). 22 PZ + 13 PF columns.

Explicitly NOT preserved (documented in the catalog):

- **Imputation-provenance pairs** (29 PZ `*Code`/`*Yr` columns plus
  GovGtEstimate). Historically authorized-users-only, so not publishing
  them continues the existing restriction rather than removing something
  users have. This retires the ADR 0043 Decision Point C: there is no
  publish-or-restrict question left to answer.
- **Filing provenance** (DLN/DOCLOCNO, SOURCE, DocCD/CODE990, RECCODE;
  6 PZ + 5 PF columns). These do not support CORE-to-e-file linkage and
  should not be preserved on that hope: DLN runs only 2000-2010 (PZ) and
  1999-2010 (PF), with 1997-1999 carrying it under the different name
  DOCLOCNO, so it stops at roughly the point 990 e-file XML begins.
  Linking CORE records to e-file filings requires a record-linkage
  procedure of our own, which is its own ADR, not a preserved column.
- BMF-duplicate descriptors (join the Unified BMF) and internal QA
  plumbing.
- **NTEE hierarchy derivables** (subsector, major group, division:
  lookup functions of the code). These belong in a dedicated NTEE
  metadata table rather than a CORE-legacy table, and are routed to
  their own ADR + PR. That ADR must reconcile with what already exists
  rather than duplicate it: `lookups/bmf/` already publishes
  `ntee_code`, `ntee_common_code`, `ntee_code_major_group` and
  `nteev2_subsector`, and `crosswalks/ntee-resolved/` already carries
  per-EIN resolved NTEE under ADR 0034. The open question it decides is
  ownership, since those artifacts are produced by `nccs-data-bmf`
  while the legacy NTEE columns here are CORE-side.

Unmapped PF form line items (P1GOODS, P6INVTAX, P6TXRFD, P2EYASST) are
a harmonization gap routed to the nccs-data-core crosswalk workflow,
not metadata.

**7. Consumer surface.** The CORE catalog's classic section gains a
"rebuilding the fully expanded record" join recipe; the nccsdata package
gains a thin reader for the metadata table, following the existing
`nccs_read_core()` conventions:

```r
nccs_read_core_metadata(tax_year, form, columns = NULL, cache = TRUE,
                        collect = TRUE)
```

It resolves the vintage/latest S3 path for
`core-legacy-classification-provenance`, fetches the parquet (through
the same cache as `nccs_read_core()`), and returns one row per
(EIN, tax_year) so the caller can join it onto a harmonized panel they
already hold. It does no joining, no reshaping and no scope filtering:
those stay the consumer's business per ADR 0016. A one-shot expand
helper that performs the join waits for demonstrated demand per the
ADR 0024 graduation rule.

## Consequences

- Jesse/Lewis-style consumers get new years in their preferred shape,
  carrying the harmonization fixes invisibly.
- Marginal cost per release is one script run; the poorer schema never
  re-enters the canonical surface (ADR 0016 intact).
- New contracts: `core-legacy-compat.yml` (views) + the two mapping
  tables; catalog page for the compat family.

## Deprecation window

None: purely additive.

## Amendment 2026-12-08: one table of old and new column names

**What changed.** Decision 2 asked for a table named `legacy-column-map`
that gives the current CORE column name for each original NCCS column
name. NCCS will publish one table that does this for both old formats,
and will not publish a separate table for each. The second table in
Decision 2 (`legacy-scope-map`, the old file groups written as filters)
does not change.

**Why.** There are two sets of old column names, and users of both ask
the same question: "what is this column called now?"

| Old format | Example | Where the mapping is today |
|---|---|---|
| Original NCCS names, 1989 to 2011 | `TOTREV` | Not published. In `nccs-data-core` only: `data/crosswalks/legacy_pz_crosswalk_FINAL.csv` (359 names, 188 with a current column) and `legacy_pf_crosswalk_FINAL.csv` (198 names, 116 with a current column). |
| `F9_` names of the harmonized files | `F9_10_ASSET_TOT_EOY` | Published on 2026-12-07 under ADR 0056 Decision 6: `harmonized/core/dd/HARMONIZED-COLUMN-MAP.csv` (458 rows, 314 names). |

The published table already has the shape Decision 2 asks for: old
name, form, current name, years, transform and a note. On 2026-12-08
every current name in it was found in the header of the live CORE file
for its form (246 of 246 for Form 990, 71 of 71 for Form 990-EZ, 104 of
104 for the pre-2012 files). A second table with the same shape for the
other old format would be a second thing to maintain and a second place
for users to look.

**The table.**

- **Path:** `s3://nccsdata/lookups/core-column-names/{vYYYY_MM}/` and
  `lookups/core-column-names/latest/`, as CSV and parquet, with a
  dictionary and the build record `_manifest.json` (ADR 0042, ADR 0014).
- **One row is** one old name, for one form, for one span of years.
- **Columns:**

  | Column | What it holds |
  |---|---|
  | `old_format` | `nccs_pre_2012` or `harmonized_f9` |
  | `old_name` | The column name in the old format |
  | `source_form` | The rows the mapping applies to: `990`, `990ez`, `legacy_pz` (pre-2012 charity and nonprofit files), `legacy_pf` (pre-2012 private foundation files) or `all` |
  | `current_name` | The column in the current CORE or the pre-2012 CORE. Blank when there is none |
  | `years` | The tax years the mapping covers. Always tax years (the year the return's period ends), for both old formats |
  | `source_file_years` | For `nccs_pre_2012` rows: the years in the names of the NCCS files that hold the old column. Blank for `harmonized_f9` rows |
  | `transform` | How the value in the current column differs from the value in the old column. One named change from the list below, or `none` |
  | `status` | `mapped`; `empty` (the old column is in the harmonized files with no values); `not_carried` (an original NCCS column that the CORE does not hold) |
  | `note` | A plain sentence for every row that is not `mapped`, giving the reason |

- **Two kinds of year, kept apart.** An NCCS file named for one year
  holds returns for several tax years: the 1989 file holds returns whose
  period ends in 1987. The two name files in `nccs-data-core` record
  the years in the file names (their `years_present` column). That goes
  into `source_file_years`. The build works out `years` separately,
  from the published pre-2012 CORE: the tax years of the rows whose
  `source_file_year` is one of those files. For `harmonized_f9` rows,
  `years` is already tax years: the build of the harmonized files tests
  it against each return's tax year.
- **The value changes are written down, never assumed.** The pre-2012
  step changes some values as it renames them. The published `F9_`
  table leaves `transform` blank because those files copy the CORE
  value unchanged. That is not true for the original NCCS names. For
  them the build fills `transform` from the code that makes the change
  (`apply_transforms()` in `R/03_legacy_harmonize.R`), with one of:

  | `transform` | What the pre-2012 step does | Example |
  |---|---|---|
  | `ein_dashed` | Writes the EIN with a dash | `123456789` becomes `12-3456789` |
  | `tax_period` | Trims spaces from the period end. In the 1999 charity file the period end is rebuilt (ADR 0057) | |
  | `subsection_code` | Reads the 501(c) subsection code as a whole number. An unknown code becomes blank | `03` becomes `3` |
  | `indicator_to_logical` | Turns a yes or no letter into TRUE or FALSE | `Y` becomes `TRUE` |
  | `efile_indicator` | Turns the e-file letter into TRUE or FALSE | `E` becomes `TRUE` |
  | `amount_to_number` | Reads a dollar amount as a number: removes currency formatting, and reads parentheses as a minus sign. A value it cannot read becomes blank | `(1,200)` becomes `-1200` |
  | `none` | Copies the value unchanged | |

  A blank `transform` is not allowed in the new table. The rows copied
  from the published `F9_` table get `none`.
- **What it does not hold.** It does not hold data values, and it does
  not say which returns belong to an old file group. It does not hold
  the IRS source names or the NODC names; those belong to the table
  ADR 0046 proposes.

**What stays as it is.**

- `harmonized/core/dd/HARMONIZED-COLUMN-MAP.csv` stays in place,
  unchanged. The harmonized folder receives no further builds
  (ADR 0056), so that file describes those files as published. The new
  table carries the same rows under `old_format` = `harmonized_f9`.
- The 171 charity and nonprofit names and 82 private foundation names
  with no current column (Decision 6) are listed with status
  `not_carried`. Listing them changes nothing about what Decision 6
  preserves.

**Checks the build must pass before any upload.**

1. Each `current_name` is a column in the live CORE file for its form
   and years. The build stops and names the row if one is not.
2. One old format, old name, form and span of years appears once.
3. The rows with `old_format` = `harmonized_f9` equal the published
   `HARMONIZED-COLUMN-MAP.csv`, row for row, apart from `transform`
   (`none` where the published file is blank) and the added columns.
4. Values, for every `nccs_pre_2012` row with status `mapped`: for at
   least one NCCS file year, the old column's values, after the
   recorded `transform`, equal the current column's values in the
   pre-2012 CORE for the same returns. A check of column names alone
   cannot catch a wrong `transform`. The build stops and names the row
   on a mismatch.
5. Every `years` value for a `nccs_pre_2012` row comes from the
   pre-2012 CORE, not from a file name, and no `transform` is blank.

**ADR 0046.** That decision is still Proposed. Its table would hold the
same current names and `F9_` names, plus the IRS source names. When it
is decided, it should add to this table or read from it, and not
restate these mappings. Backlog row C2 says so.

**Who does what.**

| Step | Repo | What |
|---|---|---|
| 1 | `nccs-data-core` | Build the table from the three files in `data/crosswalks/`, with the five checks. Check 4 reads the NCCS files and the pre-2012 CORE, so it runs on EC2. |
| 2 | `nccs-contracts` | Written agreement `contracts/core-column-names.yml`; `ARCHITECTURE.md` entry. |
| 3 | `nccs-data-core` | Publish, with the maintainer's go. |
| 4 | `nccs` | Link the table from the CORE catalog page, in place of the link to the copy in the harmonized folder. |

## Outcome

_To be filled at reconcile: generator PR, first published views +
mapping tables, contract population, catalog entry, consumer notice to
Jesse/Lewis._
