-- =====================================================================
-- Superstore retail analysis (SQLite, DB Browser for SQLite)
-- Database: superstore.db | Table loaded from CSV: orders
-- Select ONE query at a time, then press Execute (play button).
-- =====================================================================


-- =====================================================================
-- SECTION 0: DATA CHECKS (read-only, safe to re-run)
-- =====================================================================

-- 0.1 Peek at the data
SELECT * FROM orders LIMIT 5;

-- 0.2 Blanks in key columns (all should be 0)
SELECT
  SUM("Order Date" IS NULL OR "Order Date" = '') AS blank_date,
  SUM("Sales"      IS NULL OR "Sales"      = '') AS blank_sales,
  SUM("Profit"     IS NULL OR "Profit"     = '') AS blank_profit,
  SUM("City"       IS NULL OR "City"       = '') AS blank_city
FROM orders;

-- 0.3 Row count vs unique Row IDs (both 9994)
SELECT COUNT(*) AS total_rows, COUNT(DISTINCT "Row ID") AS unique_row_ids FROM orders;

-- 0.4 Repeated Order ID + Product ID pairs (8 found; most are legitimate separate lines)
SELECT "Order ID", "Product ID", COUNT(*) AS n
FROM orders
GROUP BY "Order ID", "Product ID"
HAVING COUNT(*) > 1;

-- 0.5 Exact duplicate lines on 8 fields (1 group found: Row IDs 3406 and 3407)
SELECT COUNT(*) AS exact_duplicate_groups FROM (
  SELECT 1 FROM orders
  GROUP BY "Order ID", "Product ID", "Product Name", "Order Date", "Quantity", "Discount", "Sales", "Profit"
  HAVING COUNT(*) > 1);

-- 0.6 Number types (Sales, Profit real; Quantity integer; Discount mixed integer/real is harmless)
SELECT typeof("Sales"), typeof("Profit"), typeof("Discount"), typeof("Quantity"), COUNT(*)
FROM orders GROUP BY 1,2,3,4;


-- =====================================================================
-- SECTION 1: SETUP (RUN ONCE ONLY - these will error if run again)
-- =====================================================================

-- 1.1 Convert M/D/YYYY text dates to YYYY-MM-DD in a new column
ALTER TABLE orders ADD COLUMN order_date_clean TEXT;

UPDATE orders SET order_date_clean = printf('%s-%02d-%02d',
  substr("Order Date", length("Order Date") - 3, 4),
  CAST(substr("Order Date", 1, instr("Order Date", '/') - 1) AS INTEGER),
  CAST(substr(substr("Order Date", instr("Order Date", '/') + 1), 1,
       instr(substr("Order Date", instr("Order Date", '/') + 1), '/') - 1) AS INTEGER));

-- 1.2 Check dates: range should be 2014-01-03 to 2017-12-30
SELECT MIN(order_date_clean), MAX(order_date_clean) FROM orders;
-- No month above 12 (should be 0)
SELECT COUNT(*) FROM orders WHERE CAST(substr(order_date_clean, 6, 2) AS INTEGER) > 12;

-- 1.3 Cleaned table: removes the one exact duplicate (keeps lowest Row ID). Count = 9993
CREATE TABLE orders_clean AS
SELECT * FROM orders
WHERE "Row ID" IN (
  SELECT MIN("Row ID") FROM orders
  GROUP BY "Order ID", "Product ID", "Product Name", "Order Date", "Quantity", "Discount", "Sales", "Profit");

SELECT COUNT(*) FROM orders_clean;


-- =====================================================================
-- Q1: DO DISCOUNTS DESTROY PROFIT, AND FROM WHAT LEVEL?
-- =====================================================================

SELECT
  CASE WHEN Discount = 0    THEN '1) 0%'
       WHEN Discount <= 0.1 THEN '2) up to 10%'
       WHEN Discount <= 0.2 THEN '3) 10-20%'
       WHEN Discount <= 0.3 THEN '4) 20-30%'
       WHEN Discount <= 0.5 THEN '5) 30-50%'
       ELSE '6) over 50%' END AS discount_band,
  COUNT(*) AS order_lines,
  ROUND(SUM(Sales), 2)  AS total_sales,
  ROUND(SUM(Profit), 2) AS total_profit,
  ROUND(100.0 * SUM(Profit) / SUM(Sales), 1) AS profit_margin_pct
FROM orders_clean
GROUP BY discount_band
ORDER BY discount_band;


-- =====================================================================
-- Q2: CATEGORIES AND SUB-CATEGORIES
-- =====================================================================

-- 2a. Category: sales, units, profit
SELECT Category,
       COUNT(*) AS order_lines,
       SUM(Quantity) AS units_sold,
       ROUND(SUM(Sales), 2)  AS total_sales,
       ROUND(SUM(Profit), 2) AS total_profit
FROM orders_clean
GROUP BY Category
ORDER BY total_sales DESC;

-- 2b. Sub-category: frequency, sales, profit, average discount (losers first)
SELECT "Sub-Category",
       COUNT(*) AS order_lines,
       ROUND(SUM(Sales), 2)  AS total_sales,
       ROUND(SUM(Profit), 2) AS total_profit,
       ROUND(AVG(Discount) * 100, 1) AS avg_discount_pct
