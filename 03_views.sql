CREATE OR REPLACE VIEW ecommerce_analytics.v_monthly_revenue_trend AS
SELECT
    TO_CHAR(order_date, 'YYYY-MM') AS order_month,
    COUNT(order_id) AS total_orders,
    ROUND(SUM(final_amount)::numeric, 2) AS total_revenue,
    ROUND(AVG(final_amount)::numeric, 2) AS avg_order_value
FROM ecommerce_analytics.orders
WHERE order_status != 'Failed'
GROUP BY TO_CHAR(order_date, 'YYYY-MM')
ORDER BY order_month;

CREATE OR REPLACE VIEW ecommerce_analytics.v_category_profitability AS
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

CREATE OR REPLACE VIEW ecommerce_analytics.v_customer_rfm_segments AS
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
FROM customer_rfm;

CREATE OR REPLACE VIEW ecommerce_analytics.v_payment_gateway_performance AS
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

CREATE OR REPLACE VIEW ecommerce_analytics.v_shipment_fulfillment_sla AS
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

CREATE OR REPLACE VIEW ecommerce_analytics.v_category_return_rates AS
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

CREATE OR REPLACE VIEW ecommerce_analytics.v_campaign_marketing_roi AS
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
