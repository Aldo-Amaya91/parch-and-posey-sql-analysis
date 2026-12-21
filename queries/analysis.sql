-- =============================================================================
-- PARCH & POSEY - SQL RETAIL ANALYSIS
-- -----------------------------------------------------------------------------
-- Database : Parch & Posey (PostgreSQL)
-- Scope    : 6,912 orders | 351 accounts | 50 sales reps | 4 regions
--            9,073 web events | December 2013 - January 2017
-- Author   : Aldo Amaya
-- -----------------------------------------------------------------------------
-- Fifteen business questions grouped in four sections: exploratory analysis,
-- joins, CTEs and subqueries, and window functions. Each query is preceded by
-- the question and its answer.
-- =============================================================================


-- =============================================================================
-- SECTION 1 - EXPLORATORY DATA ANALYSIS
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Q1. How many rows are in each table?
--
-- A. accounts 351 | orders 6,912 | sales_reps 50 | region 4 | web_events 9,073
-- -----------------------------------------------------------------------------
SELECT 'accounts' AS table_name, COUNT(*) AS row_count
FROM accounts
UNION ALL
SELECT 'orders' AS table_name, COUNT(*) AS row_count
FROM orders
UNION ALL
SELECT 'sales_reps' AS table_name, COUNT(*) AS row_count
FROM sales_reps
UNION ALL
SELECT 'region' AS table_name, COUNT(*) AS row_count
FROM region
UNION ALL
SELECT 'web_events' AS table_name, COUNT(*) AS row_count
FROM web_events;


-- -----------------------------------------------------------------------------
-- Q2. What is the date range of orders?
--
-- A. Earliest: 4 December 2013. Latest: 2 January 2017.
-- -----------------------------------------------------------------------------
SELECT
     MIN(occurred_at) AS earliest_date
     ,MAX(occurred_at) AS latest_date
FROM orders;


-- -----------------------------------------------------------------------------
-- Q3. How many of each type of paper has been sold?
--
-- A. Standard 1,938,346 units | Gloss 1,013,773 units | Poster 723,646 units
-- -----------------------------------------------------------------------------
SELECT
      SUM(standard_qty) AS standard_unit_sales
      ,SUM(gloss_qty) AS gloss_unit_sales
      ,SUM(poster_qty) AS poster_unit_sales
FROM orders;


-- -----------------------------------------------------------------------------
-- Q4. How much, in dollars, have each of the paper types sold?
--
-- A. Standard $9,672,346.54 | Gloss $7,593,159.77 | Poster $5,876,005.52
-- -----------------------------------------------------------------------------
SELECT
      ROUND(SUM(standard_amt_usd),2) AS standard_sales
      ,ROUND(SUM(gloss_amt_usd),2) AS gloss_sales
      ,ROUND(SUM(poster_amt_usd),2) AS poster_sales
FROM orders;


-- -----------------------------------------------------------------------------
-- Q5. What is the most profitable paper type?
--
-- A. Standard paper, with the highest revenue at $9,672,346.54. The database
--    holds no cost data, so profitability cannot be derived - only revenue.
--    Standard leads on volume rather than unit value: at $4.99 per unit it is
--    the cheapest of the three, while poster has the highest unit price at
--    $8.12 and the lowest revenue.
-- -----------------------------------------------------------------------------
SELECT paper_type, total_sales
FROM (
      SELECT 'standard' AS paper_type, ROUND(SUM(standard_amt_usd),2) AS total_sales
       FROM orders
       UNION ALL
       SELECT 'gloss' AS paper_type, ROUND(SUM(gloss_amt_usd),2) AS total_sales
       FROM orders
       UNION ALL
       SELECT 'poster' AS paper_type, ROUND(SUM(poster_amt_usd),2) AS total_sales
       FROM orders
) paper_sales
ORDER BY total_sales DESC
LIMIT 1;


-- -----------------------------------------------------------------------------
-- Q6. What are the top five accounts by average total amount?
--
-- A. Pacific Life, Fidelity National Financial, Kohl's, State Farm Insurance
--    Cos and AmerisourceBergen. Pacific Life ranks first with an average of
--    $19,639.94 across only 13 orders, but a single order of $232,207.07
--    accounts for roughly 91% of its total. Excluding that order, the account
--    falls below the company average.
--
--    num_orders is included because a high average can come from one large
--    order rather than consistent purchasing.
-- -----------------------------------------------------------------------------
SELECT
     a.id AS account_id
     ,a.name AS account_name
     ,COUNT(o.id) AS num_orders
     ,ROUND(AVG(o.total_amt_usd),2) AS avg_sales
