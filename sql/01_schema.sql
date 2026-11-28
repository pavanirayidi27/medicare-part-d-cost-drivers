-- Medicare Part D spending, 2020-2024
-- Schema and load. MySQL 8.0.
--
-- CMS publishes this file wide: one row per drug with every metric repeated
-- for each year (Tot_Spndng_2020, Tot_Spndng_2021 ... 46 columns in total).
-- That shape is fine for a spreadsheet and useless for analysis, so the first
-- job was flattening it into one row per drug per year.
--
-- The CSV loaded here is the already-flattened version in ../data/. The
-- flattening itself is in ../README.md under "Reshaping the file".

DROP TABLE IF EXISTS drug_year;
DROP TABLE IF EXISTS drug_manufacturer;

CREATE TABLE drug_year (
    id                      INT AUTO_INCREMENT PRIMARY KEY,
    brand_name              VARCHAR(120) NOT NULL,
    generic_name            VARCHAR(200),
    n_manufacturers         INT,
    year                    SMALLINT      NOT NULL,
    total_spending          DECIMAL(18,2),
    total_dosage_units      DECIMAL(20,3),
    total_claims            INT,
    total_beneficiaries     INT,
    cms_avg_spend_per_unit  DECIMAL(16,8),  -- CMS's own weighted figure
    implied_price_per_unit  DECIMAL(16,6),  -- spending / dosage units, computed here
    outlier_flag            TINYINT,
    UNIQUE KEY uq_drug_year (brand_name, generic_name, year),
    INDEX idx_year  (year),
    INDEX idx_brand (brand_name)
);

CREATE TABLE drug_manufacturer (
    id             INT AUTO_INCREMENT PRIMARY KEY,
    brand_name     VARCHAR(120) NOT NULL,
    generic_name   VARCHAR(200),
    manufacturer   VARCHAR(120) NOT NULL,
    spending_2024  DECIMAL(18,2),
    INDEX idx_brand (brand_name),
    INDEX idx_mftr  (manufacturer)
);

LOAD DATA LOCAL INFILE '../data/part_d_drug_year.csv'
INTO TABLE drug_year
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 ROWS
(brand_name, generic_name, n_manufacturers, year, @sp, @du, @cl, @be, @cms, @imp, @fl)
SET total_spending         = NULLIF(@sp,''),
    total_dosage_units     = NULLIF(@du,''),
    total_claims           = NULLIF(@cl,''),
    total_beneficiaries    = NULLIF(@be,''),
    cms_avg_spend_per_unit = NULLIF(@cms,''),
    implied_price_per_unit = NULLIF(@imp,''),
    outlier_flag           = NULLIF(@fl,'');

LOAD DATA LOCAL INFILE '../data/part_d_manufacturers.csv'
INTO TABLE drug_manufacturer
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 ROWS
(brand_name, generic_name, manufacturer, @s)
SET spending_2024 = NULLIF(@s,'');

-- Expect 16,192 drug-year rows covering 3,625 drugs.
SELECT COUNT(*) AS rows_loaded,
       COUNT(DISTINCT CONCAT(brand_name,'|',generic_name)) AS distinct_drugs,
       MIN(year) AS first_year, MAX(year) AS last_year
FROM drug_year;
