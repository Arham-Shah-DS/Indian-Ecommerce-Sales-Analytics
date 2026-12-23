-- Query 1: Monthly Revenue & Order Trend
SELECT
    TO_CHAR(order_date, 'YYYY-MM') AS order_month,
    COUNT(order_id) AS total_orders,
    ROUND(SUM(final_amount)::numeric, 2) AS total_revenue,
    ROUND(AVG(final_amount)::numeric, 2) AS avg_order_value
FROM ecommerce_analytics.orders
WHERE order_status != 'Failed'
GROUP BY TO_CHAR(order_date, 'YYYY-MM')
ORDER BY order_month;

-- Query 2: Year-over-Year Revenue Growth
WITH yearly_rev AS (
    SELECT
        EXTRACT(YEAR FROM order_date) AS order_year,
        ROUND(SUM(final_amount)::numeric, 2) AS total_revenue
    FROM ecommerce_analytics.orders
    WHERE order_status != 'Failed'
    GROUP BY EXTRACT(YEAR FROM order_date)
)
SELECT
    order_year,
    total_revenue,
    LAG(total_revenue) OVER (ORDER BY order_year) AS prev_year_revenue,
    ROUND(((total_revenue - LAG(total_revenue) OVER (ORDER BY order_year)) / LAG(total_revenue)
OVER (ORDER BY order_year) * 100)::numeric, 2) AS yoy_growth_pct
FROM yearly_rev
ORDER BY order_year;

-- Query 3: Year-to-Date Cumulative Revenue
WITH monthly_rev AS (
     SELECT
         EXTRACT(YEAR FROM order_date) AS order_year,
         EXTRACT(MONTH FROM order_date) AS order_month_num,
         TO_CHAR(order_date, 'YYYY-MM') AS year_month,
         SUM(final_amount) AS monthly_revenue
     FROM ecommerce_analytics.orders
     WHERE order_status != 'Failed'
     GROUP BY EXTRACT(YEAR FROM order_date), EXTRACT(MONTH FROM order_date), TO_CHAR(order_date,
'YYYY-MM')
)
SELECT
     m1.order_year,
     m1.year_month,
     ROUND(m1.monthly_revenue::numeric, 2) AS monthly_revenue,
     ROUND(SUM(m2.monthly_revenue)::numeric, 2) AS ytd_cumulative_revenue
FROM monthly_rev m1
JOIN monthly_rev m2
     ON m1.order_year = m2.order_year
    AND m2.order_month_num <= m1.order_month_num
GROUP BY m1.order_year, m1.year_month, m1.monthly_revenue, m1.order_month_num
ORDER BY m1.year_month;

-- Query 4: Orders & Revenue by Day of Week
SELECT
    TRIM(TO_CHAR(order_date, 'Day')) AS day_of_week,
    EXTRACT(DOW FROM order_date) AS day_number,
    COUNT(order_id) AS total_orders,
    ROUND(SUM(final_amount)::numeric, 2) AS total_revenue,
    ROUND(AVG(final_amount)::numeric, 2) AS avg_order_value
FROM ecommerce_analytics.orders
WHERE order_status != 'Failed'
GROUP BY TRIM(TO_CHAR(order_date, 'Day')), EXTRACT(DOW FROM order_date)
ORDER BY day_number;

-- Query 5: Top 3 Revenue Months per Year
WITH monthly_sales AS (
    SELECT
        EXTRACT(YEAR FROM order_date) AS order_year,
        TRIM(TO_CHAR(order_date, 'Month')) AS month_name,
        ROUND(SUM(final_amount)::numeric, 2) AS total_revenue,
        DENSE_RANK() OVER (PARTITION BY EXTRACT(YEAR FROM order_date) ORDER BY
SUM(final_amount) DESC) AS rank_in_year
    FROM ecommerce_analytics.orders
    WHERE order_status != 'Failed'
    GROUP BY EXTRACT(YEAR FROM order_date), TRIM(TO_CHAR(order_date, 'Month'))
)
SELECT
    order_year,
    rank_in_year,
    month_name,
    total_revenue
FROM monthly_sales
WHERE rank_in_year <= 3
ORDER BY order_year, rank_in_year;

-- Query 6: Top 10 States by Revenue
SELECT
    delivery_state AS state,
    COUNT(order_id) AS total_orders,
    ROUND(SUM(final_amount)::numeric, 2) AS total_revenue,
    ROUND(AVG(final_amount)::numeric, 2) AS avg_order_value
FROM ecommerce_analytics.orders
WHERE order_status != 'Failed'
GROUP BY delivery_state
ORDER BY total_revenue DESC
LIMIT 10;

