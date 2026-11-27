# E-Commerce Sales Analytics Pipeline

![Databricks](https://img.shields.io/badge/Databricks-FF3621?logo=databricks&logoColor=white)
![Lakeflow](https://img.shields.io/badge/Lakeflow_Spark_Declarative_Pipelines-0B2026)
![Python](https://img.shields.io/badge/Python-3776AB?logo=python&logoColor=white)
![Unity Catalog](https://img.shields.io/badge/Unity_Catalog-1B3139)
![Architecture](https://img.shields.io/badge/Architecture-Medallion-D4A017)

An end-to-end **Medallion Architecture (Bronze → Silver → Gold)** data engineering pipeline built with **Databricks Lakeflow Spark Declarative Pipelines** and Python. It transforms a synthetic e-commerce orders CSV into cleaned and typed data, delivered-order business summaries and payment analytics.

> **Dataset note:** The source dataset is synthetic and represents fictional e-commerce order activity for customers in India. It is intended for learning and demonstration, not real-world sales reporting.

---

## Table of Contents

1. [Business Problem](#business-problem)
2. [Dataset](#dataset)
3. [Architecture](#architecture)
4. [Tech Stack](#tech-stack)
5. [Repository Structure](#repository-structure)
6. [Pipeline Layers](#pipeline-layers)
7. [Gold Tables](#gold-tables)
8. [Data Quality and Business Rules](#data-quality-and-business-rules)
9. [Reconciliation](#reconciliation)
10. [How to Run](#how-to-run)
11. [Dashboard](#dashboard)
12. [Validation Queries](#validation-queries)
13. [Implementation Notes](#implementation-notes)
14. [Screenshots](#screenshots)
15. [What I Learned](#what-i-learned)
16. [Author](#author)

---

## Business Problem

An e-commerce sales team needs consistent reporting on delivered revenue, order volumes, unit sales and performance by city, category, product and payment mode, together with an order-lifecycle view across all statuses.

Raw order exports can contain inconsistent text casing, extra whitespace, mixed date formats, blank values and untyped numerics. If these issues are not handled consistently, reports can misstate revenue or exclude valid orders.

This project implements a repeatable Databricks pipeline that:

- Preserves the source data in Bronze.
- Cleans and standardises order records in Silver.
- Parses mixed date formats and converts data types in a typed Silver table.
- Separates delivered orders into a Gold table for analytics.
- Builds Gold summary views for city, category, product and payment analysis.
- Computes revenue consistently as `quantity × unit_price` (INR) in every Gold view.

## Dataset

The source dataset is a synthetic e-commerce orders CSV containing **2,000 rows and 11 source columns** for customers in India.

**Grain:** one row represents one order.

`order_id` is the unique order key. The file is stored in a Unity Catalog Volume and read with Auto Loader.

### Source fields

| Domain | Columns |
|---|---|
| Order identifiers | `order_id`, `order_date` |
| Customer | `customer_id`, `customer_name`, `city` |
| Product | `product_name`, `category` |
| Transaction | `quantity`, `unit_price`, `payment_mode`, `order_status` |

See [`docs/data-dictionary.md`](docs/data-dictionary.md) for the column descriptions and metric definitions.

## Architecture

```mermaid
flowchart LR
    A["CSV in Unity Catalog Volume"] --> B["BRONZE<br/>bronze_orders_sdp<br/>Streaming Table"]
    B --> C["SILVER<br/>silver_orders_cleaned"]
    C --> D["silver_orders_typed"]
    C --> E["GOLD<br/>gold_delivered_orders<br/>Delivered only"]
    E --> F["gold_city_sales"]
    E --> G["gold_category_sales"]
    E --> H["gold_product_sales"]
    E --> I["gold_payment_analysis"]
```

### Pipeline lineage

The Databricks pipeline graph shows the dataset dependencies between the layers. A lineage screenshot will be added to `docs/images/`.

## Tech Stack

- **Databricks** — data platform and pipeline execution environment
- **Python / PySpark** — pipeline transformation logic
- **Databricks SQL** — validation queries
- **Unity Catalog Volume** — source CSV storage
- **Lakeflow Spark Declarative Pipelines** — declarative pipeline orchestration
- **Medallion Architecture** — Bronze, Silver and Gold data layers
- **Databricks AI/BI Dashboards** — visualisation layer on top of the Gold views

## Repository Structure

```text
ecommerce-sales-lakeflow-medallion-pipeline/
├── README.md
├── LICENSE
├── .gitignore
├── pipelines/
│   ├── 01_bronze/
│   │   └── bronze_orders_sdp.py
│   ├── 02_silver/
│   │   ├── silver_orders_cleaned.py
│   │   └── silver_orders_typed.py
│   └── 03_gold/
│       ├── gold_delivered_orders.py
│       ├── gold_city_sales.py
│       ├── gold_category_sales.py
│       ├── gold_product_sales.py
│       └── gold_payment_analysis.py
├── sql/
│   └── validation_queries.sql
└── docs/
    ├── data-dictionary.md
    └── data-quality.md
```

The Python files in this repository are the pipeline source from the Databricks workspace. The validation queries and supporting documentation are repository documentation; they do not replace the pipeline source.

## Pipeline Layers

### Bronze: Raw Ingestion

[`pipelines/01_bronze/bronze_orders_sdp.py`](pipelines/01_bronze/bronze_orders_sdp.py)

- Creates the streaming table `bronze_orders_sdp`.
- Reads CSV files from the Unity Catalog Volume using Auto Loader (`cloudFiles`).
- Uses `header => true` and `inferColumnTypes => false`, keeping source columns as strings.
- Adds `_metadata.file_path` as `source_file_name`.
- Adds `current_timestamp()` as `ingestion_timestamp`.

### Silver: Cleaning and Typing

[`pipelines/02_silver/silver_orders_cleaned.py`](pipelines/02_silver/silver_orders_cleaned.py)  
[`pipelines/02_silver/silver_orders_typed.py`](pipelines/02_silver/silver_orders_typed.py)

The Silver layer defines two streaming tables:

| Object | Purpose |
|---|---|
| `silver_orders_cleaned` | Trims and collapses whitespace, applies `INITCAP()` to name, city, product, category and status, and `UPPER()` to payment mode |
| `silver_orders_typed` | Converts blank strings to NULL, parses mixed date formats, casts numerics and derives `order_amount` |

Typing logic includes:

- `try_to_timestamp()` with `dd/MM/yyyy` and `yyyy-MM-dd`, coalesced and cast to DATE.
- `try_cast()` to INT for `quantity` and DECIMAL(12,2) for `unit_price`.
- `order_amount` derived as `quantity * unit_price` (DECIMAL(18,2)).

### Gold: Business Analytics

[`pipelines/03_gold/`](pipelines/03_gold/)

`gold_delivered_orders` filters the Silver data to `Delivered` orders, and four materialized views summarise it for reporting. See [Gold Tables](#gold-tables).

## Gold Tables

| View | Grain | What it answers |
|---|---|---|
| `gold_city_sales` | City | How do delivered orders, revenue and average order value compare across cities? |
| `gold_category_sales` | Category | Which categories deliver the most orders, units and revenue, and at what average order value? |
| `gold_product_sales` | Product | Which products generate the most revenue, and at what average selling price? |
| `gold_payment_analysis` | Payment mode | How do payment modes compare by orders, revenue and average transaction value? |

All Gold objects are created in the `ecommerse_sdp.default` schema. Every view computes revenue as `SUM(quantity * unit_price)` (INR) and ranks members with `DENSE_RANK()` on total revenue.

## Data Quality and Business Rules

The pipeline implements the following rules:

| Condition | Treatment |
|---|---|
| Extra spaces / mixed text casing | Trim, collapse whitespace and `INITCAP()` in the cleaned Silver table |
| Blank values | Converted to NULL in the typed Silver table |
| Mixed `order_date` formats | `try_to_timestamp()` for `dd/MM/yyyy` and `yyyy-MM-dd`, coalesced |
| `quantity` / `unit_price` as strings | `try_cast()` to INT / DECIMAL(12,2); malformed values become NULL |
| Missing order amount | Derived as `quantity * unit_price` |
| Non-delivered orders | Excluded from the Gold layer; retained in Silver for lifecycle reporting |

See [`docs/data-quality.md`](docs/data-quality.md) for the full rule summary and known data caveats.

## Reconciliation

Verified counts from the pipeline run of 27 November 2026:

```text
Bronze rows = Silver cleaned rows = Silver typed rows = 2,000
Delivered rows = 1,249
Delivered revenue = 6,018,398.59 INR (equal across all four Gold views)
```

Order status distribution (Silver typed):

| Status | Orders | Revenue (INR) |
|---|---|---|
| Delivered | 1,249 | 6,018,398.59 |
| Shipped | 283 | 1,290,464.83 |
| Cancelled | 185 | 741,540.83 |
| Processing | 182 | 819,738.64 |
| Returned | 101 | 491,501.87 |
| **All statuses** | **2,000** | **9,361,644.76** |

Run the reconciliation queries in [`sql/validation_queries.sql`](sql/validation_queries.sql) to confirm the counts after each refresh.

## How to Run

**Prerequisites:** Databricks workspace, Unity Catalog access, a Volume containing the source CSV, and permission to create or update a Lakeflow Spark Declarative Pipeline.

1. Confirm the catalog and schema: `ecommerse_sdp.default`.
2. Confirm the source file is uploaded to the Volume used in the Bronze source:
   `/Volumes/ecommerse_sdp/ecommerse_data/landing`
3. Create or open the Lakeflow Spark Declarative Pipeline.
4. Add the Python files from `pipelines/` as pipeline source files.
5. Run the pipeline and inspect the dataset graph.
6. Query the Gold outputs and run the validation queries.
7. Build or refresh the dashboard using the Gold views.

> The Volume path is defined in `bronze_orders_sdp.py`. If your workspace uses a different Volume, update `SOURCE_PATH` before running.

## Dashboard

The dashboard is built on the pipeline outputs in one business-facing page:

1. **Executive Overview** — delivered revenue, order and unit KPIs, revenue trend, city / category / product / payment breakdowns, product ranking and the order-lifecycle view across all five statuses.

Six global filters are available: date range, city, category, product, payment mode and order status.

> **Status:** dashboard screenshots are pending and will be added to `docs/images/`.

## Validation Queries

See [`sql/validation_queries.sql`](sql/validation_queries.sql) for suggested checks to run after the pipeline refresh.

## Implementation Notes

This repository documents the Python pipeline exactly as it runs in the Databricks workspace. A few implementation details are worth reviewing before extending the project:

- `gold_delivered_orders` inherits string columns from the cleaned Silver table; the Gold views aggregate revenue with numeric expressions on `quantity` and `unit_price`.
- The typed Silver date parser handles two source formats; approximately 1.2% of `order_date` values match neither and are stored as NULL.
- A small number of rows have NULL `payment_mode` (7) or NULL `city` (1); they aggregate into NULL groups in the corresponding Gold view.
- The source data contains no `Pending` status; lifecycle reporting uses the five actual statuses.
- Gold rankings use `DENSE_RANK()`, so tied revenue values share the same rank.

These notes are observations about the implementation, not claims about the pipeline run.

## Screenshots

Pipeline lineage and dashboard screenshots: *pending, to be added to `docs/images/`.*

## What I Learned

- Structuring an end-to-end pipeline with Bronze, Silver and Gold layers.
- Ingesting files from Unity Catalog Volumes with Auto Loader.
- Building Lakeflow Spark Declarative Pipelines with Python (`@dp.table`, `@dp.materialized_view`).
- Applying safe casting (`try_cast`, `try_to_timestamp`) for mixed-format source data.
- Deriving consistent business metrics (revenue, average order value, revenue ranking) across Gold views.
- Reconciling layer counts and revenue totals across the pipeline.
- Building an AI/BI dashboard on top of Gold views with global filters.

## Author

**Bodigadla Sarvendhra Vamsi**  
Aspiring Data Engineer | Data Analytics background

- LinkedIn: [vamsi-bodigadla-717330244](https://www.linkedin.com/in/vamsi-bodigadla-717330244)
- GitHub: [sarvendhra-vamsi](https://github.com/sarvendhra-vamsi)

Licensed under the [MIT License](LICENSE).
