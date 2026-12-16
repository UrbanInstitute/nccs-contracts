# Counts behind the total revenue rule in ADR 0060

`total-revenue-by-nccs-file.csv` shows that the exception in ADR 0060
helps in the charity files of 1997 to 2001 and 2005, taken together, and
not in the 2006 and 2007 files. It has one row per NCCS file that holds
both `TOTREV` and `TOTREV2`: 25 files, 1997 to 2011.

**Source.** The files named in the table, from
`s3://nccsdata/legacy/core/`. The counts were made on 2026-12-16 from
the copies of those files on the EC2 instance that builds the CORE. The
copies were not compared with S3 again that day. No published CORE file
was read.

## To repeat the counts

Do these steps for each file. Read empty cells, `NA` and `.` as blank.

1. Find the column used today: the first of `TOTREV` and `TOTREV2` in
   the file's header.
2. Add up the revenue lines of each return: `CONT`, `PROGREV`, `DUES`,
   `INVINC`, `NETRENT`, `SALESECN`, `SALEOTHN`, `FUNDINC`, `GRPROF` and
   `OTHINC`. Count a blank line as zero.
3. Mark a return as tested when `TOTREV` and `TOTREV2` differ by more
   than 1,000 dollars and by more than 10 percent of the larger one
   (signs ignored).
4. Apply the exception. For a tested return, take `TOTREV` when it is
   closer to the sum from step 2. Otherwise take `TOTREV2`.
5. Compute `EXPS` plus `NETINC`. Count the tested returns whose total is
   more than 10 percent of that figure away from it. Leave out returns
   where `EXPS` or `NETINC` is blank. Do this for the column used today,
   for `TOTREV2`, and for the result of step 4.

## Columns

| Column | Meaning |
|---|---|
| `nccs_file` | Name of the NCCS file |
| `column_used_today` | The total the CORE takes from this file today |
| `returns_tested` | Returns marked in step 3 |
| `returns_exception_gives_totrev` | Tested returns for which step 4 takes `TOTREV` |
| `sum_today_billions`, `sum_totrev2_billions`, `sum_exception_billions` | Sum over all returns in the file, in billions of dollars, for each choice |
| `over_10_percent_away_today`, `over_10_percent_away_totrev2`, `over_10_percent_away_exception` | Counts from step 5 for each choice |

The table applies the exception to every file, so that the files can be
compared. ADR 0060 uses it in the charity files of 1997 to 2001 and 2005
only.
