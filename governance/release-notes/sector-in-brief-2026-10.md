# NCCS Release Note: Sector in Brief data version 2026.10, donor-advised fund returns counted once

**Status:** DRAFT 2026-12-18 for committee review. Published 2026-12-18 (version 2026.10).
**Products:**

- Sector in Brief panel files: `s3://nccsdata/sector-in-brief/v2026.10/` and `s3://nccsdata/sector-in-brief/latest/`. Only `daf.parquet`, the donor-advised fund panel, differs from version 2026.09.
- The Sector in Brief dashboard, <https://urban-main.shinyapps.io/sector-in-brief/>, once it reads version 2026.10.

**Released by:** Thiyaghessan Poongundranar, based on commit `0edd89f` of `sector-in-brief-data`.
**Pipeline author:** Thiyaghessan Poongundranar.
**Other credit:** none.

**What changes:**

Every earlier version counted some donor-advised fund returns twice. The source table holds every filing of a return: the original and any later corrected version. The build read all of them, so an organization that filed a return twice had its funds and its dollars counted twice. Version 2026.10 keeps the newest filing of each return, where a return is one organization and one period end.

The donor-advised fund figures fall as follows. The panel has the same 635,160 rows and the same columns.

| Measure | 2021 | 2022 | 2023 |
|---|---|---|---|
| Total Contributions | $118.3 billion to $100.6 billion (14.9% lower) | $71.8 billion to $67.8 billion (5.6% lower) | $67.9 billion to $65.8 billion (3.0% lower) |
| Total Grants | $67.0 billion to $54.0 billion (19.4% lower) | $60.7 billion to $56.9 billion (6.2% lower) | $51.9 billion to $50.7 billion (2.3% lower) |
| Total Value | $324.7 billion to $272.2 billion (16.2% lower) | $289.4 billion to $279.8 billion (3.3% lower) | $254.1 billion to $248.0 billion (2.4% lower) |
| Number of DAFs | 22.0% lower | 4.3% lower | 0.3% lower |
| Organizations with a fund | 2,262 to 2,223 | 2,249 to 2,213 | 2,031 to 2,012 |

- 2021 changes most because one large sponsor filed its return twice that year.
- In the four source files, 284 returns have more than one filing. The newest filing is marked as amended in 281 of them. In the other 3, neither filing is marked.
- In one case the older filing held a contributions value and a grants value that the newest filing leaves blank. The panel has one filled cell fewer in each of those two columns.

**Known limits of this version:**

- **The number of donor-advised funds is still mostly made of values that organizations reported in error. Do not use it as a count of funds.** This version does not change those values. The build now lists them: 35 returns report more than one million funds each and hold 65% of all funds counted. See the release note `sector-in-brief-2026-09.md`.
- **"Number of DAFs" adds two items of Schedule D together:** donor-advised funds, and other similar funds or accounts. The same is true of the dollar measures. This version does not change that.
- Nine organization-years have two returns that end on different dates. Both returns are kept, so a year-end value can appear twice for those organizations.

**What does not change:**

- The other nine files. Each has the same sha256 as in version 2026.09.
- The file names, the column names and the meaning of every column.
- Every earlier version. `sector-in-brief/v2026.05/` to `v2026.09/` are kept unchanged.

**For users:**

- If you saved or cited donor-advised fund figures from the dashboard or from an earlier version of `daf.parquet`, take them again. The earlier figures were too high.
- Users of the files: `latest/` now holds version 2026.10.

**Verification:**

- We ran the build with the upload turned off and compared every file with version 2026.09. Nine files are identical. In the donor-advised fund panel no row and no combination of year, place and category appears or disappears.
- We read the four source files the old way and the new way. The totals move by the same amounts as in the panel, and no organization is lost.
- After the upload, we downloaded both folders again and compared the sha256 of every file with the build.
- The package's tests include nine tests for this rule.

**Details:** `sector-in-brief-data` #10 (the list of implausible counts), #11 (the fix), #12 (version number). Decision records: ADR 0011, ADR 0022.
