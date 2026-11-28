-- The core of the project.
--
-- Spending = price x quantity. So when spending changes between two years,
-- part of it is price moving and part is quantity moving. Separating them
-- tells you whether a payer has a pricing problem or a utilisation problem,
-- and those have completely different answers.
--
-- For a drug present in both years:
--     price effect  = (P1 - P0) * Q0
--     volume effect = (Q1 - Q0) * P0
--     interaction   = (P1 - P0) * (Q1 - Q0)
--
-- Those three sum exactly to the change in spending. The interaction term is
-- the bit people usually drop or quietly fold into one of the other two. I
-- report it on its own because it is 2.9% of the total here, which is small
-- but not nothing, and hiding it would overstate whichever effect absorbed it.
--
-- Drugs present in only one of the two years are NOT price or volume growth.
-- They are new products arriving or old ones leaving, and they get their own
-- line. Missing this is the easiest way to get a wrong answer.

WITH y AS (
    SELECT brand_name, generic_name, year,
           total_spending AS spend,
           total_dosage_units AS units,
           total_spending / NULLIF(total_dosage_units,0) AS price
    FROM drug_year
    WHERE total_spending IS NOT NULL AND total_dosage_units > 0
),
pair AS (
    SELECT  COALESCE(a.brand_name, b.brand_name)     AS brand_name,
            COALESCE(a.generic_name, b.generic_name) AS generic_name,
            a.spend AS spend_0, a.units AS units_0, a.price AS price_0,
            b.spend AS spend_1, b.units AS units_1, b.price AS price_1
    FROM        (SELECT * FROM y WHERE year = 2020) a
    LEFT JOIN   (SELECT * FROM y WHERE year = 2024) b
           ON b.brand_name = a.brand_name
          AND (b.generic_name = a.generic_name OR (b.generic_name IS NULL AND a.generic_name IS NULL))
    UNION
    SELECT  COALESCE(a.brand_name, b.brand_name),
            COALESCE(a.generic_name, b.generic_name),
            a.spend, a.units, a.price, b.spend, b.units, b.price
    FROM        (SELECT * FROM y WHERE year = 2024) b
    LEFT JOIN   (SELECT * FROM y WHERE year = 2020) a
           ON a.brand_name = b.brand_name
          AND (a.generic_name = b.generic_name OR (a.generic_name IS NULL AND b.generic_name IS NULL))
),
effects AS (
    SELECT
        brand_name, generic_name,
        CASE WHEN price_0 IS NOT NULL AND price_1 IS NOT NULL
             THEN (price_1 - price_0) * units_0 END                      AS price_effect,
        CASE WHEN price_0 IS NOT NULL AND price_1 IS NOT NULL
             THEN (units_1 - units_0) * price_0 END                      AS volume_effect,
        CASE WHEN price_0 IS NOT NULL AND price_1 IS NOT NULL
             THEN (price_1 - price_0) * (units_1 - units_0) END          AS interaction,
        CASE WHEN price_0 IS NULL  THEN spend_1 END                      AS entrant,
        CASE WHEN price_1 IS NULL  THEN -spend_0 END                     AS exit_drug
    FROM pair
)
SELECT
    ROUND(SUM(price_effect) /1e9, 2) AS price_bn,
    ROUND(SUM(volume_effect)/1e9, 2) AS volume_bn,
    ROUND(SUM(interaction)  /1e9, 2) AS interaction_bn,
    ROUND(SUM(entrant)      /1e9, 2) AS new_drugs_bn,
    ROUND(SUM(exit_drug)    /1e9, 2) AS discontinued_bn,
    ROUND((SUM(price_effect)+SUM(volume_effect)+SUM(interaction)
          +SUM(entrant)+SUM(exit_drug))/1e9, 2) AS total_change_bn
FROM effects;

-- price       -3.28
-- volume      63.73
-- interaction  2.78
-- new drugs   31.34   (738 products)
-- exits        0.00
-- ------------------
-- total       94.58   which matches 288.67 - 194.09 exactly.
--
-- Read that again: Part D spending rose 48.7% in four years and the price
-- component is NEGATIVE. Two thirds of the growth is more medicine being
-- dispensed, and a third is drugs that did not exist in 2020.
