# Counts behind the column pairs in ADR 0061

These two tables show how many values sit in the wrong CORE column, and
which descriptions the returns' own arithmetic supports.

**Source.** The 46 charity and nonprofit files for 1989 to 2011 in
`s3://nccsdata/legacy/core/`. The counts were made on 2026-12-16 from
the copies of those files on the EC2 instance that builds the CORE. The
copies were not compared with S3 again that day. No published CORE file
was read, and repeated returns were not removed.

Empty cells, `NA` and `.` are read as blank.

## `values-by-nccs-file.csv`

One row is one NCCS column in one NCCS file.

| Column | Meaning |
|---|---|
| `nccs_file` | Name of the NCCS file |
| `nccs_column` | The original NCCS column |
| `core_column_today` | The CORE column it feeds today |
| `rows` | Rows in the file |
| `filled` | Rows where the NCCS column is not blank |
| `used_for_core` | Rows where the CORE column takes its value from this NCCS column |
| `used_for_core_not_zero` | The same, leaving out zeros |
| `sum_used_for_core` | Sum of those values in dollars. Blank for the two code columns |

To repeat `used_for_core`: take the NCCS columns that feed one CORE
column, in the order of the file's header. The CORE takes the first one
that is not blank on each row.

## `arithmetic-by-nccs-file.csv`

One row is one comparison in one NCCS file. A return is compared when
both sides are filled and at least one is not zero. It agrees when the
two sides are within 2 dollars.

One comparison is different: `DirSupEstimate + IndSupEstimate <= CONT`.
It uses returns where `DirSupEstimate` is filled and `CONT` is above
zero, and reads a blank `IndSupEstimate` as zero.

| Column | Meaning |
|---|---|
| `nccs_file` | Name of the NCCS file |
| `comparison` | What was compared |
| `returns_compared` | Returns in the comparison |
| `returns_that_agree` | Returns where the comparison holds |
