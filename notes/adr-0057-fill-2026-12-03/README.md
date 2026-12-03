# Evidence for the ADR 0057 amendment of 2026-12-03

This folder holds the scripts and the tables of counts behind the numbers in the amendment to ADR 0057. All of it was made on the EC2 build instance on 2026-12-03 from files read from `s3://nccsdata`. Nothing here holds a row of data.

| File | What it holds |
|---|---|
| `compare_roots.R` | The script that compares two builds file by file: rows, returns, and for each column the values that changed, went blank or were filled. |
| `legacy_fill_summary.csv`, `legacy_fill_columns.csv` | The rebuilt pre-2012 CORE against the files published on 2026-11-24, per file and per column. |
| `merged_fill_summary.csv`, `merged_fill_columns.csv` | The rebuilt merged panel against the merged panel published in May 2026. |
| `legacy_fill3_summary.csv`, `merged_fill3_summary.csv` | The final rebuild against the rebuild before it. Every count of change is zero. |
| `disagree.R`, `disagree_summary.csv` | How often two copies of one return agree where both have a value (98.7 percent). |
| `dues.R` | The test that the 2011 NCCS files count membership dues inside program service revenue (12,890 returns). |
| `trace57.R` | The trace of the 57 values that are filled in the May merged panel and blank in the same year file of the rebuild. They belong to 9 returns that now sit under their correct period in another year file, with their values. |
| `check_merged7_losses.csv` | What the upload check lists for the merged panel against the files published in May 2026: 48 losses on 114,284 returns or rows. |
