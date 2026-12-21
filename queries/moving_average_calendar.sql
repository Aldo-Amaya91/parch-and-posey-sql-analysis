-- =============================================================================
-- SUPPORTING QUERY: SEVEN-DAY MOVING AVERAGE OVER CALENDAR DAYS
-- -----------------------------------------------------------------------------
-- Q15 in analysis.sql follows the project requirement: the frame covers the
-- current daily row plus the six preceding rows. Because that series holds only
-- days that recorded at least one order, the frame can span more than seven
-- calendar days wherever orders are missing.
--
-- The data covers 1,126 calendar days but only 1,060 of them recorded orders,
-- so 66 days are absent from the series. Across those stretches a seven-row
-- frame reaches back as far as ten calendar days, and 309 of the 1,060 values
-- differ from a true calendar average. The widest gap falls on 2016-02-25:
-- 7.14 by rows against 4.29 over the calendar week, because the seven rows
-- reach back to 2016-02-17.
--
-- Three readings of "seven-day moving average" give three different numbers:
--   ROWS                  average of the last seven recorded days
--   RANGE over 7 days     average of the recorded days inside a seven-day window
--   calendar with zeros   average over seven calendar days, absent days as zero
--
-- The query below builds the full calendar with generate_series and counts days
-- without orders as zero, so from the seventh day on every frame covers exactly
-- seven calendar days and divides by seven. It returns 1,126 rows.
-- =============================================================================


-- -----------------------------------------------------------------------------
-- Seven-day moving average over a gap-free calendar
-- -----------------------------------------------------------------------------
WITH calendar AS (
  SELECT generate_series(
             (SELECT MIN(DATE_TRUNC('day', occurred_at)) FROM orders)
             ,(SELECT MAX(DATE_TRUNC('day', occurred_at)) FROM orders)
             ,INTERVAL '1 day'
         ) AS day
), daily_orders AS (
  SELECT
       DATE_TRUNC('day', occurred_at) AS day
       ,COUNT(*) AS num_orders
  FROM orders
  GROUP BY DATE_TRUNC('day', occurred_at)
)
SELECT
     c.day
     ,COALESCE(d.num_orders,0) AS num_orders
     ,ROUND(AVG(COALESCE(d.num_orders,0)) OVER (
          ORDER BY c.day ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
      ),2) AS moving_avg_7d
FROM calendar c
LEFT JOIN daily_orders d ON d.day = c.day
ORDER BY c.day;


-- -----------------------------------------------------------------------------
-- How far the two readings diverge
-- -----------------------------------------------------------------------------
-- Returns the number of days where the row-based and calendar-based averages
-- disagree, and the largest difference between them.
-- -----------------------------------------------------------------------------
WITH calendar AS (
  SELECT generate_series(
             (SELECT MIN(DATE_TRUNC('day', occurred_at)) FROM orders)
             ,(SELECT MAX(DATE_TRUNC('day', occurred_at)) FROM orders)
             ,INTERVAL '1 day'
         ) AS day
), daily_orders AS (
  SELECT
       DATE_TRUNC('day', occurred_at) AS day
       ,COUNT(*) AS num_orders
  FROM orders
  GROUP BY DATE_TRUNC('day', occurred_at)
), by_rows AS (
  SELECT
       day
       ,AVG(num_orders) OVER (ORDER BY day ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS avg_rows
  FROM daily_orders
), by_calendar AS (
  SELECT
       c.day
       ,AVG(COALESCE(d.num_orders,0)) OVER (
            ORDER BY c.day ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        ) AS avg_calendar
  FROM calendar c
  LEFT JOIN daily_orders d ON d.day = c.day
)
SELECT
     COUNT(*) AS days_compared
     ,COUNT(*) FILTER (WHERE ROUND(r.avg_rows,4) <> ROUND(c.avg_calendar,4)) AS days_differing
     ,ROUND(MAX(r.avg_rows - c.avg_calendar),4) AS largest_overstatement
FROM by_rows r
JOIN by_calendar c ON c.day = r.day;
