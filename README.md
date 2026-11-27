# Ecommerce Sales Lakeflow Medallion Pipeline (Ecommerence_ETL_SDP)

A medallion-architecture ETL pipeline that ingests raw e-commerce order data from a landing volume, cleans and types it in silver, and publishes delivered-sales aggregates in gold. Built with a Lakeflow Spark Declarative Pipeline (ID `956fdaad-1f39-4810-9ebd-ad975b0e8d5a`). Target catalog/schema: `ecommerse_sdp.default`. Pipeline sources: `transformations/`.

## Architecture

```
landing volume  ecommerse_sdp.ecommerse_data.landing
        │  (Auto Loader)
        ▼
bronze_orders_sdp            (streaming table, raw ingestion)
        │
        ▼
silver_orders_cleaned        (cleaning: casts, null/duplicate handling)
        │
        ▼
silver_orders_typed          (typed enrichment, status/date parsing)
        │  filter: status = 'Delivered'
        ▼
gold_delivered_orders        (1,249 delivered orders)
        ├──► gold_city_sales         (9 cities)
        ├──► gold_category_sales     (5 categories)
        ├──► gold_product_sales     (12 products)
        └──► gold_payment_analysis   (6 payment modes)
```

All gold materialized views aggregate `gold_delivered_orders` and compute revenue identically: `SUM(quantity * unit_price)` in INR.

## Verified Table Inventory (2026-11-27)

| Table | Layer | Row count |
| --- | --- | --- |
| bronze_orders_sdp | Bronze | 2,000 |
| silver_orders_cleaned | Silver | 2,000 |
| silver_orders_typed | Silver | 2,000 |
| gold_delivered_orders | Gold | 1,249 |
| gold_city_sales | Gold MV | 9 |
| gold_category_sales | Gold MV | 5 |
| gold_product_sales | Gold MV | 12 |
| gold_payment_analysis | Gold MV | 6 |

## Order Status Distribution (silver_orders_typed)

| Status | Orders | Revenue (INR) |
| --- | --- | --- |
| Delivered | 1,249 | 6,018,398.59 |
| Shipped | 283 | 1,290,464.83 |
| Cancelled | 185 | 741,540.83 |
| Processing | 182 | 819,738.64 |
| Returned | 101 | 491,501.87 |
| **All statuses** | **2,000** | **9,361,644.76** |

## Revenue Reconciliation

Delivered-order revenue of **₹6,018,398.59** reconciles exactly across three independent surfaces:

* `gold_payment_analysis` — SUM(total_revenue) across 6 payment modes
* The AI/BI dashboard's Delivered Sales dataset
* Each gold MV after the 2026-11-27 revenue-bug fix (see below)

Acceptance test: `SELECT ROUND(SUM(total_revenue), 2) FROM <gold MV>` must return `6018398.59` for gold_city_sales, gold_category_sales, gold_product_sales, and gold_payment_analysis.

## Data Quality Notes

* **Unparseable order dates**: ~1.2% of `order_date` strings do not parse; they land in a null month bucket (~₹75K revenue affected).
* **Null dimensions**: 7 orders with null `payment_mode`; 1 order with null `city`.
* **Status values**: only Delivered / Shipped / Returned / Processing / Cancelled — no Pending status exists in the data.
* **String-typed gold columns**: `gold_delivered_orders` columns are strings, so downstream consumers must cast. The dashboard uses `try_to_timestamp` with the formats `dd/MM/yyyy`, `yyyy-MM-dd`, and `MM/dd/yyyy`.
* **Currency**: all revenue figures are INR.

## Bug-Fix History (2026-11-27)

Three gold materialized views had incorrect revenue aggregations. All were fixed to match the reference pattern in `gold_payment_analysis.py` (`SUM(quantity * unit_price)`):

| File | Bug | Fix |
| --- | --- | --- |
| `gold_category_sales.py` | `total_revenue` aggregated `order_id`; `average_order_value` averaged `order_id` | Revenue = `SUM(quantity * unit_price)`; average = revenue / delivered order count |
| `gold_city_sales.py` | `total_revenue` summed `unit_price` only (ignored quantity); average was `AVG(unit_price)` | Same correction as above |
| `gold_product_sales.py` | Revenue commented out; `revenue_rank` ranked by order counts | Restored `total_revenue = SUM(quantity * unit_price)`, added `average_selling_price` = revenue / total units, rank by revenue |

Verified post-fix (pipeline update `8d0abb93-ac6b-40ef-b345-ea347fa39b13`, COMPLETED): each gold MV's total revenue sums to ₹6,018,398.59, matching `gold_payment_analysis` and the dashboard; row counts 9 / 5 / 12; dense revenue ranks 1..N with no ties.

## Validation

* `transformations/Gold_validation_queries.py` — validation queries for the gold layer.
* Post-fix reconciliation check: for each gold MV, `SUM(total_revenue)` = ₹6,018,398.59 and row counts match the inventory table above.

## Dashboard

**E-Commerce Sales Analytics | Gold Layer Dashboard** (dashboard id `01f1e985b99119e3b022ded0b80d77c2`) — 21 widgets, 6 global filters. Its datasets are local metric views with safe casting (not the gold MVs directly), built on top of the pipeline's gold layer.
