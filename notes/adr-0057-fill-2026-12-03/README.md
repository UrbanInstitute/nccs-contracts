# Evidence for the ADR 0057 amendment of 2026-12-03

This folder holds the tables of counts behind the numbers in the amendment to ADR 0057, and says how each one was made. The counts were made on the EC2 build instance on 2026-12-03 from files read from `s3://nccsdata`. Nothing here holds a row of data.

The code that made the counts was written to run once and is not kept here. The comparison that runs on every upload is `R/14_filled_values_check.R` in `nccs-data-core`, which has its own tests.

## Words used on this page

- **Year file:** one CSV file for one tax year and one kind of form. There are 50: tax years 1987 to 2011, each with a file for charities and other nonprofits (`990combined`) and a file for private foundations (`990pf`).
- **Return:** one `ein` and one `tax_period` together.
- **Blank:** an empty cell, or a cell that holds the two letters NA.
- **Filled:** not blank.

## The tables

### Two builds compared, year file by year file

| Files | What is compared |
|---|---|
| `legacy_fill_summary.csv`, `legacy_fill_columns.csv` | The rebuilt pre-2012 CORE against the files published on 2026-11-24. |
| `merged_fill_summary.csv`, `merged_fill_columns.csv` | The rebuilt merged panel against the merged panel published in May 2026. |
| `legacy_fill3_summary.csv`, `merged_fill3_summary.csv` | The final rebuild against the rebuild before it. Every count of change is zero. |

How the counts were made:

1. Each year file was read from both builds with every column as text, so a value counts as written.
2. A `_summary.csv` file has one row per year file. It counts rows and returns in the old build and the new build, rows with a blank `ein` or `tax_period`, returns in only one build, and columns in only one build. `common` is the number of returns in both builds. `rows_with_change` is the number of those returns with at least one changed value.
3. A `_columns.csv` file has one row per year file and column. `old_filled` and `new_filled` count the filled values in each build. For returns in both builds, `changed` counts values that differ, `filled_to_empty` counts values that went blank, and `empty_to_filled` counts values that were blank and are now filled.
4. Where the old build holds several rows for one return, the first row stands for the return.

### How often two copies of one return agree

File: `disagree_summary.csv`, one row per year file.

The rebuild fills a blank in the newest copy of a return from an older copy. That is safe only if the copies agree where both are filled. The count covers the returns that the rebuild filled:

1. A return was taken when at least one of its values is blank in the files published on 2026-11-24 and filled in the rebuild (`returns_filled`).
2. Every copy of those returns was read from the files published before 2026-11-24, which hold every copy.
3. For each column of each return, the copies with a blank were set aside. Where two or more filled copies were left, the cell was counted (`cells_two_copies`). Where those copies hold different values, it was counted again (`cells_disagree`).
4. Three columns that say where a row came from were left out, because they differ between copies by design: `source_subsection_class`, `source_file_year` and `is_501c3`.

Result: the copies agree in 98.8 percent of the counted cells (14,524,691 cells, 180,018 of them with different values).

### Membership dues inside program service revenue

No table. The test printed its counts, and the amendment cites them.

The question was whether the 2011 NCCS files count membership dues inside program service revenue. The test used tax years 2009 to 2011 of the charities and nonprofits files published before 2026-11-24:

1. A return was taken when it has one copy with dues filled and one copy with dues blank, and program service revenue filled in both.
2. For each such return, the test checked whether program service revenue in the copy without dues equals program service revenue plus dues in the copy with dues.

Result: for all 12,890 returns with dues above zero, the two amounts are equal. Filling the blank dues from the older copy would count the same dollars twice.

### The 57 values that are blank in the same year file of the rebuild

No table. The trace printed the rows, and a person read them.

The comparison of the merged panel found 57 values that are filled in a file published in May 2026 and blank in the same year file of the rebuild. They are in tax years 1998, 2000 and 2001. Each one was listed with its return, and every row of those returns was printed from both builds.

Result: the 57 values belong to 9 returns. Each of those returns now sits under its correct period in another year file, with its values.

### What the upload check lists for the merged panel

File: `check_merged7_losses.csv`.

This is the output of the upload check (`R/14_filled_values_check.R` in `nccs-data-core`) for the rebuilt merged panel against the files published in May 2026. It lists 48 losses on 114,284 returns or rows. Each of the 48 is recorded with its reason in `data/lookups/reviewed_filled_value_losses.csv` in `nccs-data-core`.
