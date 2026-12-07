# 0057: One row per return in the pre-2012 CORE

- **Status:** Accepted 2026-11-10, now Executing (decided by the maintainer on merge of PR #126). Amended 2026-12-03: Decisions 1 and 2 changed and Decision 7 added (see the Amendment section).
- **Date:** 2026-11-09
- **Deciders:** Thiyaghessan Poongundranar (tpoongundranar@urban.org); decided 2026-11-09 to fix at the source rather than in a consumer
- **Related:** [[0056-harmonized-format-compatibility-files]] (where the repeats were found), [[0053-core-tax-year-definition]] (rows are assigned to years by period end), [[0033-deprecation-window-policy-and-critical-bug-override]], contract `core-legacy`, contract `core-panel`

## Context

The pre-2012 CORE files at `processed_legacy/core/{year}/990combined/`
are built from the yearly NCCS CORE files (`legacy/core/CORE-{year}-...`).
Each row is assigned to a year by the end of its own accounting period,
not by the NCCS file it came from.

Each yearly NCCS file carried returns forward: an organization that had
not filed again kept its previous return in the next year's file. So the
same return (same EIN, same period end) sits in two or three consecutive
NCCS files, and the pipeline lands every copy in the same output year.

Measured on 2005 (2026-11-09):

- The raw 2005 NCCS charities file has 315,224 rows and no repeated
  return.
- The published 2005 file has 490,488 rows; 97,593 of them repeat an
  EIN plus period end. In the charities part, 60,293 rows repeat, and
  43,729 of those are identical to another row in every value.
- Of the repeated charity returns, 16,545 also sit in the 2004 NCCS file
  and 33,507 in the 2006 NCCS file.

The merged panel (`processed_merged/core/`) already keeps one row per
(EIN, period end) on each side before merging, so its row counts are
not affected. Its values can be: today it keeps the first copy it
meets, while this decision keeps the newest NCCS file's copy, and
repeated copies do not always agree (16,564 of the repeated 2005 charity
rows differ somewhere). The pre-2012 CORE files themselves have the
repeats, and `sector-in-brief-data` reads them.

## Decision

1. **One return, one row.** In `processed_legacy/core/`, each
   (`ein`, `tax_period`) appears once per year file. A row with a blank
   `ein` or a blank `tax_period` cannot be matched to a return. Such a
   row is always kept as it is: it is never dropped as a repeat and
   never filled.
2. **The newest NCCS file wins, value by value.** "Blank" means an
   empty cell: nothing at all, or text of length zero. A zero is a value.
   In the CSV files, a cell that holds the two letters `NA` is also
   blank, because the pipeline and R read it as missing. A real value
   of those two letters cannot be told apart from a blank.
   - When a return sits in more than one NCCS file, the row from the
     latest file is kept, since a later file carries any correction
     NCCS made.
   - Where a value is blank in that row, it is taken from the next
     latest file's copy that has one. A blank never replaces a value.
   - When two copies come from the same file year, the copy the
     pipeline reads first is kept. The pipeline reads the NCCS files in
     name order, so the charities file comes before the nonprofit file.
     The other copy of that year is the next in line, and it fills
     blank values like any older copy.
   - Membership dues (`membership_dues_assessments_sec170`) stay blank
     when the return's program service revenue comes from a 2011 NCCS
     file. Those files count dues inside program service revenue, so
     filling dues would count the same dollars twice. When that revenue
     comes from an earlier file, blank dues are filled like any other
     value.
   - `source_file_year` and `source_subsection_class` always describe
     the kept row. No column records which file a filled value came
     from.
3. **The source file year is published.** A new column
   `source_file_year` holds the year of the NCCS file each row came
   from, so the choice can be audited. It is described in the per-year
   dictionary.
4. **The rule lives in one place:** `R/transforms/repeated_returns.R`
   in `nccs-data-core`, applied once in the legacy harmonize step, with
   a unit test. Consumers do not deduplicate.
5. **Keep what is there before replacing it.** Before any upload, the
   current published files of every affected year in
   `processed_legacy/core/` and `processed_merged/core/` are copied to
   `processed_legacy/core/_superseded-2026-11/` and
   `processed_merged/core/_superseded-2026-11/`, same relative paths,
   each with a manifest (ADR 0014) recording sha256 per file. The copies
   are written once, verified, never rewritten, and retained
   indefinitely under the same rule as ADR 0056 Decision 2. The upload
   runs only after the copy's manifest verifies, and a retry reuses the
   copy rather than remaking it (ADR 0056 Decision 13). The release note
   links to the copies.
6. **Republish.** The pre-2012 years are rebuilt and republished at the
   same paths. The merged panel is rebuilt after, since it reads them.
   The merged rebuild's acceptance evidence includes, per year, the
   count of rows whose values changed and which columns changed most,
   taken from the before copy; the release note reports them.
7. **No upload may blank a value that is published.** This applies to
   every upload to `processed_legacy/core/` and `processed_merged/core/`.
   Two checks protect the published values.

   **Check 1: a person compares the files before asking to upload.**
   Whoever rebuilt the files compares them with the published files and
   makes a table. The table has three counts, before and after: rows,
   returns, and filled values in each column. That person puts the table
   in the request for the maintainer's go-ahead (operating rule 1).

   **Check 2: the upload compares the files again and stops on any
   loss.** The code is `R/14_filled_values_check.R` in `nccs-data-core`.
   The upload sends nothing in any of these four cases.
   - A return in a published file is not in the rebuilt file.
   - A value is filled in a published file and blank in the rebuilt
     file.
   - A published row with a blank `ein` or `tax_period` is not in the
     rebuilt file exactly as published. Such a row cannot be matched to
     a return, so the check compares the whole row.
   - A parquet file and the CSV file beside it hold different values on
     some row.

   Check 2 does not replace check 1. It reports losses only and does not
   make the table.

   **When a loss is correct.** A loss can be right. One example is a
   return that moved to the year file of its corrected period. A person
   then records the loss, with the reason, as one row in
   `data/lookups/reviewed_filled_value_losses.csv`, in a reviewed pull
   request. Check 2 allows that loss and no other, because each recorded
   row names four things:
   - the published file, by its sha256;
   - the column;
   - the number of values lost;
   - a code computed from the list of the returns that lose the value.
     For rows with a blank `ein` or `tax_period`, the code is computed
     from the whole content of each lost row.

   If the published file changes, or other returns lose the value, the
   recorded row no longer matches and the upload stops.

   **How this fits with the other decisions.** Check 2 adds to Decision 5
   and Decision 6. The builder still makes and verifies the copies
   first, and still reports the counts of changed values.

   **Not covered yet.** Check 2 does not run on the upload of the current
   CORE files (2012 onward). `BACKLOG.md` row 9j tracks that.

## Consequences

- Row counts in every pre-2012 year file fall. For 2005 the charities
  file goes from 324,768 rows to about 264,000.
- `sector-in-brief-data` and any other reader of the pre-2012 CORE files see fewer
  rows and one new column. Aggregates that summed over the repeats were
  too high and will change.
- Readers of the merged panel see the same row counts but, where
  repeated copies disagreed, different values for some rows.
- The ADR 0056 rewrite of the harmonized files inherits clean rows with
  no logic of its own.
- A kept row can hold values from more than one NCCS file. Where two
  copies of a return both have a value, they agree in 98.8 percent of
  cases (13.1 million of 13.3 million pairs of values). So most filled
  rows are consistent with their older copy. This measures agreement
  between copies; it does not show that the parts of a filled row add
  up. A reader who needs one
  file's copy whole can take it from `legacy/core/`.
- Blank membership dues are not filled for returns whose program
  service revenue comes from a 2011 NCCS file (78,864 returns in tax
  years 2009 to 2011). Their dues are inside program service revenue.
  Dues that the kept row already holds are kept.
- Filling works column by column. It does not check that a filled row's
  parts still add up to its totals.

## Deprecation window

We will not be providing 90-day notice since this is a defective file
which falls under the rule's exception (ADR 0033): the repeats are a
correctness defect (double counting), the fix removes rows rather than
changing their meaning, and the one added column is additive. Skipping
the notice does not mean skipping the copy: the old files are copied
aside first (Decision 5), so anyone who used them can still get them.
Readers are told in the release note.

## Follow-up

1. Rerun the legacy pipeline on EC2 (ADR 0056 Follow-up item 3 uses the
   same EC2 instance); copy the current published years aside per Decision 5; then
   republish `processed_legacy/core/`.
2. Rebuild the merged panel, measure the value changes against the
   before copy for correctness, then republish.
3. Record the per-year dropped counts in the contract's notes and in the
   release note.
4. Sector in Brief does not update on its own. After the republish:
   rerun `sector-in-brief-data` to produce a new dated version of its
   tables (pre-2012 counts will fall), check the new numbers, then
   repoint the dashboard to that version.
5. Review the CORE processing code (`nccs-data-core`) for brittleness:
   the maintainer reads it by hand with the `ub-mode` skill applied
   (tests first, one decision in one place, root causes). The two
   defects found this month, the carried-forward repeats and the 2025
   damage, both came from stacking steps that no test covered.
6. Update [`contracts/core-legacy.yml`](../contracts/core-legacy.yml)
   (the `one_row_is` block and the new column) and
   [`contracts/core-panel.yml`](../contracts/core-panel.yml).

## Amendment 2026-12-03: blank values are filled from older copies

**What changed.** Decision 2 now fills a blank value in the kept row
from the next latest copy of the same return. Decision 1 now also keeps
rows with a blank `ein` apart. Decision 7 is new.

**Why.** The first form of Decision 2 kept the whole row from the latest
NCCS file. The 2011 NCCS files lack about 130 columns that the 2010
files have, among them the lobbying amounts and the supplemental
balance sheet columns. So a return that sits in both files lost every
one of those values. The pre-2012 CORE files published on 2026-11-24
were built that way. In them, 2,302,678 values on 242,468 returns are
blank although an older copy has them. That is 2,285,745 values on
226,571 charity and nonprofit returns, and 16,933 values on 15,897
private foundation returns. The files published before that date held those
values, and they are safe in
`processed_legacy/core/_superseded-2026-11/`.

**Why the upload did not stop.** The comparison before the 2026-11-24
upload counted rows and returns only. Both were right. A count of
filled values per column, which operating rule 1 requires, was not
made. Decision 7 requires that count before every request for the
maintainer's go-ahead, and adds a check inside the upload that stops it
when a published value would go blank.

**The membership dues exception.** 12,890 returns have dues above zero
in an older copy and a 2011 file as the latest copy. For every one of
them, the 2011 file's program service revenue equals the older copy's
program service revenue plus its dues. The dues are about $370 million
in all, in tax years 2009 to 2011. No other filled column shows this pattern.

**Measured on the rebuild of 2026-12-03, against the files published on
2026-11-24:**

| | Charity and nonprofit | Private foundation |
|---|---|---|
| Rows, before and after | 8,080,630 and 8,080,630 | 1,408,755 and 1,408,755 |
| Returns in only one of the two | 0 | 0 |
| Blank values filled | 2,285,745 | 16,933 |
| Returns with a filled value | 226,571 | 15,897 |
| Values that went blank | 0 | 0 |

`is_501c3` changed on 1,778 rows, because their subsection code was
filled and the yes or no answer follows the code.

**What happens next.** The pre-2012 CORE is uploaded a second time from
this rebuild, then the merged panel, then the ADR 0056 files, each with
the maintainer's go-ahead. The release note reports the 2026-11-24
files and this correction.

**What happens to the files published on 2026-11-24.** The copies in
`_superseded-2026-11/` are not remade: they hold the files as published
before 2026-11-24. The second upload replaces the 2026-11-24 files, and
the bucket does not keep old versions of a file. So before the second
upload, the 200 files published on 2026-11-24 are copied to
`processed_legacy/core/_superseded-2026-12/`, under the same rules as
Decision 5 (decided by the maintainer on 2026-12-03). The upload stops
unless both folders are finished and intact. The merged panel was not uploaded on 2026-11-24, so its
copies in `_superseded-2026-11/` are made once, from the files
published now.

**Evidence.** The tables of counts behind the numbers in this
amendment are in `notes/adr-0057-fill-2026-12-03/`. The README there
says how each count was made.

## Outcome

State on 2026-12-07. This decision stays Executing until the Sector in
Brief tables are rerun and the dashboard is repointed.

- **Pre-2012 CORE.** Republished on 2026-11-24, and again on 2026-12-07
  with blank values filled from older copies (the amendment above).
  200 files under `processed_legacy/core/`: 8,080,630 rows for charities
  and other nonprofits and 1,408,755 for private foundations, one row
  per return.
- **Merged panel, 1987 to 2011.** Republished on 2026-12-07. 200 files
  under `processed_merged/core/`. Charities and other nonprofits go from
  7,946,139 rows to 8,080,630; private foundations stay at 1,408,755.
  The files for 2012 onward did not change.
- **Rows dropped and values changed, per year.** In
  `notes/core-corrections-2026-12-07/` (`legacy_rule1_*.csv`,
  `merged_rule1_*.csv`) and `notes/adr-0057-fill-2026-12-03/`.
- **Earlier files.** `processed_legacy/core/_superseded-2026-11/` (files
  before 2026-11-24), `processed_legacy/core/_superseded-2026-12/` (files
  of 2026-11-24) and `processed_merged/core/_superseded-2026-11/`. Each
  copy was checked against the file it was copied from.
- **Check after each upload.** Every file was downloaded again from S3
  and its sha256 compared with the build. All were equal.
- **Release note.** `governance/release-notes/core-corrections-2026-12.md`.
- **Sector in Brief.** Not yet rerun (backlog row 9d).
