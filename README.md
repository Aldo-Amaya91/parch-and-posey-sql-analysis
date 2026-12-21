# Parch & Posey — SQL Retail Analysis

SQL analysis of a paper distributor's sales database: 6,912 orders, 351 accounts,
50 sales representatives across 4 regions, and 9,073 web events spanning
December 2013 to January 2017.

Fifteen business questions answered with exploratory aggregation, multi-table
joins, CTEs and subqueries, and window functions (PostgreSQL).

## Entity Relationship Diagram

![ERD](images/erd.png)

## Sales by region

| Region | Orders | Total sales | Avg order value |
|---|---:|---:|---:|
| Northeast | 2,357 | $7,744,405.36 | $3,285.70 |
| Southeast | 2,024 | $6,458,497.00 | $3,190.96 |
| West | 1,634 | $5,925,122.96 | $3,626.15 |
| Midwest | 897 | $3,013,486.51 | $3,359.52 |

Company total: $23,141,511.83 across 6,912 orders, averaging $3,348.02 per order.

The two regions with the highest total sales are also the two with the lowest
average order value.

## Key findings

- **Northeast leads total sales but posts the second-lowest average order
  value.** The region wins on order volume, not order size: 2,357 orders
  against West's 1,634, but each worth about $340 less.
- **Standard paper generates the highest revenue ($9,672,346.54) at the lowest
  unit price ($4.99).** Poster commands the highest unit price ($8.12) with the
  lowest revenue — standard dominates by volume, not by value. The database
  holds no cost data, so profitability cannot be derived, only revenue.
- **Account averages are sensitive to outliers.** Pacific Life ranks first by
  average order value ($19,639.94 across 13 orders), but a single $232,207.07
  purchase accounts for roughly 91% of its total.
- **Web channel figures cannot be attributed to individual sales.** `web_events`
  holds no key linking an event to an order, so joining through accounts repeats
  order quantities across every event of that account. All 351 accounts register
  direct-channel activity, meaning the channel covers 100% of accounts by
  construction rather than by commercial performance.

## Recommendation

Investigate why Northeast generates the highest sales volume with a
below-average order value.

Order size explains most of the gap: at West's average of 568 units per order,
Northeast's revenue per order would rise to about $3,573, closing roughly 84% of
the $340 difference. The remainder comes from paper mix, with Northeast skewing
slightly more toward standard — the cheapest type — at 41.7% of regional revenue
against West's 39.0%. Pricing is not a factor: every order uses the same unit
price for each paper type ($4.99 standard, $7.49 gloss, $8.12 poster).

The open question is therefore commercial rather than mechanical — whether
Northeast's smaller orders reflect a different customer mix, a different sales
approach, or market conditions. The database holds no cost data, so none of this
can be framed as a margin question until cost figures are available.

## Repository structure

| Path | Contents |
|---|---|
| `queries/analysis.sql` | All 15 queries, annotated with questions and answers |
| `queries/northeast_order_value.sql` | Supporting query for the recommendation |
| `queries/moving_average_calendar.sql` | Calendar-complete version of the Q15 moving average |
| `docs/` | Full write-up, data dictionary and ERD (Word and PDF) |
| `images/` | ERD diagram |
| `data/` | Source dataset |

## Techniques used

`GROUP BY` aggregation · `UNION ALL` · multi-table joins · CTEs · correlated
subqueries · `CASE` expressions · window functions (`PARTITION BY`, running
totals, moving averages with frame clauses)

## Running the queries

Recreate the database locally (PostgreSQL):

    createdb parch_and_posey
    psql -d parch_and_posey -f data/parch_and_posey.sql

Then run the statements in `queries/analysis.sql`. The other two files in
`queries/` hold supporting analysis: the evidence behind the recommendation and
a calendar-complete version of the Q15 moving average.

## Author

Aldo Amaya

## Note on the dataset

Parch & Posey is a fictional company. The dataset is used in Udacity's
*SQL for Data Analysis* course.
