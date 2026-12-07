# Evidence for the CORE corrections published on 2026-12-07

This folder holds the tables of counts behind the release note `governance/release-notes/core-corrections-2026-12.md`, and says how each table was made. The counts were made on the EC2 build instance on 2026-12-04 and 2026-12-07, from files read from `s3://nccsdata` and from the rebuilt files before they were uploaded. Nothing here holds a row of data.

The code that made the counts was written to run once and is not kept here. The comparison that runs on every upload of the pre-2012 CORE and the merged panel is `R/14_filled_values_check.R` in `nccs-data-core`, which has its own tests.

## Words used on this page

- **Return:** one EIN and one period end together.
- **Blank:** an empty cell, or a cell that holds the two letters NA.
- **Filled:** not blank.
- **Published files:** the files on S3 just before the upload.
- **Replacement:** the rebuilt files that the upload put in their place.
- **File group:** one of the four groups of harmonized files: `501c3-pc`, `501c3-pz`, `501ce-pc`, `501ce-pz`. "PC" holds Form 990 filers only. "PZ" holds Form 990 and Form 990-EZ filers together.

## Pre-2012 CORE and merged panel

| Files | What is compared |
|---|---|
| `legacy_rule1_summary.csv`, `legacy_rule1_columns.csv` | The pre-2012 CORE published on 2026-11-24 against its replacement of 2026-12-07. |
| `merged_rule1_summary.csv`, `merged_rule1_columns.csv` | The merged panel for 1987 to 2011 published in May 2026 against its replacement of 2026-12-07. |

How the counts were made:

1. Each yearly CSV file was read from both sets with every column as text.
2. A `_summary.csv` file has one row per yearly file. It counts rows and returns in each set, rows with a blank `ein` or `tax_period`, returns in only one set, and columns in only one set. `common` is the number of returns in both sets. `rows_with_change` is the number of those returns with at least one changed value.
3. A `_columns.csv` file has one row per yearly file and column. `old_filled` and `new_filled` count the filled values in each set. For returns in both sets, `changed` counts values that differ, `filled_to_empty` counts values that went blank, and `empty_to_filled` counts values that were blank and are now filled.
4. Where the published files hold several rows for one return, the first row stands for the return.

## Harmonized files

| File | What it holds |
|---|---|
| `harmonized_rule1_summary.csv` | One row per published yearly file (94): rows and returns in the published file and in its replacement, and returns in only one of the two. |
| `harmonized_rule1_pooled.csv` | One row per file group: returns counted across all years of the group, and returns in only one set in any year. |
| `harmonized_rule1_columns.csv` | One row per yearly file and column, with the same counts as the `_columns.csv` files above. `old_nonzero` and `new_nonzero` count filled values other than the text `0`. |
| `harmonized_vs_previous_summary.csv` | The replacement against the build made before the ADR 0057 amendment. No return differs and nothing went blank. |
| `harmonized_blanked_values_by_column.csv`, `harmonized_blanked_values_by_year.csv` | Every published value that is blank in the replacement, counted by cause. |
| `harmonized_returns_only_in_published_by_cause.csv` | Every return that is in the published files and not in the replacement, counted by cause and by the year its period ends. |

How the counts were made:

1. A return is the `EIN2` column and the first six digits of `F9_00_TAX_PERIOD_END_DATE` together. Both sets of files carry both columns.
2. The per-file counts compare each published yearly file with the replacement of the same name. The published files place many returns in a different year's file than the replacement does, so `harmonized_rule1_pooled.csv` counts returns across all years of a file group.
3. A blanked value is a value that is filled in the published file and blank in the replacement, on a return that is in both files of the same name. Each one has one cause, tested in this order:
   - the published value holds only spaces;
   - the published value is zero;
   - the published value is a damaged number (not zero and smaller in size than 1e-300);
   - the published value is real, and the replacement is blank in that column for every return of the same source form in that file;
   - the published value is real, and the replacement does fill that column for other returns of the same source form in that file.
4. A return only in the published files has one cause, tested in this order:
   - the published row has a blank period end;
   - the return is in the replacement under another file group;
   - the return is one of the 16,298 found only in the 2012 and 2013 NCCS files (backlog row 9i), taken from a build that read those files by mistake on 2026-11-24;
   - the return is one of the 24,292 that the merged panel published in May 2026 held and its replacement does not, because the damaged 1999 NCCS file gave it a wrong period end;
   - not traced.
5. The file counts each return once. The per-group counts in `harmonized_rule1_pooled.csv` add to 70,915 because a Form 990 return sits in a PC group and a PZ group.
