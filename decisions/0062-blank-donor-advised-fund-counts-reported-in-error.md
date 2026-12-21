# 0062: Blank donor-advised fund counts that are reporting errors

- **Status:** Proposed 2026-12-21
- **Date:** 2026-12-21
- **Deciders:** Thiyaghessan Poongundranar (tpoongundranar@urban.org)
- **Related:** [[0010-sector-in-brief-data-replaces-dataexplorer-data]], [[0042-vintage-retention-latest-convention]], contract `sector-in-brief`, release note `governance/release-notes/sector-in-brief-2026-09.md` (where the problem was first written down)

## Context

The Sector in Brief data has a panel on donor-advised funds,
`daf.parquet`. Its column `Number of DAFs` adds up the number of funds
that each organization reports on Form 990, Schedule D, Part I.

About 93% of that total is wrong. Some organizations enter a dollar
amount, or another wrong value, as their number of funds. One
organization reports 8,561,935 funds in 2022, the same figure as the
dollar value of its funds. Fidelity Charitable, the largest sponsor in
the country, reports 190,193.

Two more problems came out of the same review on 2026-12-21:

- The build read the e-file release of October 2025
  (`nccs-efile/public/efile_v2_1/`). That release has no 2023 return
  for Fidelity Charitable and other large sponsors, so the 2023
  end-of-year value was about $82 billion too low.
- The dashboard dropped every row with more than 50,000 funds. That hid
  most of the wrong counts. It also hid the rows that hold the largest
  sponsors.

## Decision

**1. The build blanks a fund count that is a reporting error.** It keeps
the return and its dollar amounts. The build blanks a count when it is
1,000 or more and either statement is true:

- It equals the contributions, the grants or the end-of-year value on
  the same return, in the same set of columns (donor-advised funds, or
  other similar funds).
- The return has no dollars behind the count: the end-of-year value is
  blank or under $100 a fund, and neither contributions nor grants
  reach $10 a fund.

The second statement looks at contributions and grants so that giving
platforms stay. They hold many accounts with small balances and move
real money through them each year.

**2. An organization with a blanked count still counts as having
funds.** `Has DAF` comes from the count as filed.

**3. The build reads the newest e-file release**, today
`nccs-efile/public/efile_v3_1/` (October 2026). The tax years stay 2021
to 2023.

**4. The build lists large sponsors with no return in the following
year.** It prints the list and removes nothing.

**5. The dashboard shows the fund count with no upper limit**, and says
on the panel that the figures are as filed and subject to change.

**6. Each release note lists the blanked returns**, with the count as
filed and the reason. The published panel has no organization
identifiers (ADR 0008), so the list does not go in the panel.

## What the numbers support

Counts are returns in the October 2026 release, after keeping the newest
filing of each return.

| Tax year | Returns with a fund count | Counts blanked | Funds as filed | Funds kept |
|---|---:|---:|---:|---:|
| 2021 | 2,227 | 72 | 29,848,810 | 2,069,797 |
| 2022 | 2,215 | 84 | 45,936,387 | 3,286,585 |
| 2023 | 2,192 | 85 | 49,754,900 | 3,201,530 |

Dollar amounts do not change under the rule. They change for 2023
because of the newer release: end-of-year value goes from $248.0
billion to $329.9 billion.

Two reviewers each profiled the source files and proposed a rule
separately, then compared the 76 returns on which their rules differed
for 2021 to 2023. This rule follows the outcome of that comparison.

## Checks before publishing

The new version changes two things at once, the rule and the source
release. Each is checked alone, so that one cannot hide the other.

1. **The rule alone.** Build the panel twice from the October 2026
   release: once with the rule, once with every count as filed
   (`num_dafs_as_filed`). Expected result: `Total Contributions`,
   `Total Grants`, `Total Value`, `Has DAF` and the number of rows are
   equal in every row. Only `Number of DAFs` differs, and its yearly
   totals match the table above.
2. **The source release alone.** Build the panel with every count as
   filed from the October 2025 release and from the October 2026
   release. Expected result: 2021 has the same returns and totals; 2022
   differs by 15 returns;
   2023 gains 437 returns and its `Total Value` rises to about $329.9
   billion.
3. **The published files.** Compare the new version with version
   2026.10, panel by panel: rows, columns, filled values in each column
   and yearly totals (operating rule 1). Expected result: only
   `daf.parquet` differs, and every value that goes blank is a blanked
   fund count on the list.
4. **The dashboard.** With version 2026.11 and no limit, the fund count
   panel for 2022 shows the row that holds Fidelity Charitable, with
   more than 190,000 funds.

## Limits

- **The kept count is not a certified total.** Nobody has checked the
  true count for any return. The four thresholds (1,000 funds, $100,
  $10, the ten largest sponsors) are judgment, chosen because they
  separate the returns that the reviewers could check.
- **Three giving platforms are 62% to 80% of the kept count.** American
  Online Giving Foundation, PayPal Giving Fund and Givinga report
  hundreds of thousands of accounts with small balances. One of them
  goes from 42,307 funds to 1,543,203 in a year.
- **A wrong count under 1,000 stays**, and so does a wrong count on a
  return that also reports large contributions or grants.
- **NCCS publishes dollar amounts as filed.** Negative grants ($94
  million to $274 million a year) and two very large values (SDG
  Impact Fund, Jasper Ridge Charitable Fund) are not reviewed here.
- **SDG Impact Fund has no 2023 return** in the newest release. It
  reported $10.1 billion in 2022.

## Alternatives not chosen

- **Publish every count as filed, with a warning.** This was the
  practice until now. A total that is 93% errors is of no use to a
  reader, with or without a warning.
- **Blank every count above one million.** It misses the wrong counts
  between 1,000 and one million, which hold at least a quarter of the
  total. It also removes one real sponsor.
- **Name the real sponsors as exceptions.** Someone would have to keep
  the list, and the build would blank a new platform until someone
  added it.
- **Drop the whole return.** Its dollar amounts are not shown to be
  wrong, and dropping them would lower the dollar totals.
- **Take tax year 2023 off the dashboard.** The newer release holds the
  returns that were absent. Returns keep arriving for every recent
  year, and the note on the panel says so.

## Consequences

- `Number of DAFs` falls by about 93% in a new version of the panel
  files. Earlier versions stay as they are (ADR 0042).
- No file name, column name or column type changes.
- The dashboard must move to the new version in the same change that
  removes its limit. With the limit gone and the old files, it would
  show the wrong counts.
- Each new e-file release can change recent years. The maintainer
  points the build at it by hand, in `config.yml`.

## Outcome

Not yet published. The release note for the new version will hold the
full account and the list of blanked returns.