-- Query 7: Profit & Margin by Category
SELECT
    p.category,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    SUM(oi.quantity) AS units_sold,
    ROUND(SUM(oi.item_revenue)::numeric, 2) AS total_revenue,
    ROUND(SUM(oi.item_cost)::numeric, 2) AS total_cost,
    ROUND(SUM(oi.profit)::numeric, 2) AS total_profit,
    ROUND((SUM(oi.profit) / NULLIF(SUM(oi.item_revenue), 0) * 100)::numeric, 2) AS
profit_margin_pct
FROM ecommerce_analytics.order_items oi
JOIN ecommerce_analytics.products p ON oi.product_id = p.product_id
JOIN ecommerce_analytics.orders o ON oi.order_id = o.order_id
WHERE o.order_status != 'Failed'
GROUP BY p.category
ORDER BY total_profit DESC;

-- Query 8: Product Rating vs. Sales Performance
SELECT
    CASE
        WHEN p.rating_average >= 4.5 THEN '4.5 - 5.0 (Excellent)'
        WHEN p.rating_average >= 4.0 THEN '4.0 - 4.4 (Good)'
        WHEN p.rating_average >= 3.0 THEN '3.0 - 3.9 (Average)'
        WHEN p.rating_average >= 2.0 THEN '2.0 - 2.9 (Below Avg)'
        WHEN p.rating_average IS NOT NULL THEN '1.0 - 1.9 (Poor)'
        ELSE 'Unrated'
    END AS rating_tier,
    COUNT(DISTINCT p.product_id) AS total_products,
    SUM(oi.quantity) AS total_units_sold,
    ROUND(SUM(oi.item_revenue)::numeric, 2) AS total_revenue,
    ROUND(AVG(oi.quantity)::numeric, 2) AS avg_units_per_order,
    ROUND(SUM(oi.profit)::numeric, 2) AS total_profit
FROM ecommerce_analytics.products p
JOIN ecommerce_analytics.order_items oi ON p.product_id = oi.product_id
GROUP BY rating_tier
ORDER BY total_revenue DESC;

-- Query 9: Top 3 Products per Category
WITH product_sales AS (
    SELECT
        p.category,
        p.product_id,
        p.product_name,
        SUM(oi.quantity) AS total_units_sold,
        ROUND(SUM(oi.item_revenue)::numeric, 2) AS total_revenue,
        DENSE_RANK() OVER (PARTITION BY p.category ORDER BY SUM(oi.item_revenue) DESC) AS
rank_in_category
    FROM ecommerce_analytics.order_items oi
    JOIN ecommerce_analytics.products p ON oi.product_id = p.product_id
    GROUP BY p.category, p.product_id, p.product_name
)
SELECT
    category,
    rank_in_category,
    product_id,
    product_name,
    total_units_sold,
    total_revenue
FROM product_sales
WHERE rank_in_category <= 3
ORDER BY category, rank_in_category;

-- Query 10: Discount Impact on Volume & Profit
SELECT
    CASE
        WHEN discount_percentage = 0 THEN '0% (No Discount)'
        WHEN discount_percentage <= 10 THEN '1% - 10%'
        WHEN discount_percentage <= 20 THEN '11% - 20%'
        WHEN discount_percentage <= 30 THEN '21% - 30%'
        ELSE '> 30% Deep Discount'
    END AS discount_bracket,
    COUNT(order_item_id) AS total_order_items,
    SUM(quantity) AS total_units_sold,
    ROUND(SUM(item_revenue)::numeric, 2) AS total_revenue,
    ROUND(SUM(profit)::numeric, 2) AS total_profit,
    ROUND((SUM(profit) / NULLIF(SUM(item_revenue), 0) * 100)::numeric, 2) AS profit_margin_pct
FROM ecommerce_analytics.order_items
GROUP BY discount_bracket
ORDER BY total_units_sold DESC;

-- Query 11: Frequently Bought Together Products
SELECT
     oi1.product_id AS product_a_id,
     p1.product_name AS product_a_name,
     oi2.product_id AS product_b_id,
     p2.product_name AS product_b_name,
     COUNT(*) AS times_bought_together
FROM ecommerce_analytics.order_items oi1
JOIN ecommerce_analytics.order_items oi2
     ON oi1.order_id = oi2.order_id
    AND oi1.product_id < oi2.product_id
JOIN ecommerce_analytics.products p1 ON oi1.product_id = p1.product_id
JOIN ecommerce_analytics.products p2 ON oi2.product_id = p2.product_id
GROUP BY oi1.product_id, p1.product_name, oi2.product_id, p2.product_name
ORDER BY times_bought_together DESC
LIMIT 10;

