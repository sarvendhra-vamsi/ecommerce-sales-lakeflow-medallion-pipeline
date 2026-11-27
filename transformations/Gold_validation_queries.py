city_sales_df = spark.read.table(
    "ecommerse_sdp.default.gold_city_sales"
)
display(city_sales_df.orderBy("revenue_rank"))

category_sales_df = spark.read.table(
    "ecommerse_sdp.default.gold_category_sales"
)
display(category_sales_df.orderBy("revenue_rank"))

product_sales_df = spark.read.table(
    "ecommerse_sdp.default.gold_product_sales"
)
display(product_sales_df.orderBy("revenue_rank"))

payment_df = spark.read.table(
    "ecommerse_sdp.default.gold_payment_analysis"
)
display(payment_df.orderBy("revenue_rank"))
