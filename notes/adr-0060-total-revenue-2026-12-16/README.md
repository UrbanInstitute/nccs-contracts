# Counts behind the total revenue rule in ADR 0060

How the counts in
[ADR 0060](../../decisions/0060-net-rent-and-total-revenue-in-pre-2012-core.md)
were made. `total-revenue-by-nccs-file.csv` has one row per NCCS file
that holds both `TOTREV` and `TOTREV2`.

**Source.** The files named in the table, from
`s3://nccsdata/legacy/core/`, read on 2026-12-16 from the copies on the
EC2 instance that builds the CORE. The copies were not compared with S3
again that day. Repeated returns were not removed, so these are not
counts of rows in the published CORE.

## To repeat the counts

Do these steps for each file. Read empty cells, `NA` and `.` as blank.

1. Find the column used today: the first of `TOTREV` and `TOTREV2` in
   the file's header.
2. Apply the test in ADR 0060, Decision 4, to every return in the file.
   These are the returns tested.
3. For each return tested, take the total that Decision 4 gives.
4. Compute `EXPS` plus `NETINC`. Count the returns tested whose total is
   more than 10 percent of that figure away from it. Leave out returns
   where `EXPS` or `NETINC` is blank. Do this for the column used today,
   for `TOTREV2`, and for the result of step 3.

## Columns

| Column | Meaning |
|---|---|
| `nccs_file` | Name of the NCCS file |
| `column_used_today` | The total the CORE takes from this file today |
| `returns_tested` | Returns that meet the test in step 2 |
| `returns_exception_gives_totrev` | Tested returns for which step 3 takes `TOTREV` |
| `sum_today_billions`, `sum_totrev2_billions`, `sum_exception_billions` | Sum over all returns in the file, in billions of dollars, for each choice |
| `over_10_percent_away_today`, `over_10_percent_away_totrev2`, `over_10_percent_away_exception` | Counts from step 4 for each choice |

The table applies the test to every file, so that the files can be
compared. The decision record uses it in six files only.
