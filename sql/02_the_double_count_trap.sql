-- The mistake this file is built to avoid.
--
-- The CMS source file has 14,536 rows but only 3,625 drugs. Every drug appears
-- once as an "Overall" row and again once per manufacturer. Add up the raw file
-- and you count all the money twice.
--
-- I only noticed because my first national total looked roughly double what CMS
-- reports on its own summary page. Worth checking before anything else.

-- What the raw file gives you if you sum it blindly:
--   2020: $388.18B      2024: $577.34B
-- What is actually correct:
--   2020: $194.09B      2024: $288.67B
--
-- The flattened table in 01 already keeps only the Overall rows, so everything
-- below is clean. drug_manufacturer holds the per-manufacturer rows separately,
-- for questions about who makes what. Never sum spending across both tables.

-- Proof that the manufacturer rows restate the same money:
SELECT  dy.brand_name,
        dy.total_spending                   AS overall_2024,
        SUM(dm.spending_2024)               AS sum_of_manufacturer_rows,
        COUNT(dm.id)                        AS n_manufacturer_rows
FROM drug_year dy
JOIN drug_manufacturer dm
  ON dm.brand_name = dy.brand_name
 AND (dm.generic_name = dy.generic_name OR (dm.generic_name IS NULL AND dy.generic_name IS NULL))
WHERE dy.year = 2024
GROUP BY dy.brand_name, dy.total_spending
ORDER BY dy.total_spending DESC
LIMIT 10;
-- For single-source drugs the two columns match exactly, which is the tell.

-- National totals, the correct way.
SELECT  year,
        ROUND(SUM(total_spending)/1e9, 2) AS spending_bn,
        COUNT(*)                          AS drugs_reporting
FROM drug_year
WHERE total_spending IS NOT NULL
GROUP BY year
ORDER BY year;
-- 2020 194.09 | 2021 213.51 | 2022 239.78 | 2023 275.81 | 2024 288.67
