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

## The four tables

| File | What it holds |
|---|---|
| `rows_and_returns_by_file.csv` | One row per yearly file: rows and returns in the published file and in its replacement, and returns in only one of the two. |
| `filled_values_by_column.csv` | One row per yearly file and column: filled values in each set, and values that changed, went blank or were newly filled. |
| `harmonized_blanked_values_by_column.csv` | Harmonized files only. Every published value that is blank in the replacement, counted by cause. |
| `harmonized_returns_only_in_published_by_cause.csv` | Harmonized files only. Every return that is in the published files and not in the replacement, counted by cause and by the year its period ends. |

The first two tables have a `product` column that names the comparison:

| `product` | What is compared |
|---|---|
| `pre-2012 CORE` | The pre-2012 CORE published on 2026-11-24 against its replacement of 2026-12-07. |
| `merged panel 1987 to 2011` | The merged panel for 1987 to 2011 published in May 2026 against its replacement of 2026-12-07. |
| `harmonized` | The 94 harmonized yearly files published from April 2025 against their replacements of 2026-12-07. |

The column `form_or_file_group` holds the form (`990combined` or `990pf`) for the first two products and the file group for the harmonized files.

## How the counts were made

Pre-2012 CORE and merged panel:

1. Each yearly CSV file was read from both sets with every column as text.
2. In `rows_and_returns_by_file.csv`, `old_` columns describe the published file and `new_` columns the replacement. `old_na_key` and `new_na_key` count rows with a blank `ein` or `tax_period`. `only_old` and `only_new` count returns in only one set. `common` is the number of returns in both sets. `rows_with_change` is the number of those returns with at least one changed value.
3. In `filled_values_by_column.csv`, `old_filled` and `new_filled` count the filled values in each set. For returns in both sets, `changed` counts values that differ, `filled_to_empty` counts values that went blank, and `empty_to_filled` counts values that were blank and are now filled.
4. Where the published files hold several rows for one return, the first row stands for the return.

Harmonized files:

1. A return is the `EIN2` column and the first six digits of `F9_00_TAX_PERIOD_END_DATE` together. Both sets of files carry both columns.
2. `old_nonzero`, `new_nonzero` and `nonzero_to_empty` count filled values other than the text `0`. They are blank for the other two products.
3. The per-file counts compare each published yearly file with the replacement of the same name. The published files place many returns in a different year's file than the replacement does. Counted across all years of a file group, the returns are:

   | File group | Published | Replacement | Only in published | Only in replacement |
   |---|---|---|---|---|
   | `501c3-pz` | 8,884,080 | 9,621,218 | 51,556 | 788,694 |
   | `501c3-pc` | 2,375,115 | 2,809,635 | 1,666 | 436,186 |
   | `501ce-pz` | 4,446,842 | 4,630,021 | 14,698 | 197,877 |
   | `501ce-pc` | 779,410 | 901,445 | 2,995 | 125,030 |

4. The replacement was also compared with the build made before the ADR 0057 amendment of 2026-12-03. No return is in only one of the two, and nothing went blank.
5. A blanked value is a value that is filled in the published file and blank in the replacement, on a return that is in both files of the same name. Each one has one cause, tested in this order:
   - the published value holds only spaces;
   - the published value is zero;
   - the published value is a damaged number (not zero and smaller in size than 1e-300);
   - the published value is real, and the replacement is blank in that column for every return of the same source form in that file;
   - the published value is real, and the replacement does fill that column for other returns of the same source form in that file.
   The fourth cause is what the comparison observed. It does not show why the column is blank. The 23,346,157 values with that cause were then checked against the published table of old and new column names (`harmonized/core/dd/HARMONIZED-COLUMN-MAP.csv`), by column and source form:

   | What the table says for the column and form | Values |
   |---|---|
   | Status `empty`: no CORE column holds this | 12,671,091 |
   | The column is not listed in the table | 4,968,922 |
   | The column is listed, with no row for this form | 3,030,796 |
   | A CORE column is named for this form | 2,675,348 |

   The first three rows add to 20,670,809. The last row is not explained by the table: 2,532,990 of it is `F9_05_UBIZ_IMCOME_OVER_LIMIT_X` in the pre-2012 files.
6. A return only in the published files has one cause, tested in this order:
   - the published row has a blank period end;
   - the return is in the replacement under another file group;
   - the return is one of the 16,298 found only in the 2012 and 2013 NCCS files (backlog row 9i), taken from a build that read those files by mistake on 2026-11-24;
   - the return is one of the 24,292 that the merged panel published in May 2026 held and its replacement does not, because the damaged 1999 NCCS file gave it a wrong period end;
   - not traced.
7. `harmonized_returns_only_in_published_by_cause.csv` counts each return once. The "only in published" counts in the table above add to 70,915 because a Form 990 return sits in a PC group and a PZ group.
