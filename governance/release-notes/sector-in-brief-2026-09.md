# NCCS Release Note: Sector in Brief data version 2026.09

**Status:** DRAFT 2026-12-18 for committee review. Published 2026-12-18 (version 2026.09).
**Products:**

- Sector in Brief panel files: `s3://nccsdata/sector-in-brief/v2026.09/` and `s3://nccsdata/sector-in-brief/latest/` (11 files in each).
- The Sector in Brief dashboard, <https://urban-main.shinyapps.io/sector-in-brief/>, which reads version 2026.09 from 2026-12-18.

**Released by:** Thiyaghessan Poongundranar, based on commit `83ce23f` of `sector-in-brief-data`, which the build record `_manifest.json` names. The dashboard change is commit `eb602f9` of `sector-in-brief`.
**Pipeline author:** Thiyaghessan Poongundranar.
**Other credit:** none.

**What changes:**

The dashboard's figures now come from the December 2026 BMF and the CORE files as corrected on 2026-12-07. NCCS built the version before this one, 2026.08, on 2026-06-05. The new version adds and removes no column, and no column has fewer filled values in any panel.

| Panel | Rows in 2026.08 | Rows in 2026.09 | What changes in the totals |
|---|---|---|---|
| Number of nonprofits | 5,792,676 | 7,328,137 | Only 2026 changes: 1,974,458 to 2,059,694 organizations (4.3% more) |
| Finances | 3,401,465 | 3,939,636 | 1989 to 2011 change (see below). 2012 onward: within 0.5% |
| Foundation grants | 360,719 | 424,454 | 1992 falls 0.5% and 1996 falls 1.7%. Other years unchanged |
| Government grants | 260,176 | 266,408 | Unchanged |
| Program-related investments | 59,724 | 61,289 | Unchanged |
| Donor-advised funds | 616,654 | 635,160 | Dollar amounts unchanged. The number of funds in 2022 rises 6.6% (see the known limits) |

- **Finances for 1989 to 2011 are lower, and 1999 is higher.** Total revenue falls by between 1.3% (2011) and 31.9% (1998) a year, and rises 95.9% for 1999. Total expenses change in the same way. The cause is the CORE correction of 2026-12-07. The corrected files count each return once, where the yearly files repeated some. They also put the 1999 returns that had wrong period ends back in tax year 1999. Version 2026.08 showed total revenue of $1,431 billion for 1998 and $529 billion for 1999. Version 2026.09 shows $974 billion for 1998, $1,036 billion for 1999 and $1,108 billion for 2000. See the release note `core-corrections-2026-12.md`.
- **Hospitals and universities are counted in their own subsectors.** For 2025, hospitals go from 549 to 5,688 and universities from 636 to 3,632. Version 2026.08 counted these organizations in the general health and education subsectors. The cause is the NTEE correction of September 2026 (ADR 0048).
- **More rows for the same totals.** The panels for older years have more rows while their totals for 2012 onward stay the same. The likely cause is that more organizations now have a county, so they appear in more county rows. This was not confirmed with a direct count.
- **The build reads the geocoded Unified BMF from its current folder**, `geocoding/unified-bmf/latest/`, in place of the folder the file had before its rename (ADR 0039).

**Known limits of this version:**

- **The number of donor-advised funds is mostly made of values that organizations reported in error. Do not use it as a count of funds.** Some organizations enter a dollar amount, or another wrong value, as their number of funds. In the four source files, 37 returns report more than one million funds each. They make up 62% to 71% of each year's total, and the 2022 total is 47.9 million funds. The largest are one organization in Hawaii (8,561,935 funds in 2022, equal to its reported dollar value) and one in Delaware (7,823,222). NCCS publishes the values as filed. One organization in Texas (2,963,545 funds) is new to this version and causes the 2022 rise. The same kind of value was in version 2026.08. The dollar amounts for donor-advised funds did not change between the two versions; nobody has yet checked them for the same kind of error. From the next build, the build lists these returns (`sector-in-brief-data` #10). What to do with the values is not yet decided.
- **Total revenue before 2012 will change once more.** A further correction to how pre-2012 total revenue is built is proposed (ADR 0060) and not yet decided. A later version will carry it.

**What does not change:**

- The file names, the column names and the meaning of every column.
- Every earlier version. `sector-in-brief/v2026.05/` to `v2026.08/` are kept unchanged.
- Figures for 2012 onward in the finances panel (within 0.5%), and all figures for government grants and program-related investments.

**For users:**

- Dashboard users: no action. If you saved or cited figures for 1989 to 2011, or subsector counts for hospitals, universities, health or education, take them again from the dashboard.
- Users of the files: `latest/` now holds version 2026.09. To keep working with the earlier figures, read `sector-in-brief/v2026.08/`.

**Verification:**

- Before the upload, we ran the build with the upload turned off and compared it with version 2026.08, panel by panel: rows, columns, filled values in each column, and yearly totals. The table above is from that comparison.
- After the upload, we downloaded both folders again. All 22 files have the same sha256 as the files we compared.
- The dashboard's automated tests passed on GitHub before the live dashboard changed.
- The comparison output is kept on the build machine and is not published.

**Details:** `sector-in-brief-data` #9, `sector-in-brief` #87, `nccs-data-bmf` #79. Decision records: ADR 0011 (the dashboard reads one dated version), ADR 0039, ADR 0048, ADR 0056 and ADR 0057 (the CORE correction). Backlog rows M8 and 9d.
