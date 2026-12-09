-- ============================================================
-- CAFE SALES DATA CLEANING
-- ============================================================
-- Purpose:
--   Create a cleaned, analysis-ready copy of the raw cafe sales
--   data while preserving the original table.
--
-- Input table : dirty_cafe_sales
-- Output table: cleaned_cafe_sales
--
-- Cleaning steps:
--   1. Recreate the working table and standardize column names.
--   2. Normalize invalid/missing values and trim text fields.
--   3. Check duplicate transaction IDs and remove repeated IDs.
--   4. Convert numeric and date columns to appropriate data types.
--   5. Recover missing values only where the available data
--      supports an unambiguous or mathematically valid recovery.
--   6. Remove rows with at least two unrecoverable core-field NULLs.
--   7. Label missing payment methods and locations as 'Unknown'.
--   8. Validate remaining NULLs, categories, totals, and row counts.
--
-- Missing-value policy:
--   * item and transaction_date remain NULL when they cannot be
--     recovered reliably; guessing would introduce false data.
--   * payment_method and location use 'Unknown' because these
--     descriptive fields are useful to retain in grouped analysis.
--   * quantity, price_per_unit, and total_spent are recovered
--     where possible; rows with >= 2 unrecoverable core NULLs
--     are removed.
--
-- Requirement: MySQL 8.0+ (uses window functions).
-- Run this entire script whenever you want to rebuild the cleaned
-- table from the untouched raw table.
-- ============================================================

USE cafe_project;

-- 1. Rebuild the working copy. The raw table is never modified.
DROP TABLE IF EXISTS cleaned_cafe_sales;

CREATE TABLE cleaned_cafe_sales AS
SELECT *
FROM dirty_cafe_sales;

-- Record the raw row count for before/after comparison.
SELECT COUNT(*) AS rows_in_raw_table
FROM dirty_cafe_sales;

-- 2. Standardize column names.
ALTER TABLE cleaned_cafe_sales
    RENAME COLUMN `Transaction ID` TO transaction_id,
    RENAME COLUMN `Item` TO item,
    RENAME COLUMN `Quantity` TO quantity,
    RENAME COLUMN `Price Per Unit` TO price_per_unit,
    RENAME COLUMN `Total Spent` TO total_spent,
    RENAME COLUMN `Payment Method` TO payment_method,
    RENAME COLUMN `Location` TO location,
    RENAME COLUMN `Transaction Date` TO transaction_date;

-- Inspect the copied data before applying cleaning rules.
SELECT *
FROM cleaned_cafe_sales
LIMIT 20;

-- 3. Normalize text fields:
--    - trim leading/trailing spaces;
--    - standardize case to uppercase;
--    - convert blank, ERROR, and UNKNOWN tokens to NULL.
-- Uppercase is intentional: it prevents values such as 'Cash'
-- and 'cash' from being treated as separate categories.
UPDATE cleaned_cafe_sales
SET
    transaction_id = CASE
        WHEN transaction_id IS NULL
          OR TRIM(UPPER(transaction_id)) IN ('', 'ERROR', 'UNKNOWN')
        THEN NULL
        ELSE TRIM(transaction_id)
    END,
    item = CASE
        WHEN item IS NULL
          OR TRIM(UPPER(item)) IN ('', 'ERROR', 'UNKNOWN')
        THEN NULL
        ELSE UPPER(TRIM(item))
    END,
    payment_method = CASE
        WHEN payment_method IS NULL
          OR TRIM(UPPER(payment_method)) IN ('', 'ERROR', 'UNKNOWN')
        THEN NULL
        ELSE UPPER(TRIM(payment_method))
    END,
    location = CASE
        WHEN location IS NULL
          OR TRIM(UPPER(location)) IN ('', 'ERROR', 'UNKNOWN')
        THEN NULL
        ELSE UPPER(TRIM(location))
    END;

-- Normalize invalid tokens and whitespace in numeric fields.
UPDATE cleaned_cafe_sales
SET
    quantity = CASE
        WHEN quantity IS NULL
          OR TRIM(UPPER(quantity)) IN ('', 'ERROR', 'UNKNOWN')
        THEN NULL
        ELSE TRIM(quantity)
    END,
    price_per_unit = CASE
        WHEN price_per_unit IS NULL
          OR TRIM(UPPER(price_per_unit)) IN ('', 'ERROR', 'UNKNOWN')
        THEN NULL
        ELSE TRIM(price_per_unit)
    END,
    total_spent = CASE
        WHEN total_spent IS NULL
          OR TRIM(UPPER(total_spent)) IN ('', 'ERROR', 'UNKNOWN')
        THEN NULL
        ELSE TRIM(total_spent)
    END,
    transaction_date = CASE
        WHEN transaction_date IS NULL
          OR TRIM(UPPER(transaction_date)) IN ('', 'ERROR', 'UNKNOWN')
        THEN NULL
        ELSE TRIM(transaction_date)
    END;