FROM orders o
JOIN accounts a ON o.account_id = a.id
GROUP BY a.id, a.name
ORDER BY avg_sales DESC
LIMIT 5;


-- -----------------------------------------------------------------------------
-- Q7. What channel do most of the online sales come from?
--
-- A. Direct, with 5,298 of 9,073 events (58.4%). However, all 351 accounts
--    register activity on direct, so the channel does not discriminate between
--    accounts. web_events contains no key linking an event to an order, so
--    this figure measures web traffic, not attributed sales.
--
--    COUNT(DISTINCT account_id) measures channel coverage.
-- -----------------------------------------------------------------------------
SELECT
     channel
     ,COUNT(*) AS num_events
     ,COUNT(DISTINCT account_id) AS num_accounts
FROM web_events
GROUP BY channel
ORDER BY num_events DESC
LIMIT 1;


-- -----------------------------------------------------------------------------
-- Q8. Which region_id has the largest number of sales persons?
--
-- A. Region_id 1, with 21 sales representatives.
-- -----------------------------------------------------------------------------
SELECT
     r.id AS region_id
     ,COUNT(s.id) AS num_reps
FROM region r
JOIN sales_reps s ON r.id = s.region_id
GROUP BY r.id
ORDER BY num_reps DESC
LIMIT 1;


-- =============================================================================
-- SECTION 2 - JOINS
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Q9. Which web events channel had the highest total quantity sold of all
--     three types of paper?
--
-- A. Direct, with 102,408,010 units. The account-level join repeats order
--    quantities across web events, because individual events are not
--    associated with individual orders.
-- -----------------------------------------------------------------------------
SELECT
     w.channel AS channel
     ,SUM(o.total) AS total_paper_qty
FROM orders o
JOIN accounts a ON o.account_id = a.id
JOIN web_events w ON a.id = w.account_id
GROUP BY channel
ORDER BY total_paper_qty DESC
LIMIT 1;


-- -----------------------------------------------------------------------------
-- Q10. Which region, by name, has the highest amount of sales in USD?
--
-- A. Northeast, with $7,744,405.36.
-- -----------------------------------------------------------------------------
SELECT
     r.name AS region_name
     ,ROUND(SUM(o.total_amt_usd),2) AS total_sales
FROM orders o
JOIN accounts a ON o.account_id = a.id
JOIN sales_reps s ON a.sales_rep_id = s.id
JOIN region r ON s.region_id = r.id
GROUP BY region_name
ORDER BY total_sales DESC
LIMIT 1;


-- =============================================================================
-- SECTION 3 - CTEs, SUBQUERIES AND TEMP TABLES
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Q11. Categorize each region's average sales as "Above Average" or
--      "Below Average" based on the average for the company as a whole.
--
-- A. Midwest and West are above average; Southeast and Northeast are below.
--    Midwest clears the threshold by a narrow margin.
--
--    The company average is calculated in the CTE so each region can be
--    compared against it. CROSS JOIN attaches this single value to every
--    region row without duplicating any orders.
-- -----------------------------------------------------------------------------
WITH avg_sales AS (
  SELECT
       ROUND(AVG(o.total_amt_usd),2) AS company_avg
  FROM orders o
  )
 SELECT
      r.name AS region_name
      ,ROUND(AVG(o.total_amt_usd),2) AS region_avg
      ,avg_sales.company_avg
      ,CASE
          WHEN ROUND(AVG(o.total_amt_usd),2) > avg_sales.company_avg THEN 'Above Average'
          ELSE 'Below Average'
       END AS sales_category
  FROM orders o
  JOIN accounts a ON o.account_id = a.id
  JOIN sales_reps s ON a.sales_rep_id = s.id
  JOIN region r ON s.region_id = r.id
  CROSS JOIN avg_sales
  GROUP BY region_name, avg_sales.company_avg
  ORDER BY region_avg DESC;


