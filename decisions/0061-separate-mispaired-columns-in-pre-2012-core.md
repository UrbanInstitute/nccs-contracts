# 0061: Give each wrongly paired NCCS column its own place in the pre-2012 CORE

- **Status:** Proposed 2026-12-16
- **Date:** 2026-12-16
- **Deciders:** Thiyaghessan Poongundranar (tpoongundranar@urban.org)
- **Related:** ADR 0060 (the same kind of correction for `net_rent_real` and `total_revenue`, proposed in PR #151)
- **Also related:** [[0057-one-row-per-return-in-pre-2012-core]], [[0056-harmonized-format-compatibility-files]], [[0043-legacy-format-compatibility-views]], [[0033-deprecation-window-policy-and-critical-bug-override]], contracts `core-legacy` and `core-panel`, backlog rows 9l and 9p

## Context

Seventeen columns in the pre-2012 CORE for charities and nonprofits hold
values of a different item. The build pairs each original NCCS column
with a CORE column. For 20 NCCS columns, the NCCS description says one
thing and the CORE column name says another.

For example, `net_rental_income` holds rental expenses for nonprofits in
the 1991 to 1999 NCCS files.

ADR 0060 covers two more columns of this kind. This record covers the
rest of those found by reading the NCCS description of every pair.

## Decision

**Each item goes to a CORE column that means that item.** No amount is
dropped. Where no CORE column has that meaning, the build adds one.

"Values" counts the rows where the CORE takes a value other than zero
from the NCCS column today.

### Columns that mix two items

| NCCS column | What it holds | CORE column today | New CORE column | Values |
|---|---|---|---|---|
| `SAVINT` | Interest on savings, one year | `gross_income_interest_sec170` | `interest_savings_temporary_cash` (new) | 2,181,625 |
| `nInvLndEstimate` | Land, buildings and equipment held as investments | `land_bldg_equip_eoy` | `investments_land_bldg_equip_eoy` (new) | 20,728 |
| `SPEVTG` | Gross revenue from all special events | `gross_income_gaming_activities` | `special_events_gross_revenue` (new) | 1,785,478 |
| `FUNDINC` | Net income from all special events | `net_income_fundraising_events` | `special_events_net_income` (new) | 2,131,311 |
| `P1SPEVN` | Net income from all special events | `net_income_fundraising_events` | `special_events_net_income` (new) | 275,214 |
| `RENTEXP` | Rental expenses, real estate and personal property together | `rental_expense_real` | `rental_expenses_total` (new) | 283,675 |

### Columns that hold the wrong item

| NCCS column | What it holds | CORE column today | New CORE column | Values |
|---|---|---|---|---|
| `P1RENTE` | Rental expenses | `net_rental_income` | `rental_expenses_total` (new) | 69,389 |
| `P7INTXAT` | Interest income, the part excluded from unrelated business income | `interest_expense` | `interest_savings_excluded_sec512` (new) | 203,189 |
| `SOLICIT` | Total fundraising expenses | `fundraising_events_direct_expenses` | `total_fundraising_expenses` (new) | 1,244,683 |
| `P1FREXP` | Total fundraising expenses | `fundraising_events_direct_expenses` | `total_fundraising_expenses` (new) | 56,061 |
| `LOBOTH` | Other exempt purpose expenditures | `other_lobbying_amount` | `other_exempt_purpose_expenditures` (new) | 30,209 |
| `A6OEXPB` | Other exempt purpose expenditures | `other_lobbying_amount` | `other_exempt_purpose_expenditures` (new) | 13 |
| `P1SPEVC` | The part of special events income reported as contributions | `gross_income_fundraising_events` | `special_events_contributions` (new) | 86,612 |
| `P1SALES` | Gross receipts minus contributions and dues | `gross_receipts_public_use` | `sales_and_receipts` (new) | 1,370,194 |
| `P1SECURG` | Gross sales of securities | `gross_sales_other_assets` | `gross_sales_securities` | 74,819 |
| `GRROOT` | Grassroots lobbying expenditures | `total_lobbying_amount` | `grassroots_lobbying_amount` | 14,691 |
| `DirSupEstimate` | Direct public support, one year | `public_support_sec170` | `direct_public_support` (new) | 2,480,628 |
| `IndSupEstimate` | Indirect public support, one year | `public_support_subtotal_sec170` | `indirect_public_support` (new) | 510,529 |
| `NetLandCode` | Code for the source of the land estimate | `rpt_land_bldg_equip_cd` | `land_bldg_equip_estimate_source_cd` (new) | 3,876,167 |
| `OthAsstCode` | Code for the source of the other assets estimate | `rpt_other_assets_cd` | `other_assets_estimate_source_cd` (new) | 3,817,547 |

### Two NCCS columns come back

The build left out `P1RENTN` and `P1OTHG`, because another column always
filled their place first. With that fixed, `P1RENTN` (net rental income)
feeds `net_rental_income`. `P1OTHG` (gross sales of other assets) feeds
`gross_sales_other`. Both are in the 1997 to 1999 nonprofit files.

### The column name crosswalk keeps old code working

NCCS publishes a new version of the column name crosswalk
([`core-column-names`](../contracts/core-column-names.yml)) together with
the corrected files. It covers the moves in this record and in ADR 0060.

- **The row for each NCCS column that moves points to its new CORE
  column.** Code that starts from an NCCS name still finds its values.
- **A new crosswalk column, `previous_name`, gives the CORE column that
  held the values before.** Code that uses a CORE name, such as
  `net_rental_income`, can look up where those values are now. It is
  blank for rows that did not move.
- **The earlier version of the crosswalk stays published.** It describes
  the CORE files as they were before the correction.
- **The rows for the `F9_` names wait for the answer on the harmonized
  files** (see "Open question").

## What the numbers support

**The returns' own arithmetic agrees with the NCCS descriptions.** Two
sides agree when they are within 2 dollars.

| Comparison | Returns compared | Agree |
|---|---|---|
| `FUNDINC` equals `SPEVTG` minus special events expenses, charities | 1,414,487 | 99.4% |
| The same, nonprofits | 482,151 | 98.8% |
| Net rent equals gross rent minus `RENTEXP`, charities | 381,118 | 99.6% |
| The same, nonprofits | 206,488 | 99.7% |
| `P1SECURG` minus the cost of securities equals the gain on securities | 23,687 | 99.7% |
| `DirSupEstimate` plus `IndSupEstimate` is no more than total contributions | 3,255,101 | 99.9% |

The other pairs rest on the NCCS descriptions only.

The tables for each file, and how the counts were made, are in
[`notes/adr-0061-column-pairs-2026-12-16/`](../notes/adr-0061-column-pairs-2026-12-16/README.md).

## Not decided here

These six pairs need a closer look before the rebuild.

- `P7ESTRIN` feeds `rental_expense_real`, and NCCS describes it as
  rental expenses. The numbers do not support that. It equals net rental
  income (`P1RENTN`) on 54.7 percent of 46,530 returns, and rental
  expenses (`P1RENTE`) on 1.0 percent of 46,520. The form line has to be
  checked before it gets a new column. It puts 46,390 values other than
  zero in the CORE column today.
- `GRREC4` feeds `gross_receipts_admissions_sec509`. Its description
  points to a Schedule A line for section 170.
- `CashEstimate` feeds `noninterest_cash_eoy`. Its description says only
  "Estimated Cash".
- `InvSecEstimate` feeds `investments_eoy`. Its description covers
  investment securities only.
- `P6ESTTX` and `P6TXCRDT` are the two pairs in question for private
  foundations. Both are about tax payments and overpayments.

`OTHINC4` was also checked. It is total support, as its CORE column
says: it equals the sum of its two parts on 97.4 percent of 2,436,869
charity returns.

## Alternatives not chosen

- **Keep the columns and add a warning.** The wrong values would stay
  under names that readers trust.
- **Blank the wrong values.** This would remove amounts that are correct
  in themselves and only sit under the wrong name.
- **Correct only the clearest errors.** Users would face a second round
  of corrected files later.

## Consequences

- **Some CORE columns become blank for most or all years before 2011.**
  The amounts are in the new columns.
- **Readers who follow one of these columns across 2012 will see the
  earlier years go blank.** The older files do not hold the same item.
- **The merged panel changes in the same way,** because it reads the
  pre-2012 CORE.
- **Sector in Brief, its download API and the code of the `nccsdata` R
  package do not name any of these columns.** Anyone who downloaded the
  CORE files may use them.
- **The upload check will stop on the values that move** until each loss
  is recorded with its reason (ADR 0057 Decision 7).

## Open question: the harmonized files

ADR 0060 asks whether to correct the harmonized files once more. The
answer there covers this record too.

## Deprecation window

There are no 90 days of notice, for the reason ADR 0060 gives. The harm
here is that a reader gets a different item from the one the column
names, such as rental expenses in place of net rental income.

## Follow-up

1. Settle the pairs under "Not decided here".
2. Change the pairs in `nccs-data-core`. Add a test that stops the build
   when two NCCS columns in one file feed the same CORE column, unless a
   decision record allows it.
3. Rebuild once, together with ADR 0060 and the items in row 9l.
4. Before the upload, show the maintainer the counts of rows, returns
   and filled values per column, before and after. Confirm that every
   value that left a column is in its new column.
5. Publish the new crosswalk version in the same release. Before that,
   check that every old CORE name in the tables above can be looked up
   in `previous_name`.
6. Update the written agreements `core-legacy`, `core-panel` and
   `core-column-names`, and write the release note. The release note
   links to the crosswalk and does not repeat the list of moves.

## Outcome

_To be filled after the corrected files are published._
