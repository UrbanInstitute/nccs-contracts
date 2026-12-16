# 0060: Which NCCS columns feed net rental income and total revenue in the pre-2012 CORE

- **Status:** Proposed 2026-12-16
- **Date:** 2026-12-16
- **Deciders:** Thiyaghessan Poongundranar (tpoongundranar@urban.org)
- **Related:** [[0057-one-row-per-return-in-pre-2012-core]] (filled values and the upload checks), [[0056-harmonized-format-compatibility-files]] (the harmonized files), [[0043-legacy-format-compatibility-views]] (the column name crosswalk), [[0033-deprecation-window-policy-and-critical-bug-override]], contract `core-legacy`, contract `core-panel`, backlog row 9p

## Context

Two columns in the pre-2012 CORE for charities and nonprofits hold wrong
values for some returns. Both take their value from more than one
original NCCS column. The build uses the first one that is filled, in
the order the columns appear in each NCCS file.

**`net_rent_real` mixes two different items.** It should hold net rental
income from real estate. The NCCS column for that item (`rntlincreal`)
is only in the 2011 NCCS files. The build also pairs `RETE_BOY` with
`net_rent_real`, and `RETE_BOY` is retained earnings at the beginning of
the year. So for returns from the 1997 to 2010 NCCS files,
`net_rent_real` holds retained earnings.

**`total_revenue` switches between two totals.** `TOTREV` is a total
that NCCS calculated. `TOTREV2` is the total on the form. The order of
the two columns is not the same in every NCCS file. So `TOTREV2` is used
for the 1999 charity file, the 2002 and 2003 nonprofit files and both
2011 files, and `TOTREV` is used for the others that hold both.

## Decision

1. **`net_rent_real` holds net rental income only.** The build stops
   using `RETE_BOY` for it. Where no NCCS file gives net rental income
   for a return, the column is blank.
2. **Retained earnings at the beginning of the year get their own
   column,** `retained_earnings_boy`, filled from `RETE_BOY`. The name
   matches the existing `retained_earnings_eoy` (end of the year).
3. **`total_revenue` takes `TOTREV2` where it is filled, and `TOTREV`
   otherwise.** The order of columns in a file no longer matters. Files
   that hold only one total keep using it.
4. **One exception, for the charity files of 1997 to 2001 and 2005.**
   It applies when both totals are filled and differ by more than
   $1,000 and by more than 10 percent of the larger one (signs ignored).
   Then `total_revenue` takes the total that is closer to the sum of
   the return's revenue lines. If both are equally close, it takes
   `TOTREV2`.
   - The revenue lines are `CONT`, `PROGREV`, `DUES`, `INVINC`,
     `NETRENT`, `SALESECN`, `SALEOTHN`, `FUNDINC`, `GRPROF` and
     `OTHINC`. A blank line counts as zero.
5. **The build makes these choices within each NCCS file,** before it
   fills blank values from older copies of a return (ADR 0057).

## Why the exception is needed

**Without it, a few large charities would get a badly wrong total.**
Today's values are also wrong for some returns. Amounts are in dollars.

| Charity | NCCS file | Today | `TOTREV2` only | This decision |
|---|---|---|---|---|
| Johns Hopkins University | 2001 | 2,282,442,000 | 2,282,442 | 2,282,442,000 |
| Stanford University | 1997 | 2,022,230,016 | 4,230,450 | 2,022,230,016 |
| New York University | 1997 | 16,885,999,616 | 1,688,600,064 | 1,688,600,064 |
| Presbyterian Hospital | 1998 | 144,668,992 | 511,467,008 | 511,467,008 |

**The exception brings more returns into line with a separate figure.**
Expenses plus net income should be close to total revenue. The table
counts the returns that meet the test in Decision 4, and how many of
them are more than 10 percent away from that figure.