-- -----------------------------------------------------------------------------
-- Q12. What are the total quantities of each paper type sold for the
--      top region?
--
-- A. Northeast: 646,871 units of standard, 351,679 of gloss and 231,828 of
--    poster.
--
--    region_orders joins the four tables once and is reused below. top_region
--    is a separate CTE because identifying the leading region requires
--    aggregating at a different level than the final output.
-- -----------------------------------------------------------------------------
WITH region_orders AS (
  SELECT
       r.name AS region_name
       ,o.standard_qty
       ,o.gloss_qty
       ,o.poster_qty
       ,o.total_amt_usd
  FROM orders o
  JOIN accounts a ON o.account_id = a.id
  JOIN sales_reps s ON a.sales_rep_id = s.id
  JOIN region r ON s.region_id = r.id
), top_region AS (
  SELECT region_name
  FROM region_orders
  GROUP BY region_name
  ORDER BY SUM(total_amt_usd) DESC
  LIMIT 1
)
SELECT
     ro.region_name
     ,SUM(ro.standard_qty) AS standard_unit_sales
     ,SUM(ro.gloss_qty) AS gloss_unit_sales
     ,SUM(ro.poster_qty) AS poster_unit_sales
FROM region_orders ro
JOIN top_region tr ON ro.region_name = tr.region_name
GROUP BY ro.region_name;


-- =============================================================================
-- SECTION 4 - WINDOW FUNCTIONS
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Q13. What are the average sales in USD by region and sales person?
--      Include region name, sales person's name and account name.
--      First 20 rows.
--
-- A. Averages at three levels in a single row. Among the top 20 accounts by
--    average sales, the highest rep averages depend heavily on one account:
--    Dawna Agnew (West) owes her position to Pacific Life, and Cordell Rieder
--    (Midwest) to Kohl's.
--
--    Window functions are required here: GROUP BY allows only one level of
--    aggregation, so adding account_name would break the region and rep
--    averages. DISTINCT collapses the repeated rows.
-- -----------------------------------------------------------------------------
SELECT DISTINCT
     r.name AS region_name
     ,s.name AS rep_name
     ,a.name AS account_name
     ,ROUND(AVG(o.total_amt_usd) OVER (PARTITION BY r.id),2) AS region_avg
     ,ROUND(AVG(o.total_amt_usd) OVER (PARTITION BY s.id),2) AS sales_rep_avg
     ,ROUND(AVG(o.total_amt_usd) OVER (PARTITION BY a.id),2) AS average_account_sales
FROM orders o
JOIN accounts a ON o.account_id = a.id
JOIN sales_reps s ON a.sales_rep_id = s.id
JOIN region r ON s.region_id = r.id
ORDER BY average_account_sales DESC
LIMIT 20;


-- -----------------------------------------------------------------------------
-- Q14. What is the running total of sales by month? First twenty rows.
--
-- A. The cumulative total grows steadily from $377,331.00 in December 2013 to
--    $7,372,719.28 by July 2015. Note that the twentieth row is not the
--    company total: the series continues to January 2017.
-- -----------------------------------------------------------------------------
WITH monthly_sales AS (
  SELECT
      DATE_TRUNC('month', occurred_at) AS month
      ,SUM(total_amt_usd) AS month_sales
  FROM orders
  GROUP BY DATE_TRUNC('month', occurred_at)
)
SELECT
     TO_CHAR(month, 'FMMonth YYYY') AS month_year
     ,ROUND(month_sales,2) AS month_sales
     ,ROUND(SUM(month_sales) OVER (ORDER BY month),2) AS running_total
FROM monthly_sales
ORDER BY month
LIMIT 20;


-- -----------------------------------------------------------------------------
-- Q15. Create a seven-day moving average of orders.
--
-- A. Seven-day moving average across 1,060 days with recorded orders, between
--    December 2013 and January 2017, in ascending date order.
--
--    The frame covers the current daily row plus the six preceding rows. The
--    first six rows average fewer than seven days because the window has not
--    yet filled.
--
--    The series holds only days that recorded orders, so this frame can span
--    more than seven calendar days. See queries/moving_average_calendar.sql
--    for a calendar-complete version.
-- -----------------------------------------------------------------------------
WITH daily_orders AS (
  SELECT
       DATE_TRUNC('day', occurred_at) AS day
       ,COUNT(*) AS num_orders
  FROM orders
  GROUP BY day
 )
SELECT
      day
      ,num_orders
      ,ROUND(AVG(num_orders) OVER (ORDER BY day ROWS BETWEEN 6 PRECEDING AND CURRENT ROW),2) AS moving_avg
 FROM daily_orders
 ORDER BY day;
