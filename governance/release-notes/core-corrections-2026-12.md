# NCCS Release Note: CORE files for 1987 to 2011 and the harmonized CORE files corrected

**Status:** DRAFT 2026-12-07 for committee review. Published 2026-12-07 (code version `cf84adb` of `nccs-data-core`).
**Products:**

- Pre-2012 CORE, tax years 1987 to 2011: `s3://nccsdata/processed_legacy/core/` (200 files).
- Merged panel, tax years 1987 to 2011: `s3://nccsdata/processed_merged/core/` (200 files). The files for 2012 onward did not change.
- Harmonized CORE files in the older `F9_` column layout, 1989 to 2023: `s3://nccsdata/harmonized/core/` (197 files replaced or added: 94 yearly CSV files replaced, 94 parquet copies added, 4 all-years parquet files and 4 dictionaries replaced, and one table of old and new column names added). The file `harmonized/core/_manifest.json` lists each file's size and sha256.

**Released by:** Thiyaghessan Poongundranar, based on commit `cf84adb` of `nccs-data-core`.
**Pipeline author:** Thiyaghessan Poongundranar.
**Other credit:** An outside user reported the damaged dollar amounts in the harmonized files through the website contact form on 2026-11-09.

**What changes:**

Pre-2012 CORE and merged panel:

- Each return (one EIN and one period end) now has one row in the pre-2012 CORE. The files published before 2026-11-24 repeated returns, because each yearly NCCS file carried some returns forward from the year before. The merged panel already held one row per return.
- Where the newest copy of a return has a blank value and an older copy has the value, the file now holds the value.
- The 1999 NCCS charity file held wrong period ends. They are rebuilt, so 169,854 returns that were missing are now present, and tax year 1999 grows from 196,033 to 328,887 rows in the merged panel.
- Three columns are added: `ein_prefixed`, `EIN2` and `source_file_year` (the year of the NCCS file a row came from).
- Merged panel, charities and other nonprofits: 7,946,139 rows before, 8,080,630 after. Private foundations: 1,408,755 rows before and after. 3,665,281 blank values are now filled.
- The pre-2012 CORE was first corrected on 2026-11-24. That upload left 2,302,678 values blank that an older copy of the return holds. The upload of 2026-12-07 fills them. No row or return differs between the two.

Harmonized files:

- In the files published from April 2025, many dollar amounts had been replaced by a meaningless number close to zero (about 1.11e-308), and some returns appeared twice. 98 files were affected.
- Each affected file is replaced at the same path with the values of the current CORE and the pre-2012 CORE, under the old column names. Every old column is kept, in the old order.
- Five columns are added at the end of each file: `ein`, `tax_period`, `source_form`, `is_amendment` and `extract_year`. A parquet copy now sits beside each yearly CSV file.
- Returns across all years, before and after:

  | File group | Before | After |
  |---|---|---|
  | Charities, Form 990 or 990-EZ | 8,884,080 | 9,621,218 |
  | Charities, Form 990 only | 2,375,115 | 2,809,635 |
  | Other nonprofits, Form 990 or 990-EZ | 4,446,842 | 4,630,021 |
  | Other nonprofits, Form 990 only | 779,410 | 901,445 |

**What the corrected files do not hold.** Read this before you replace an earlier download.

- **16,298 returns for tax years 2010 and 2011** (2,644 and 13,654) were in the earlier harmonized files and are not in the corrected ones. They come from the 2012 and 2013 NCCS files, which the pre-2012 CORE does not read. They are in no other NCCS CORE file. Adding them is planned work (backlog row 9i).
- **Columns that are blank for a whole form in a file.** 23,346,157 real values in the earlier files sit in a column that the corrected file leaves blank for every return of the same form. This is what the comparison observed. It does not by itself give the cause. Checked against the table of old and new column names (`harmonized/core/dd/HARMONIZED-COLUMN-MAP.csv`):
  - 20,670,809 values are in columns for which the table names no CORE column for that form. The harmonized files keep every old column, so these columns are present and blank. The largest are the related organization status, the 501(c)(3) status flag, and the public charity status for 2012 to 2019. Officer compensation for 2012 to 2019 is among them.
  - 2,675,348 values are in columns for which the table does name a CORE column for that form, and the column is still blank for the whole file. 2,532,990 of them are the unrelated business income flag in the pre-2012 files. The cause is not yet traced: the pre-2012 CORE may not carry the item for those years, or the mapping may have a defect (backlog rows 9k and 9l).
- **192,257 real values** in the earlier harmonized files are blank in the corrected ones although the same column is filled for other returns. All but one are before 2012. 4,947 are membership dues for 2009 and 2010, left blank on purpose (see the next item). The cause of the rest is not yet traced.
- **Membership dues for 2009 to 2011** are blank on 78,864 returns in the merged panel where the earlier files held a value. The 2011 NCCS files count these dues inside program service revenue, so the separate value would count them twice.
- **425 returns** in the earlier harmonized files, most with period ends from 2008 to 2011, are not in the corrected ones and are not yet traced. ADR 0056 Decision 10 says an unexplained set of returns stops the upload. The maintainer decided on 2026-12-07 to publish with these 425 listed, because the earlier files keep them and the damaged dollar amounts were the larger harm. Tracing them is backlog row 9k, and ADR 0056 stays open until it is done.
- 14,168 returns moved between the charity files and the nonprofit files. They are not lost. The corrected files use the CORE's 501(c)(3) flag from 2012 on, and the class in the original NCCS file before 2012.

The earlier files also held `0` or spaces in 392,726,641 cells where the source is blank. The corrected files leave those cells blank.

**What does not change:**

- All paths and file names. No link needs to change.
- The current CORE for 2012 onward (`processed/core/`) and the merged panel files for 2012 onward.
- The private foundation harmonized files and the base harmonized files (names without `-V1`). They were not damaged.
- Every earlier file is kept, unchanged, in a folder beside the corrected ones:
  - `processed_legacy/core/_superseded-2026-11/` (files before 2026-11-24) and `_superseded-2026-12/` (files of 2026-11-24);
  - `processed_merged/core/_superseded-2026-11/`;
  - `harmonized/core/_superseded-2025-04/`.

**For users:**

- If you downloaded harmonized `-V1` files between April 2025 and 2026-12-07, download them again. Dollar amounts in the earlier files can be wrong.
- If you count returns or sum amounts from the pre-2012 CORE or the merged panel for 1987 to 2011, download again and rerun. Counts fall where returns were repeated and rise for tax year 1999.
- If you need one of the items listed under "What the corrected files do not hold", read it from the folder of earlier files, and check dollar amounts there for the damaged number.
- For years after 2023, and for later corrections, use the current CORE. The harmonized files stop at 2023 and are not updated.

**Verification:**

- Before each upload, the published files were compared with the replacement: rows, returns, and filled values in every column. The tables are in `notes/core-corrections-2026-12-07/`, with how each was made.
- Each upload first checked that every copy of an earlier file matches the file it was copied from.
- After each upload, every file was downloaded again from S3 and its sha256 compared with the build: 200, 200 and 197 files, all equal.
- The harmonized build checks every output column against its source column, row for row, for all 35 years (ADR 0056 Decision 10).

**Details:** ADR 0056 (harmonized files), ADR 0057 and its amendment of 2026-12-03 (one row per return, blank values filled). `nccs-data-core` pull requests #15 to #17, #19, #22 to #25. Backlog rows 9b, 9c, 9h, 9i, 9j, 9k, 9l. The notice for users of the harmonized files is at `s3://nccsdata/harmonized/core/README.txt`.