| NCCS charity file | Returns tested | Today | `TOTREV2` only | This decision |
|---|---|---|---|---|
| 1997 | 61 | 25 | 57 | 23 |
| 1998 | 28 | 28 | 0 | 0 |
| 1999 | 12 | 0 | 0 | 0 |
| 2000 | 60 | 41 | 40 | 34 |
| 2001 | 69 | 41 | 62 | 38 |
| 2005 | 101 | 40 | 65 | 40 |
| **All six** | **331** | **175** | **224** | **135** |

**How the counts were made.** They come from the original NCCS files on
2026-12-16, before repeated returns are removed. They are not counts of
rows in the published CORE. The table for all 25 files and the steps to
repeat the counts are in
[`notes/adr-0060-total-revenue-2026-12-16/`](../notes/adr-0060-total-revenue-2026-12-16/).

## Limits

- **135 of the 331 returns still do not match** expenses plus net
  income. This decision does not correct them.
- **The years were chosen after seeing the results.** In the 2006 and
  2007 files the exception did worse than `TOTREV2` alone (178 returns
  more than 10 percent away, against 62), so it does not apply there.
- **The comparison is weaker for the redesigned form** (2008 onward).
  There, NCCS calculated `TOTREV` as expenses plus net income, so
  `TOTREV` always matches. That comparison was not used to choose
  between the totals for those years.

## Alternatives not chosen

- **Keep the first filled column.** The meaning of a column would still
  depend on the order of columns in a file.
- **Use `TOTREV2` with no exception.** It creates the errors shown above.
- **Apply the exception to every year.** It does worse in the 2006 and
  2007 files.
- **Correct the returns one by one.** Each correction would need its own
  evidence and upkeep.

## Consequences

- **`net_rent_real` becomes blank for most returns before 2012.** No
  amount is lost: the retained earnings move to `retained_earnings_boy`.
- **`total_revenue` changes by small amounts for many returns and by
  large amounts for a few.** The sum for the 1997 charity file falls
  from $729.06 billion to $713.83 billion, and New York University
  accounts for nearly all of that. In the files outside the exception,
  the changes add up to about $30 million or less in each file.
- **The merged panel changes for the same returns,** because it reads
  the pre-2012 CORE.
- **Sector in Brief reads `total_revenue`,** so it is rerun after the
  corrected files are published (backlog row 9d).
- **The upload check will stop on the blanked `net_rent_real` values**
  until each loss is recorded with its reason (ADR 0057 Decision 7).

## Open question: the harmonized files

**The maintainer still has to decide what happens to the harmonized
files.** ADR 0056 says they get no further builds. Their net rental
income column (`F9_08_REV_OTH_RENT_INCOME_REAL`) was filled from
`net_rent_real`, so it holds the same wrong values for these returns.
Their total revenue also comes from the CORE. The two choices are one
more correction, which would amend ADR 0056, or a note for readers.

## Deprecation window

We will not give 90 days of notice, because these are wrong values in
published files and ADR 0033 allows an exception for that. The harm is
that a reader of `net_rent_real` gets retained earnings. Total revenue
is about $15 billion too high for one university and hundreds of
millions of dollars too low for some hospitals. The files published now are copied aside before they are replaced, and the
release note tells readers what changed.

## Follow-up

1. Tell the known users of the pre-2012 CORE about this proposal before
   it is merged.
2. Change the pairings and the build in `nccs-data-core`, with tests for
   the two rules and for the order of published columns.
3. Decide the five other shared columns in row 9p and the items in row
   9l. Then rebuild and publish once, with all the changes together.
4. Before the upload, show the maintainer the counts of rows, returns
   and filled values per column, before and after. Confirm that every
   `RETE_BOY` value is in `retained_earnings_boy`.
5. Publish a new version of the column name crosswalk. It must show the
   new pairing and drop the caution on `RETE_BOY`.
6. Update the written agreements `core-legacy` and `core-panel`, and
   write the release note.

## Outcome

_To be filled after the corrected files are published._
