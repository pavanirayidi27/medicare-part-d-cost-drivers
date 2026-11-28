# Medicare Part D: what actually drove $94.6B of spending growth

Medicare's Part D drug bill went from $194.1B in 2020 to $288.7B in 2024. That is a 48.7% increase in four years, and the usual explanation is that drug prices keep going up.

I checked. Prices are not what happened.

| Component | US$ billions | Share of growth |
|---|---:|---:|
| Volume (more units dispensed) | +63.73 | 67.4% |
| New drugs entering the data | +31.34 | 33.1% |
| Price x volume interaction | +2.78 | 2.9% |
| **Price** | **-3.28** | **-3.5%** |
| Drugs discontinued | 0.00 | 0.0% |
| **Total** | **+94.58** | **100%** |

![Decomposition of Part D growth](charts/01_decomposition_waterfall.png)

Two thirds of the growth is more medicine being dispensed. A third is products that did not exist in 2020. The price contribution, across every drug Medicare paid for in both years, is slightly negative.

---

## Where the data came from

CMS publishes [Medicare Part D Spending by Drug](https://data.cms.gov/summary-statistics-on-use-and-payments/medicare-medicaid-spending-by-drug/medicare-part-d-spending-by-drug) once a year. I used the RY26 release, published 9 June 2026, which covers 2020 through 2024. It is a single CSV, 5.3 MB, public domain.

It arrives in an awkward shape: 46 columns, one row per drug, with every metric repeated per year. `Tot_Spndng_2020`, `Tot_Spndng_2021`, and so on, all the way across. Fine for a spreadsheet, useless for anything else, so the first job was reshaping it into one row per drug per year. That gave 16,192 rows from 3,625 drugs, which is what everything here runs against.

## The thing that nearly got me

My first national total for 2024 came out at $577B. CMS's own summary page says Part D spending is nowhere near that.

The file has 14,536 rows but only 3,625 drugs. Each drug appears once as an `Overall` row and then again once for every manufacturer that makes it. Sum the raw file and you count all the money twice, almost exactly.

Eliquis is the clean example. The `Overall` row says $20.77B for 2024. The single BMS Primarycare row underneath says $20.77B as well. Same money, listed twice, and nothing in the file shouts at you about it.

Filtering to `Overall` gives $288.67B, which reconciles. I kept the manufacturer rows in a separate table so they are still there for questions about who makes what, but nothing in the analysis sums across both.

`sql/02_the_double_count_trap.sql` has the check.

## How the decomposition works

Spending is price times quantity. So when spending changes, part of it is price moving and part is quantity moving, and separating them tells you whether you have a pricing problem or a utilisation problem.

For a drug present in both years:

```
price effect  = (P1 - P0) x Q0
volume effect = (Q1 - Q0) x P0
interaction   = (P1 - P0) x (Q1 - Q0)
```

Those three sum exactly to the change in spending.

Three decisions worth stating.

**I report the interaction term separately.** Most write-ups quietly fold it into price or volume. It is $2.78B here, which is small, but assigning it to one side would overstate that side and I would rather show it.

**Drugs that appear in only one of the two years are not price or volume growth.** They are new products arriving. 738 of them, worth $31.3B, or a third of the entire increase. Folding those into volume would have made the volume story look even bigger than it is, and wrongly.

**I compute price as spending divided by dosage units rather than using the CMS price column.** CMS publishes `Avg_Spnd_Per_Dsg_Unt_Wghtd`, which is weighted across dosage forms. Median gap between that and spending/units is only 0.02%, but the tail runs much wider, and if price times quantity does not reconcile to spending then the decomposition does not add up. Deriving price keeps the arithmetic closed.

## Year by year, the picture changes

![Price and volume effect by year](charts/02_price_vs_volume_by_year.png)

The four-year price effect of -$3.3B is an average hiding a turn. Price was adding $6B to $9B every year through 2023. Then 2024 removed $28B in one go, wiping out four years of accumulated price growth.

That is a big enough move that it is really the story, so I went after it.

## Where I was wrong

My first assumption was insulin. In January 2024 the major manufacturers cut insulin list prices by around 70% to 80%, and the data shows exactly that: Lantus Solostar from $30.28 to $6.11 per unit, Novolog Flexpen $38.83 to $8.90, Humalog Kwikpen $35.80 to $9.91.

![Insulin against everything else](charts/03_insulin_vs_rest.png)

Insulin unit prices rose every year to 2023 and then fell 47%. Clean, dramatic, and it looked like the answer.

It is not. Insulin accounts for -$8.76B of the 2024 price effect. The total is -$28.01B. So insulin is 31% of it and something else is doing the other $19.26B.

When I split the remainder by drug, it is not concentrated at all. The twenty largest non-insulin price declines together make up only 34% of it.

![Breadth of the 2024 decline](charts/04_breadth_of_decline.png)

**2,583 out of 3,228 non-insulin drugs had a lower price per unit in 2024 than in 2023.** Four in five. It happened to heavily genericised drugs, which you would expect, and it happened almost as much to single-source brands, which you would not. Brand drugs with no competition do not usually cut prices.

I cannot tell you why from this dataset. The 2024 Part D benefit redesign under the Inflation Reduction Act is the obvious candidate, and biosimilar and generic entry explains part of it, but neither is something I can demonstrate with spending-by-drug data alone. To settle it I would want plan-level Part D data or the CMS methodology notes for the 2024 redesign.

I would rather leave that open than attach a confident reason to it.

## The volume side

The growth that did happen is concentrated in a way worth seeing.

GLP-1 drugs went from $6.71B in 2020 to $27.23B in 2024. That single class accounts for **21.7% of all Part D growth**, and it is almost entirely volume. Ozempic's dosage units went from 4 million to 42 million, contributing $14.7B of volume effect on its own, the largest of any drug.

Jardiance added $8.16B of volume, Eliquis $7.09B, Farxiga $4.22B. These are not price stories. More people are taking them.

## What I would do with this

Writing for whoever runs cost strategy at a Part D plan, because an analysis
that stops at the finding is only half a job.

**Stop treating this as a price problem.** Across 3,228 non-insulin drugs,
total upward price pressure in 2024 was $1.63B. Volume added $40.9B in the same
year. Any effort aimed at negotiating existing drugs down is working on the
smaller number by a factor of twenty five.

**The growth is concentrated enough to manage by hand.** Ten drugs account for
59.7% of the four-year increase. Twenty five account for 84.6%. This is not a
3,625 drug problem, it is a twenty five drug problem, and that is a list a
single analyst can own and review quarterly.

**GLP-1 coverage is the biggest single decision on the table.** The class went
from $6.7B and 1.1 million beneficiaries in 2020 to $27.2B and 4.1 million in
2024. Growth is decelerating, 41.9% a year across the period but 24.3% in the
most recent year. Holding that most recent rate puts the class near $52B by
2027. That is a formulary and prior authorisation question, not a pricing one,
and it dwarfs every other lever here.

I would treat that projection as a planning range rather than a forecast. It is
a straight extrapolation of one class over five years, the rate is already
falling, and Medicare's negotiated prices under the Inflation Reduction Act
begin landing in 2026 on drugs that include several in this top list. Any of
those could bend it.

**Where price is rising, it is a short list.** 674 drugs raised unit price in
2024, and the top few are most of it: Stelara +10% on a $12,537 unit, Erleada
+19%, Zejula +60%. That is a negotiation agenda you could fit on one page,
rather than a programme.

## What this does not show

**Rebates.** This is the big one. CMS spending figures are gross of manufacturer rebates, which are confidential and substantial. Net prices are lower than what is here, and they may well move differently. Everything above is about list-level spending, not what Medicare finally pays.

**The 2024 price fall is measured, not explained.** See above.

**New drugs may not be new.** A drug appearing in 2024 but not 2020 might be genuinely new, or might have been below the CMS reporting threshold in 2020. The file does not distinguish those, and I have treated both as entrants.

**Dosage units are not comparable across drugs.** A unit of insulin and a unit of Ibrance are different things. The decomposition works within a drug over time, which is all it is used for here, but no cross-drug unit comparison is valid.

**No causality anywhere.** This is an arithmetic decomposition of what happened. It does not establish why.

## Running it

```bash
mysql -u root -p --local-infile=1 part_d < sql/01_schema.sql
```

Then `02` through `06` in order. Each file carries its expected output in comments, so any number in this README can be traced to the query that produced it.

| File | What it does |
|---|---|
| `sql/01_schema.sql` | Tables and load |
| `sql/02_the_double_count_trap.sql` | The Overall vs manufacturer problem |
| `sql/03_data_quality.sql` | Coverage, missingness, the price identity check |
| `sql/04_price_volume_decomposition.sql` | The headline |
| `sql/05_what_happened_in_2024.sql` | Chasing the $28B reversal |
| `sql/06_robustness.sql` | Outliers, GLP-1s, generic competition |
| `data/part_d_drug_year.csv` | 16,192 rows, reshaped from the CMS file |
| `data/part_d_manufacturers.csv` | The manufacturer rows, kept separate on purpose |
| `workbook/medicare_part_d_analysis.xlsx` | Summary, by year, top 40 drugs, insulin, and a method tab |
| `charts/` | The four charts above |

Source: Centers for Medicare & Medicaid Services, Medicare Part D Spending by Drug. Works of the U.S. Government are in the public domain. Use does not imply CMS endorsement.
