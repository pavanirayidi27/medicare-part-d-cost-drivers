-- The four-year price effect is -$3.3B, but that is an average hiding a turn.
-- Year by year the price effect was +6.6, +8.7, +6.9 and then -28.0.
-- Something happened in 2024 and this file is me trying to find out what.

-- 1. Price effect per year.
WITH y AS (
    SELECT brand_name, generic_name, year, total_spending AS spend,
           total_dosage_units AS units,
           total_spending/NULLIF(total_dosage_units,0) AS price
    FROM drug_year WHERE total_spending IS NOT NULL AND total_dosage_units > 0
)
SELECT a.year AS from_year, b.year AS to_year,
       ROUND(SUM((b.price - a.price) * a.units)/1e9, 2) AS price_effect_bn
FROM y a
JOIN y b ON b.brand_name = a.brand_name
        AND (b.generic_name = a.generic_name OR (b.generic_name IS NULL AND a.generic_name IS NULL))
        AND b.year = a.year + 1
GROUP BY a.year, b.year ORDER BY a.year;

-- 2. First guess: insulin. In January 2024 the big three manufacturers cut
--    insulin list prices by about 70-80%. Does that account for it?
WITH y AS (
    SELECT brand_name, generic_name, year, total_dosage_units AS units,
           total_spending/NULLIF(total_dosage_units,0) AS price,
           CASE WHEN LOWER(CONCAT(brand_name,' ',COALESCE(generic_name,''))) REGEXP
                'insulin|lantus|humalog|novolog|levemir|basaglar|tresiba|toujeo|admelog|fiasp|apidra|semglee|lyumjev|novolin|humulin|rezvoglar|soliqua|xultophy'
                THEN 1 ELSE 0 END AS is_insulin
    FROM drug_year WHERE total_spending IS NOT NULL AND total_dosage_units > 0
)
SELECT a.is_insulin,
       COUNT(*)                                          AS drugs,
       ROUND(SUM((b.price - a.price) * a.units)/1e9, 2)  AS price_effect_bn
FROM y a
JOIN y b ON b.brand_name = a.brand_name
        AND (b.generic_name = a.generic_name OR (b.generic_name IS NULL AND a.generic_name IS NULL))
        AND a.year = 2023 AND b.year = 2024
GROUP BY a.is_insulin;
-- insulin      177 drugs   -8.76
-- everything  3228 drugs  -19.26
--
-- So insulin is only 31% of it. My first guess was wrong, which is the reason
-- this file exists rather than a one-line conclusion about the insulin cap.

-- 3. If it is not one product group, how broad is it?
WITH y AS (
    SELECT brand_name, generic_name, year, total_dosage_units AS units,
           total_spending/NULLIF(total_dosage_units,0) AS price
    FROM drug_year WHERE total_spending IS NOT NULL AND total_dosage_units > 0
)
SELECT  CASE WHEN b.price < a.price THEN 'unit price fell' ELSE 'unit price rose' END AS direction,
        COUNT(*)                                         AS drugs,
        ROUND(SUM((b.price - a.price) * a.units)/1e9, 2) AS price_effect_bn
FROM y a
JOIN y b ON b.brand_name = a.brand_name
        AND (b.generic_name = a.generic_name OR (b.generic_name IS NULL AND a.generic_name IS NULL))
        AND a.year = 2023 AND b.year = 2024
GROUP BY direction;
-- fell: 2,583 drugs.  rose: 645.
-- Four out of five drugs got cheaper per unit in a single year, across brands
-- and generics alike. That is not a product story, it is a system story, and
-- this dataset on its own cannot tell me which policy change caused it.
-- What I would need: Part D plan-level data, or the CMS methodology notes for
-- the 2024 benefit redesign. Flagged in the README as unresolved.
