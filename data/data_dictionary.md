# Data dictionary

## part_d_drug_year.csv

16,192 rows. One row per drug per year, reshaped from the wide CMS file.
Only CMS `Overall` rows are here. Manufacturer rows are in the other file.

| Column | Notes |
|---|---|
| `brand_name` | As CMS writes it. A trailing `*` in the source marks a name CMS annotates; kept as is. |
| `generic_name` | Blank for a handful of rows where CMS gives none. |
| `n_manufacturers` | How many makers CMS lists. 1 means single source. Useful as a rough competition proxy. |
| `year` | 2020 to 2024. |
| `total_spending` | US dollars, gross of manufacturer rebates. |
| `total_dosage_units` | Dosage units dispensed. Not comparable between drugs. |
| `total_claims` | Prescription fills. |
| `total_beneficiaries` | Distinct people. Suppressed by CMS for small counts. |
| `cms_avg_spend_per_unit` | CMS's own weighted per-unit figure. Not used in the decomposition, see README. |
| `implied_price_per_unit` | `total_spending / total_dosage_units`. This is the price used throughout. |
| `outlier_flag` | 1 where CMS flags the row. 395 in 2024. |

A blank spending or units cell means the drug was not reported that year, either
because it did not exist or because it sat below the CMS reporting threshold.
The file does not let you tell those two apart.

## part_d_manufacturers.csv

10,911 rows, one per drug per manufacturer, with 2024 spending.

**Do not sum spending across both files.** Each drug's money appears in both,
which is the trap written up in `sql/02_the_double_count_trap.sql`.
