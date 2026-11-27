# Data Quality Rules

This document summarises the rules visible in the `pipelines/02_silver/` and `pipelines/03_gold/` Python files.

## Cleaning (silver_orders_cleaned)

- Trim and collapse internal whitespace on all text fields.
- `INITCAP()` on customer name, city, product name, category and order status.
- `UPPER()` on payment mode.

## Typing (silver_orders_typed)

- Convert blank strings to NULL on all source columns.
- Parse `order_date` with `try_to_timestamp()` for `dd/MM/yyyy` and `yyyy-MM-dd`, coalesced and cast to DATE.
- Cast `quantity` to INT with `try_cast()`.
- Cast `unit_price` to DECIMAL(12,2) with `try_cast()`.
- Derive `order_amount` as `quantity * unit_price` (DECIMAL(18,2)).

## Gold rules

- `gold_delivered_orders` keeps only `order_status = 'Delivered'` rows.
- Every gold view computes total revenue as `SUM(quantity * unit_price)` in INR.
- Every gold view ranks members with `DENSE_RANK()` on total revenue, descending.

## Known data caveats

| Condition | Treatment |
|---|---|
| Unparseable `order_date` strings (~1.2%) | Cast to NULL date; excluded from date-based buckets |
| NULL `payment_mode` (7 orders) | Aggregated into the NULL payment group |
| NULL `city` (1 order) | Aggregated into the NULL city group |
| No `Pending` status in source | Lifecycle reporting uses the five actual statuses only |
| `gold_delivered_orders` columns remain string-typed | Downstream consumers cast explicitly; the dashboard applies `try_cast` / `try_to_timestamp` with an additional `MM/dd/yyyy` format |

## Review points

The Silver date parser handles two source formats; a small share of dates match neither and become NULL. Downstream date-based analysis should decide explicitly whether to exclude or label these rows. The `quantity` and `unit_price` casts use `try_cast`, so malformed numeric strings also become NULL rather than failing the pipeline.
