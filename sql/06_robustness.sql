-- Does the headline survive the obvious objections?

-- Objection 1: the 395 rows CMS flags as outliers in 2024 are driving it.
WITH y AS (
    SELECT brand_name, generic_name, year, total_dosage_units AS units, outlier_flag,
           total_spending/NULLIF(total_dosage_units,0) AS price
    FROM drug_year WHERE total_spending IS NOT NULL AND total_dosage_units > 0
)
SELECT 'excluding CMS outlier rows' AS scenario,
       ROUND(SUM((b.price - a.price) * a.units)/1e9, 2)  AS price_effect_bn,
       ROUND(SUM((b.units - a.units) * a.price)/1e9, 2)  AS volume_effect_bn
FROM y a
JOIN y b ON b.brand_name = a.brand_name
        AND (b.generic_name = a.generic_name OR (b.generic_name IS NULL AND a.generic_name IS NULL))
        AND a.year = 2020 AND b.year = 2024
WHERE COALESCE(a.outlier_flag,0) = 0 AND COALESCE(b.outlier_flag,0) = 0;

-- Objection 2: it is all GLP-1 drugs.
SELECT  ROUND(SUM(CASE WHEN year=2020 THEN total_spending END)/1e9, 2) AS glp1_2020_bn,
        ROUND(SUM(CASE WHEN year=2024 THEN total_spending END)/1e9, 2) AS glp1_2024_bn
FROM drug_year
WHERE LOWER(brand_name) REGEXP 'ozempic|wegovy|mounjaro|zepbound|trulicity|rybelsus|victoza|saxenda';
-- $6.71B -> $27.23B. That single class is 21.7% of all Part D growth, and it is
-- volume, not price. Ozempic alone contributed $14.7B of volume effect, its
-- dosage units going from 4M to 42M. So "it is partly GLP-1s" is true, and it
-- reinforces the volume conclusion rather than undermining it.

-- Objection 3: are generics behaving differently from brands?
WITH y AS (
    SELECT brand_name, generic_name, year, n_manufacturers, total_dosage_units AS units,
           total_spending/NULLIF(total_dosage_units,0) AS price
    FROM drug_year WHERE total_spending IS NOT NULL AND total_dosage_units > 0
)
SELECT  CASE WHEN a.n_manufacturers = 1 THEN 'single source'
             WHEN a.n_manufacturers <= 5 THEN '2 to 5 makers'
             ELSE '6+ makers' END                        AS competition,
        COUNT(*)                                         AS drugs,
        ROUND(SUM((b.price - a.price) * a.units)/1e9, 2) AS price_effect_bn
FROM y a
JOIN y b ON b.brand_name = a.brand_name
        AND (b.generic_name = a.generic_name OR (b.generic_name IS NULL AND a.generic_name IS NULL))
        AND a.year = 2023 AND b.year = 2024
GROUP BY competition ORDER BY price_effect_bn;
-- Heavily genericised drugs fell most (-$9.8B) which is expected. But
-- single-source brands also fell -$7.9B, and brands with no competition do not
-- usually cut prices. That is the part I cannot explain from this data alone.
