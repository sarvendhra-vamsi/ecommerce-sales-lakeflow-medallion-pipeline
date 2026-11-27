-- Validation queries for the e-commerce sales pipeline (ecommerse_sdp.default)
-- Suggested checks to run after a pipeline refresh.

-- 1. Layer row counts
-- Bronze, Silver and Typed layers must carry the same number of source rows.
SELECT
    (SELECT COUNT(*) FROM ecommerse_sdp.default.bronze_orders_sdp)        AS bronze_rows,
    (SELECT COUNT(*) FROM ecommerse_sdp.default.silver_orders_cleaned)     AS silver_cleaned_rows,
    (SELECT COUNT(*) FROM ecommerse_sdp.default.silver_orders_typed)        AS silver_typed_rows,
    (SELECT COUNT(*) FROM ecommerse_sdp.default.gold_delivered_orders)     AS gold_delivered_rows;

-- 2. Order status distribution (silver_orders_typed)
SELECT order_status, COUNT(*) AS orders, SUM(order_amount) AS revenue
FROM ecommerse_sdp.default.silver_orders_typed
GROUP BY order_status
ORDER BY orders DESC;

-- 3. Gold views ordered by revenue rank
SELECT * FROM ecommerse_sdp.default.gold_city_sales ORDER BY revenue_rank;

SELECT * FROM ecommerse_sdp.default.gold_category_sales ORDER BY revenue_rank;

SELECT * FROM ecommerse_sdp.default.gold_product_sales ORDER BY revenue_rank;

SELECT * FROM ecommerse_sdp.default.gold_payment_analysis ORDER BY revenue_rank;

-- 4. Revenue reconciliation
-- The sum of total_revenue across rows must be identical for every gold view
-- and equal the delivered-order revenue of the source data.
SELECT
    'gold_city_sales' AS gold_view,
    COUNT(*) AS row_count,
    ROUND(SUM(total_revenue), 2) AS revenue_total
FROM ecommerse_sdp.default.gold_city_sales
UNION ALL
SELECT 'gold_category_sales', COUNT(*), ROUND(SUM(total_revenue), 2)
FROM ecommerse_sdp.default.gold_category_sales
UNION ALL
SELECT 'gold_product_sales', COUNT(*), ROUND(SUM(total_revenue), 2)
FROM ecommerse_sdp.default.gold_product_sales
UNION ALL
SELECT 'gold_payment_analysis', COUNT(*), ROUND(SUM(total_revenue), 2)
FROM ecommerse_sdp.default.gold_payment_analysis;

-- 5. Delivered revenue cross-check against the silver layer
SELECT ROUND(SUM(order_amount), 2) AS delivered_revenue
FROM ecommerse_sdp.default.silver_orders_typed
WHERE order_status = 'Delivered';