-- 4. Check duplicate transaction IDs.
-- A transaction ID should identify one transaction. This check
-- deliberately partitions by transaction_id alone, not every column.
SELECT
    transaction_id,
    COUNT(*) AS occurrences
FROM cleaned_cafe_sales
WHERE transaction_id IS NOT NULL
GROUP BY transaction_id
HAVING COUNT(*) > 1
ORDER BY occurrences DESC, transaction_id;

-- Add a temporary unique row key so even completely identical
-- duplicate rows can be removed safely.
ALTER TABLE cleaned_cafe_sales
    ADD COLUMN cleaning_row_id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY FIRST;

-- For repeated transaction IDs, retain the row with the most
-- populated business fields. If tied, retain the earliest copied row.
DELETE target
FROM cleaned_cafe_sales AS target
JOIN (
    SELECT cleaning_row_id
    FROM (
        SELECT
            cleaning_row_id,
            ROW_NUMBER() OVER (
                PARTITION BY transaction_id
                ORDER BY
                    (
                        (item IS NOT NULL) +
                        (quantity IS NOT NULL) +
                        (price_per_unit IS NOT NULL) +
                        (total_spent IS NOT NULL) +
                        (payment_method IS NOT NULL) +
                        (location IS NOT NULL) +
                        (transaction_date IS NOT NULL)
                    ) DESC,
                    cleaning_row_id ASC
            ) AS row_num
        FROM cleaned_cafe_sales
        WHERE transaction_id IS NOT NULL
    ) AS ranked_duplicates
    WHERE row_num > 1
) AS duplicates_to_remove
    ON target.cleaning_row_id = duplicates_to_remove.cleaning_row_id;

-- Remove the helper key; it is not part of the analysis dataset.
ALTER TABLE cleaned_cafe_sales
    DROP COLUMN cleaning_row_id;

-- Confirm that no repeated non-NULL transaction IDs remain.
SELECT
    transaction_id,
    COUNT(*) AS occurrences
FROM cleaned_cafe_sales
WHERE transaction_id IS NOT NULL
GROUP BY transaction_id
HAVING COUNT(*) > 1;

-- 5. Convert numeric columns to numeric data types.
ALTER TABLE cleaned_cafe_sales
    MODIFY COLUMN quantity INT NULL,
    MODIFY COLUMN price_per_unit DECIMAL(10,2) NULL,
    MODIFY COLUMN total_spent DECIMAL(10,2) NULL;

-- 6. Convert transaction_date to DATE.
-- The source dataset uses YYYY-MM-DD. Invalid/unparseable strings
-- are set to NULL before changing the column type.
UPDATE cleaned_cafe_sales
SET transaction_date = NULL
WHERE transaction_date IS NOT NULL
  AND STR_TO_DATE(transaction_date, '%Y-%m-%d') IS NULL;

UPDATE cleaned_cafe_sales
SET transaction_date = STR_TO_DATE(transaction_date, '%Y-%m-%d')
WHERE transaction_date IS NOT NULL;

ALTER TABLE cleaned_cafe_sales
    MODIFY COLUMN transaction_date DATE NULL;

-- 7. Recover missing unit prices only when an item has exactly
-- one known price in the remaining data.
SELECT COUNT(*) AS missing_price_per_unit_before_recovery
FROM cleaned_cafe_sales
WHERE price_per_unit IS NULL;

UPDATE cleaned_cafe_sales AS target
JOIN (
    SELECT
        item,
        MAX(price_per_unit) AS known_price
    FROM cleaned_cafe_sales
    WHERE item IS NOT NULL
      AND price_per_unit IS NOT NULL
    GROUP BY item
    HAVING COUNT(DISTINCT price_per_unit) = 1
) AS source
    ON target.item = source.item
SET target.price_per_unit = source.known_price
WHERE target.price_per_unit IS NULL;

-- If price is still missing, derive it from total_spent / quantity.
-- Only non-zero quantities are used.
UPDATE cleaned_cafe_sales
SET price_per_unit = total_spent / quantity
WHERE price_per_unit IS NULL
  AND total_spent IS NOT NULL
  AND quantity IS NOT NULL
  AND quantity <> 0;

-- 8. Recover missing item names only when one item maps to that
-- exact price in the available data.
SELECT COUNT(*) AS missing_items_before_recovery
FROM cleaned_cafe_sales
WHERE item IS NULL;

UPDATE cleaned_cafe_sales AS target
JOIN (
    SELECT
        price_per_unit,
        MAX(item) AS known_item
    FROM cleaned_cafe_sales
    WHERE item IS NOT NULL
      AND price_per_unit IS NOT NULL
    GROUP BY price_per_unit
    HAVING COUNT(DISTINCT item) = 1
) AS source
    ON target.price_per_unit = source.price_per_unit
SET target.item = source.known_item
WHERE target.item IS NULL;

