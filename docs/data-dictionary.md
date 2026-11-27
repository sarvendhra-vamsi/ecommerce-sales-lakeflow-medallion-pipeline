# Data Dictionary

The source dataset is a synthetic e-commerce orders CSV representing fictional order activity for customers in India. It contains 2,000 rows and 11 source columns, loaded from the Unity Catalog Volume `ecommerse_sdp.ecommerse_data.landing`.

| Column | Description |
|---|---|
| `order_id` | Unique identifier for one order |
| `order_date` | Order date; supplied in mixed formats (`dd/MM/yyyy`, `yyyy-MM-dd`) |
| `customer_id` | Customer identifier |
| `customer_name` | Customer name |
| `city` | Customer city |
| `product_name` | Product name |
| `category` | Product category |
| `quantity` | Units ordered |
| `unit_price` | Price per unit in INR |
| `payment_mode` | Payment method (UPI, COD, and other Indian payment modes) |
| `order_status` | Order lifecycle status: `Delivered`, `Shipped`, `Returned`, `Processing`, `Cancelled` |

## Business definitions

- Order revenue: `quantity * unit_price`, in INR.
- Average order value: total revenue divided by delivered order count.
- Average transaction value (payment view): total revenue divided by delivered transaction count.
- Average selling price (product view): total revenue divided by total units sold.
- Revenue rank: `DENSE_RANK()` ordered by total revenue, descending.

The Bronze pipeline also adds `ingestion_timestamp` and `source_file_name` metadata columns, and the Typed Silver table derives `order_amount` as `quantity * unit_price`. These are not part of the 11 source CSV fields.