-- Query 12: RFM Customer Segmentation
WITH customer_rfm AS (
    SELECT
        customer_id,
        MAX(order_date) AS last_order_date,
        ('2025-12-31'::date - MAX(order_date)) AS recency_days,
        COUNT(order_id) AS frequency,
        ROUND(SUM(final_amount)::numeric, 2) AS monetary_value
    FROM ecommerce_analytics.orders
    WHERE order_status != 'Failed'
    GROUP BY customer_id
)
SELECT
    customer_id,
    recency_days,
    frequency,
    monetary_value,
    CASE
        WHEN recency_days <= 90 AND frequency >= 5 THEN 'Champions / VIP'
        WHEN recency_days <= 180 AND frequency >= 3 THEN 'Loyal Customers'
        WHEN recency_days <= 90 AND frequency < 3 THEN 'Recent / Promising'
        WHEN recency_days > 180 AND frequency >= 3 THEN 'At Risk / Need Attention'
        ELSE 'Hibernating / Churned'
    END AS rfm_segment
FROM customer_rfm
ORDER BY monetary_value DESC
LIMIT 10;

-- Query 13: Churn Profile by Acquisition Channel
SELECT
    acquisition_channel,
    COUNT(customer_id) AS total_customers,
    COUNT(CASE WHEN customer_status = 'Active' THEN 1 END) AS active_customers,
    COUNT(CASE WHEN customer_status = 'At Risk' THEN 1 END) AS at_risk_customers,
    COUNT(CASE WHEN customer_status = 'Churned' THEN 1 END) AS churned_customers,
    COUNT(CASE WHEN customer_status = 'Never Purchased' THEN 1 END) AS
never_purchased_customers,
    ROUND((COUNT(CASE WHEN customer_status = 'Churned' THEN 1 END)::numeric /
COUNT(customer_id) * 100), 2) AS churn_rate_pct
FROM ecommerce_analytics.customers
GROUP BY acquisition_channel
ORDER BY churn_rate_pct DESC;

-- Query 14: Payment Method Success Rate & Fees
SELECT
    payment_method,
    COUNT(payment_id) AS total_transactions,
    COUNT(CASE WHEN payment_status = 'Success' THEN 1 END) AS successful_transactions,
    COUNT(CASE WHEN payment_status = 'Failed' THEN 1 END) AS failed_transactions,
    ROUND((COUNT(CASE WHEN payment_status = 'Success' THEN 1 END)::numeric / COUNT(payment_id)
* 100), 2) AS success_rate_pct,
    ROUND(SUM(amount_paid)::numeric, 2) AS total_amount_collected,
    ROUND(SUM(transaction_fee)::numeric, 2) AS total_transaction_fees,
    ROUND(AVG(transaction_fee)::numeric, 2) AS avg_fee_per_tx
FROM ecommerce_analytics.payments
GROUP BY payment_method
ORDER BY total_transactions DESC;

-- Query 15: Delay Rate by Warehouse & Shipping Method
SELECT
    warehouse_city,
    shipping_method,
    COUNT(shipment_id) AS total_shipments,
    COUNT(CASE WHEN delayed_flag = TRUE THEN 1 END) AS delayed_shipments,
    ROUND((COUNT(CASE WHEN delayed_flag = TRUE THEN 1 END)::numeric / COUNT(shipment_id) *
100), 2) AS delay_rate_pct,
    ROUND(AVG(delivery_days)::numeric, 2) AS avg_actual_delivery_days
FROM ecommerce_analytics.shipments
GROUP BY warehouse_city, shipping_method
ORDER BY delay_rate_pct DESC;

-- Query 16: Delivery Promise vs. Actual Performance
SELECT
    shipping_method,
    COUNT(shipment_id) AS total_shipments,
    ROUND(AVG(expected_delivery_date - dispatch_date)::numeric, 2) AS avg_promised_days,
    ROUND(AVG(actual_delivery_date - dispatch_date)::numeric, 2) AS avg_actual_days,
    ROUND(AVG(actual_delivery_date - expected_delivery_date)::numeric, 2) AS
avg_delay_overshoot_days,
    ROUND((COUNT(CASE WHEN actual_delivery_date <= expected_delivery_date THEN 1 END)::numeric
/ COUNT(shipment_id) * 100), 2) AS on_time_delivery_pct
FROM ecommerce_analytics.shipments
WHERE actual_delivery_date IS NOT NULL
GROUP BY shipping_method
ORDER BY on_time_delivery_pct DESC;

-- Query 17: Impact of Delays on Review Ratings
SELECT
    s.delayed_flag,
    CASE WHEN s.delayed_flag = TRUE THEN 'Delayed Delivery' ELSE 'On-Time Delivery' END AS
