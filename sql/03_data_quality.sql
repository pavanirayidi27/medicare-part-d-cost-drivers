-- Checks run before trusting any of the analysis.

-- 1. Coverage. Drugs enter the file over time, they do not leave it.
SELECT  year,
        COUNT(*)                                        AS drugs_with_spending,
        SUM(total_spending IS NULL)                     AS missing_spending
FROM drug_year GROUP BY year ORDER BY year;
-- 2020 has 738 fewer drugs than 2024. Those are products that did not exist,
-- or were below the reporting threshold, in 2020. They are NOT price or volume
-- growth and have to be separated out. See 04.

-- 2. How many drugs run the whole five years?
SELECT COUNT(*) AS drugs_in_all_five_years FROM (
    SELECT brand_name, generic_name
    FROM drug_year
    WHERE total_spending IS NOT NULL
    GROUP BY brand_name, generic_name
    HAVING COUNT(DISTINCT year) = 5
) t;
-- 2,856 of 3,625, or 78.8%.

-- 3. Does price x units equal spending? Not exactly, and it matters.
SELECT  ROUND(AVG(ABS(cms_avg_spend_per_unit * total_dosage_units - total_spending)
              / total_spending) * 100, 3) AS mean_pct_gap
FROM drug_year
WHERE year = 2024 AND total_spending > 0 AND total_dosage_units > 0;
-- CMS weights its per-unit figure across dosage forms, so it does not multiply
-- back exactly. Median gap is 0.02% but the tail reaches far higher. I therefore
-- treat CMS spending as truth and derive price as spending / dosage units, so
-- that price x units reconciles to spending by construction.

-- 4. Outlier flags CMS sets on unusual rows.
SELECT year, outlier_flag, COUNT(*) AS n
FROM drug_year WHERE year IN (2023,2024)
GROUP BY year, outlier_flag ORDER BY year, outlier_flag;
-- 395 flagged in 2024. Kept in the headline and tested separately in 06.
