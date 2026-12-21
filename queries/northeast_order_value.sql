-- =============================================================================
-- SUPPORTING QUERY FOR THE README RECOMMENDATION
-- -----------------------------------------------------------------------------
-- Question: why is Northeast's average order value below West's?
--
-- A. Order size explains about 84% of the $340 gap. Northeast orders average
--    522 units against 568 in West; at West's order size a Northeast order
--    would be worth about $3,573. The remainder comes from paper mix: standard
--    paper, the cheapest type, is 41.7% of Northeast revenue against 39.0% in
--    West. Unit prices are identical in every order ($4.99 standard, $7.49
--    gloss, $8.12 poster).
-- =============================================================================


-- -----------------------------------------------------------------------------
-- Order value, order size, revenue per unit and standard paper share by region
-- -----------------------------------------------------------------------------
WITH region_orders AS (
  SELECT
       r.name AS region
       ,o.*
  FROM orders o
  JOIN accounts a ON a.id = o.account_id
  JOIN sales_reps s ON s.id = a.sales_rep_id
  JOIN region r ON r.id = s.region_id
)
SELECT
     region
     ,COUNT(*) AS orders
     ,ROUND(AVG(total_amt_usd),2) AS avg_order_value
     ,ROUND(AVG(total),1) AS avg_units_per_order
     ,ROUND(SUM(total_amt_usd) / SUM(total),4) AS revenue_per_unit
     ,ROUND(100 * SUM(standard_amt_usd) / SUM(total_amt_usd),1) AS standard_share_pct
FROM region_orders
GROUP BY region
ORDER BY avg_order_value DESC;


-- -----------------------------------------------------------------------------
-- Unit prices: one price per paper type across all orders
-- -----------------------------------------------------------------------------
-- Returns 1, 1 and 1. ROUND to cents keeps floating-point noise from looking
-- like a second price; NULLIF avoids dividing by zero on orders that do not
-- include that paper type.
-- -----------------------------------------------------------------------------
SELECT
     COUNT(DISTINCT ROUND(standard_amt_usd / NULLIF(standard_qty,0),2)) AS standard_prices
     ,COUNT(DISTINCT ROUND(gloss_amt_usd / NULLIF(gloss_qty,0),2)) AS gloss_prices
     ,COUNT(DISTINCT ROUND(poster_amt_usd / NULLIF(poster_qty,0),2)) AS poster_prices
FROM orders;