-- 9. Recover missing quantities from total_spent / price_per_unit.
-- Accept the recovery only when the result is a whole number,
-- because quantity is stored as INT.
SELECT COUNT(*) AS missing_quantity_before_recovery
FROM cleaned_cafe_sales
WHERE quantity IS NULL;

UPDATE cleaned_cafe_sales
SET quantity = ROUND(total_spent / price_per_unit, 0)
WHERE quantity IS NULL
  AND total_spent IS NOT NULL
  AND price_per_unit IS NOT NULL
  AND price_per_unit <> 0
  AND ABS(
        (total_spent / price_per_unit) -
        ROUND(total_spent / price_per_unit, 0)
      ) < 0.000001;

-- 10. Recalculate total_spent wherever both quantity and unit price
-- are known. total_spent is a derived value, so this also corrects
-- inconsistent existing totals rather than preserving bad arithmetic.
UPDATE cleaned_cafe_sales
SET total_spent = quantity * price_per_unit
WHERE quantity IS NOT NULL
  AND price_per_unit IS NOT NULL;

-- 11. Review core-field NULLs before removing incomplete rows.
SELECT
    COUNT(*) AS rows_before_incomplete_row_removal,
    SUM(item IS NULL) AS missing_item,
    SUM(quantity IS NULL) AS missing_quantity,
    SUM(price_per_unit IS NULL) AS missing_price_per_unit,
    SUM(total_spent IS NULL) AS missing_total_spent
FROM cleaned_cafe_sales;

SELECT *
FROM cleaned_cafe_sales
WHERE
    (item IS NULL) +
    (quantity IS NULL) +
    (price_per_unit IS NULL) +
    (total_spent IS NULL) >= 2;

SELECT COUNT(*) AS rows_with_two_or_more_core_nulls
FROM cleaned_cafe_sales
WHERE
    (item IS NULL) +
    (quantity IS NULL) +
    (price_per_unit IS NULL) +
    (total_spent IS NULL) >= 2;

-- Remove rows with at least two unrecoverable NULLs among the four
-- core transaction fields. A single missing item is retained because
-- the remaining transaction value can still be analyzed.
DELETE FROM cleaned_cafe_sales
WHERE
    (item IS NULL) +
    (quantity IS NULL) +
    (price_per_unit IS NULL) +
    (total_spent IS NULL) >= 2;

-- 12. Fill missing payment and location categories with 'Unknown'.
-- These values are retained as explicit categories, not treated as
-- known payment methods or known physical locations in EDA.
UPDATE cleaned_cafe_sales
SET payment_method = 'UNKNOWN'
WHERE payment_method IS NULL;

UPDATE cleaned_cafe_sales
SET location = 'UNKNOWN'
WHERE location IS NULL;

-- 13. Final data-quality checks.

-- Remaining NULL counts. item and transaction_date may legitimately
-- remain NULL when the source does not provide enough information.
SELECT
    COUNT(*) AS final_row_count,
    SUM(transaction_id IS NULL) AS missing_transaction_id,
    SUM(item IS NULL) AS missing_item,
    SUM(quantity IS NULL) AS missing_quantity,
    SUM(price_per_unit IS NULL) AS missing_price_per_unit,
    SUM(total_spent IS NULL) AS missing_total_spent,
    SUM(payment_method IS NULL) AS missing_payment_method,
    SUM(location IS NULL) AS missing_location,
    SUM(transaction_date IS NULL) AS missing_transaction_date
FROM cleaned_cafe_sales;

-- Check category values after trimming and case standardization.
-- Review the result for unexpected spelling variants or categories.
SELECT DISTINCT
    item,
    payment_method,
    location
FROM cleaned_cafe_sales
ORDER BY item, payment_method, location;

-- Check arithmetic consistency. This query should return zero rows.
SELECT *
FROM cleaned_cafe_sales
WHERE quantity IS NOT NULL
  AND price_per_unit IS NOT NULL
  AND total_spent IS NOT NULL
  AND total_spent <> ROUND(quantity * price_per_unit, 2);

-- Count any remaining duplicate transaction IDs. This should return
-- zero rows for non-NULL transaction IDs.
SELECT
    transaction_id,
    COUNT(*) AS occurrences
FROM cleaned_cafe_sales
WHERE transaction_id IS NOT NULL
GROUP BY transaction_id
HAVING COUNT(*) > 1;

-- Compare raw and cleaned row counts. The difference includes rows
-- removed for repeated transaction IDs and >= 2 core-field NULLs.
SELECT
    (SELECT COUNT(*) FROM dirty_cafe_sales) AS raw_rows,
    (SELECT COUNT(*) FROM cleaned_cafe_sales) AS cleaned_rows,
    (SELECT COUNT(*) FROM dirty_cafe_sales) -
    (SELECT COUNT(*) FROM cleaned_cafe_sales) AS rows_removed;

-- Preview the final analysis-ready table.
SELECT *
FROM cleaned_cafe_sales
LIMIT 20;

COMMIT;

-- ============================================================
-- END OF DATA CLEANING
-- ============================================================