delivery_timeliness,
    COUNT(cr.review_id) AS total_reviews,
    ROUND(AVG(cr.rating)::numeric, 2) AS avg_star_rating,
    COUNT(CASE WHEN cr.review_sentiment = 'Positive' THEN 1 END) AS positive_reviews,
    COUNT(CASE WHEN cr.review_sentiment = 'Negative' THEN 1 END) AS negative_reviews,
    ROUND((COUNT(CASE WHEN cr.review_sentiment = 'Negative' THEN 1 END)::numeric /
COUNT(cr.review_id) * 100), 2) AS negative_sentiment_pct
FROM ecommerce_analytics.customer_reviews cr
JOIN ecommerce_analytics.shipments s ON cr.order_id = s.order_id
GROUP BY s.delayed_flag
ORDER BY avg_star_rating DESC;

-- Query 18: Return Volume vs. Items Sold by Category
WITH category_sales AS (
    SELECT
        p.category,
        SUM(oi.quantity) AS total_units_sold,
        COUNT(DISTINCT oi.order_id) AS total_orders
    FROM ecommerce_analytics.order_items oi
    JOIN ecommerce_analytics.products p ON oi.product_id = p.product_id
    GROUP BY p.category
),
category_returns AS (
     SELECT
         p.category,
         COUNT(r.return_id) AS total_returns,
         ROUND(SUM(r.refund_amount)::numeric, 2) AS total_refunded
     FROM ecommerce_analytics.returns r
     JOIN ecommerce_analytics.products p ON r.product_id = p.product_id
     GROUP BY p.category
)
SELECT
    cs.category,
    cs.total_units_sold,
    COALESCE(cr.total_returns, 0) AS total_returns,
    ROUND((COALESCE(cr.total_returns, 0)::numeric / cs.total_units_sold * 100), 2) AS
return_rate_pct,
    COALESCE(cr.total_refunded, 0) AS total_refund_amount
FROM category_sales cs
LEFT JOIN category_returns cr ON cs.category = cr.category
ORDER BY return_rate_pct DESC;

-- Query 19: Most Common Return Reason per Category
WITH return_counts AS (
    SELECT
         p.category,
         r.return_reason,
         COUNT(r.return_id) AS reason_count,
         DENSE_RANK() OVER (PARTITION BY p.category ORDER BY COUNT(r.return_id) DESC) AS
rank_num
    FROM ecommerce_analytics.returns r
    JOIN ecommerce_analytics.products p ON r.product_id = p.product_id
    GROUP BY p.category, r.return_reason
)
SELECT
    category,
    return_reason AS most_common_return_reason,
    reason_count
FROM return_counts
WHERE rank_num = 1
ORDER BY reason_count DESC;

-- Query 20: Campaign ROI by Channel & Type
SELECT
    channel,
    campaign_type,
    COUNT(campaign_id) AS total_campaigns,
    ROUND(SUM(campaign_cost)::numeric, 2) AS total_spend,
    ROUND(SUM(revenue_generated)::numeric, 2) AS total_revenue_generated,
    ROUND(AVG(roi)::numeric, 2) AS avg_roi,
    SUM(conversions) AS total_conversions
FROM ecommerce_analytics.marketing_campaigns
GROUP BY channel, campaign_type
ORDER BY avg_roi DESC;

-- Query 21: Coupon Effectiveness
SELECT
    COALESCE(coupon_code, 'No Coupon') AS coupon_code,
    COUNT(order_id) AS times_used,
    ROUND(SUM(subtotal)::numeric, 2) AS total_subtotal,
    ROUND(SUM(final_amount)::numeric, 2) AS total_final_revenue,
    ROUND(AVG(final_amount)::numeric, 2) AS avg_order_value,
    ROUND(AVG(discount_percentage)::numeric, 2) AS avg_discount_pct
FROM ecommerce_analytics.orders
WHERE order_status != 'Failed'
GROUP BY coupon_code
ORDER BY times_used DESC;

-- Query 22: Shipping Method vs. Order Completion Rate
SELECT
    shipping_method,
    COUNT(order_id) AS total_orders,
    COUNT(CASE WHEN order_status = 'Delivered' THEN 1 END) AS delivered_orders,
    COUNT(CASE WHEN order_status = 'Returned' THEN 1 END) AS returned_orders,
    COUNT(CASE WHEN order_status = 'Cancelled' THEN 1 END) AS cancelled_orders,
    COUNT(CASE WHEN order_status = 'Failed' THEN 1 END) AS failed_orders,
    ROUND((COUNT(CASE WHEN order_status = 'Delivered' THEN 1 END)::numeric / COUNT(order_id) *
100), 2) AS completion_rate_pct
FROM ecommerce_analytics.orders
GROUP BY shipping_method
ORDER BY completion_rate_pct DESC;