FROM orders_clean
GROUP BY "Sub-Category"
ORDER BY total_profit;

-- 2c. Discount problem or product problem? Split each sub-category into
--     heavy-discount lines (over 20%) and the rest.
SELECT "Sub-Category",
  ROUND(100.0 * SUM(Profit) / SUM(Sales), 1) AS margin_pct,
  ROUND(100.0 * SUM(CASE WHEN Discount > 0.2 THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_lines_over_20,
  ROUND(SUM(CASE WHEN Discount > 0.2  THEN Profit ELSE 0 END), 2) AS profit_heavy_discount,
  ROUND(SUM(CASE WHEN Discount <= 0.2 THEN Profit ELSE 0 END), 2) AS profit_other_lines
FROM orders_clean
GROUP BY "Sub-Category"
ORDER BY margin_pct;


-- =====================================================================
-- Q3: GEOGRAPHY
-- =====================================================================

-- 3a. By region
SELECT Region,
       ROUND(SUM(Sales), 2)  AS total_sales,
       ROUND(SUM(Profit), 2) AS total_profit,
       ROUND(100.0 * SUM(Profit) / SUM(Sales), 1) AS margin_pct
FROM orders_clean
GROUP BY Region
ORDER BY total_sales DESC;

-- 3b. Top 10 cities by sales
SELECT City, State,
       ROUND(SUM(Sales), 2)  AS total_sales,
       ROUND(SUM(Profit), 2) AS total_profit,
       ROUND(100.0 * SUM(Profit) / SUM(Sales), 1) AS margin_pct
FROM orders_clean
GROUP BY City, State
ORDER BY total_sales DESC
LIMIT 10;

-- 3c. Bottom 10 cities by profit
SELECT City, State,
       ROUND(SUM(Sales), 2)  AS total_sales,
       ROUND(SUM(Profit), 2) AS total_profit,
       ROUND(100.0 * SUM(Profit) / SUM(Sales), 1) AS margin_pct
FROM orders_clean
GROUP BY City, State
ORDER BY total_profit
LIMIT 10;

-- 3d. Bottom 10 states by profit, with share of heavy-discount lines
SELECT State, Region,
       ROUND(SUM(Sales), 2)  AS total_sales,
       ROUND(SUM(Profit), 2) AS total_profit,
       ROUND(100.0 * SUM(Profit) / SUM(Sales), 1) AS margin_pct,
       ROUND(100.0 * SUM(CASE WHEN Discount > 0.2 THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_lines_over_20
FROM orders_clean
GROUP BY State, Region
ORDER BY total_profit
LIMIT 10;


-- =====================================================================
-- Q4: TIME
-- =====================================================================

-- 4a. By year
SELECT strftime('%Y', order_date_clean) AS year,
       ROUND(SUM(Sales), 2)  AS total_sales,
       ROUND(SUM(Profit), 2) AS total_profit,
       ROUND(100.0 * SUM(Profit) / SUM(Sales), 1) AS margin_pct
FROM orders_clean
GROUP BY year
ORDER BY year;

-- 4b. Monthly sales, one column per year
SELECT strftime('%m', order_date_clean) AS month,
  ROUND(SUM(CASE WHEN strftime('%Y', order_date_clean) = '2014' THEN Sales END), 0) AS y2014,
  ROUND(SUM(CASE WHEN strftime('%Y', order_date_clean) = '2015' THEN Sales END), 0) AS y2015,
  ROUND(SUM(CASE WHEN strftime('%Y', order_date_clean) = '2016' THEN Sales END), 0) AS y2016,
  ROUND(SUM(CASE WHEN strftime('%Y', order_date_clean) = '2017' THEN Sales END), 0) AS y2017,
  ROUND(SUM(Sales), 0) AS all_years
FROM orders_clean
GROUP BY month
ORDER BY month;

-- 4c. Orders per month (monthly counts add up to 5,009)
SELECT strftime('%m', order_date_clean) AS month,
       COUNT(DISTINCT "Order ID") AS orders
FROM orders_clean
GROUP BY month
ORDER BY month;

SELECT COUNT(DISTINCT "Order ID") FROM orders_clean;

-- 4d. Did heavy discounting change by year? (flat at about 14%)
SELECT strftime('%Y', order_date_clean) AS year,
       ROUND(100.0 * SUM(CASE WHEN Discount > 0.2 THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_lines_over_20,
       ROUND(AVG(Discount) * 100, 1) AS avg_discount_pct
FROM orders_clean
GROUP BY year
ORDER BY year;


-- =====================================================================
-- Q5: CUSTOMER SEGMENTS
-- =====================================================================

SELECT Segment,
       COUNT(DISTINCT "Customer ID") AS customers,
       COUNT(*) AS order_lines,
       ROUND(SUM(Sales), 2)  AS total_sales,
       ROUND(SUM(Profit), 2) AS total_profit,
       ROUND(100.0 * SUM(Profit) / SUM(Sales), 1) AS margin_pct,
       ROUND(SUM(Sales) / COUNT(DISTINCT "Customer ID"), 2) AS sales_per_customer
FROM orders_clean
GROUP BY Segment
ORDER BY total_profit DESC;
