CREATE SCHEMA IF NOT EXISTS ecommerce_analytics;

SET search_path TO ecommerce_analytics, public;

DROP TABLE IF EXISTS customer_reviews;

DROP TABLE IF EXISTS returns;

DROP TABLE IF EXISTS shipments;

DROP TABLE IF EXISTS payments;

DROP TABLE IF EXISTS order_items;

DROP TABLE IF EXISTS orders;

DROP TABLE IF EXISTS marketing_campaigns;

DROP TABLE IF EXISTS products;

DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
     customer_id VARCHAR(20) PRIMARY KEY,
     customer_signup_date DATE NOT NULL,
     gender VARCHAR(20) NOT NULL,
     age INT CHECK (age BETWEEN 0 AND 120),
     age_group VARCHAR(20) NOT NULL,
     state VARCHAR(50) NOT NULL,
     city VARCHAR(50) NOT NULL,
     pincode_prefix INT NOT NULL,
     customer_segment VARCHAR(30) NOT NULL,
     preferred_device VARCHAR(30),
     preferred_payment_method VARCHAR(30) NOT NULL,
     acquisition_channel VARCHAR(50) NOT NULL,
     total_orders INT NOT NULL DEFAULT 0
       CHECK (total_orders >= 0),
     total_spend DECIMAL(12,2) NOT NULL DEFAULT 0
       CHECK (total_spend >= 0),
     last_order_date DATE NULL,
     average_order_value DECIMAL(12,2) NOT NULL DEFAULT 0
       CHECK (average_order_value >= 0),
     customer_status VARCHAR(20) NOT NULL,
     loyalty_tier VARCHAR(20) NOT NULL
);

CREATE TABLE products (
     product_id VARCHAR(20) PRIMARY KEY,
     product_name VARCHAR(200) NOT NULL,
     category VARCHAR(50) NOT NULL,
     subcategory VARCHAR(50) NOT NULL,
     brand VARCHAR(100) NOT NULL,
     price DECIMAL(10,2) NOT NULL CHECK (price >= 0),
     cost_price DECIMAL(10,2) NOT NULL CHECK (cost_price >= 0),
     discount_range VARCHAR(20) NOT NULL,
     rating_average DECIMAL(3,2) NULL
       CHECK (rating_average BETWEEN 1 AND 5),
     rating_count INT NOT NULL DEFAULT 0
       CHECK (rating_count >= 0),
     stock_quantity INT NOT NULL CHECK (stock_quantity >= 0),
     product_launch_date DATE NOT NULL,
     product_type VARCHAR(50) NOT NULL,
     return_rate_baseline DECIMAL(5,4) NOT NULL
       CHECK (return_rate_baseline BETWEEN 0 AND 1)
);

CREATE TABLE marketing_campaigns (
     campaign_id VARCHAR(20) PRIMARY KEY,
     campaign_name VARCHAR(150) NOT NULL,
     channel VARCHAR(50) NOT NULL,
     campaign_start_date DATE NOT NULL,
     campaign_end_date DATE NOT NULL,
     campaign_type VARCHAR(50) NOT NULL,
     target_segment VARCHAR(50) NOT NULL,
     discount_percentage DECIMAL(5,2) NOT NULL
       CHECK (discount_percentage BETWEEN 0 AND 100),
     conversions INT NOT NULL CHECK (conversions >= 0),
     revenue_generated DECIMAL(14,2) NOT NULL
       CHECK (revenue_generated >= 0),
     impressions BIGINT NOT NULL CHECK (impressions >= 0),
     clicks INT NOT NULL CHECK (clicks >= 0),
     campaign_cost DECIMAL(12,2) NOT NULL
       CHECK (campaign_cost >= 0),
     roi DECIMAL(10,4) NOT NULL,
     CONSTRAINT chk_campaign_dates
       CHECK (campaign_end_date >= campaign_start_date)
);

CREATE TABLE orders (
     order_id VARCHAR(20) PRIMARY KEY,
     customer_id VARCHAR(20) NOT NULL,
     campaign_id VARCHAR(20) NULL,
     order_date DATE NOT NULL,
     order_time TIME NOT NULL,
     order_status VARCHAR(30) NOT NULL,
     shipping_method VARCHAR(30) NOT NULL,
     delivery_city VARCHAR(50) NOT NULL,
     delivery_state VARCHAR(50) NOT NULL,
     coupon_code VARCHAR(30) NULL,
     discount_percentage DECIMAL(5,2) NOT NULL DEFAULT 0
       CHECK (discount_percentage BETWEEN 0 AND 100),
     marketing_channel VARCHAR(50) NOT NULL,
     subtotal DECIMAL(12,2) NOT NULL CHECK (subtotal >= 0),
     shipping_fee DECIMAL(10,2) NOT NULL CHECK (shipping_fee >= 0),
     tax_amount DECIMAL(10,2) NOT NULL CHECK (tax_amount >= 0),
     final_amount DECIMAL(12,2) NOT NULL CHECK (final_amount >= 0),
     CONSTRAINT fk_orders_customer
       FOREIGN KEY (customer_id)
       REFERENCES customers(customer_id)
       ON DELETE RESTRICT ON UPDATE CASCADE,
     CONSTRAINT fk_orders_campaign
       FOREIGN KEY (campaign_id)
       REFERENCES marketing_campaigns(campaign_id)
       ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE TABLE order_items (
     order_item_id VARCHAR(20) PRIMARY KEY,
     order_id VARCHAR(20) NOT NULL,
     product_id VARCHAR(20) NOT NULL,
     quantity INT NOT NULL CHECK (quantity > 0),
     unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
     discount_percentage DECIMAL(5,2) NOT NULL DEFAULT 0
       CHECK (discount_percentage BETWEEN 0 AND 100),
     item_revenue DECIMAL(12,2) NOT NULL CHECK (item_revenue >= 0),
     item_cost DECIMAL(12,2) NOT NULL CHECK (item_cost >= 0),
     profit DECIMAL(12,2) NOT NULL,
     CONSTRAINT fk_items_order
       FOREIGN KEY (order_id)
       REFERENCES orders(order_id)
       ON DELETE CASCADE ON UPDATE CASCADE,
     CONSTRAINT fk_items_product
       FOREIGN KEY (product_id)
       REFERENCES products(product_id)
       ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE payments (
     payment_id VARCHAR(20) PRIMARY KEY,
     order_id VARCHAR(20) NOT NULL UNIQUE,
     payment_date DATE NOT NULL,
     payment_method VARCHAR(30) NOT NULL,
     payment_status VARCHAR(30) NOT NULL,
     amount_paid DECIMAL(12,2) NOT NULL CHECK (amount_paid >= 0),
     transaction_fee DECIMAL(10,2) NOT NULL DEFAULT 0
       CHECK (transaction_fee >= 0),
     refund_amount DECIMAL(12,2) NOT NULL DEFAULT 0
       CHECK (refund_amount >= 0),
     CONSTRAINT fk_payments_order
       FOREIGN KEY (order_id)
       REFERENCES orders(order_id)
       ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE shipments (
     shipment_id VARCHAR(20) PRIMARY KEY,
     order_id VARCHAR(20) NOT NULL UNIQUE,
     warehouse_city VARCHAR(50) NOT NULL,
     delivery_city VARCHAR(50) NOT NULL,
     shipping_method VARCHAR(30) NOT NULL,
     dispatch_date DATE NOT NULL,
     expected_delivery_date DATE NOT NULL,
     actual_delivery_date DATE NULL,
     delivery_days DECIMAL(6,2) NULL
       CHECK (delivery_days >= 0),
     delivery_status VARCHAR(30) NOT NULL,
     delayed_flag BOOLEAN NOT NULL DEFAULT FALSE,
     CONSTRAINT fk_shipments_order
       FOREIGN KEY (order_id)
       REFERENCES orders(order_id)
       ON DELETE CASCADE ON UPDATE CASCADE,
     CONSTRAINT chk_shipment_expected
       CHECK (expected_delivery_date >= dispatch_date),
     CONSTRAINT chk_shipment_actual
       CHECK (
           actual_delivery_date IS NULL
           OR actual_delivery_date >= dispatch_date
       )
);

CREATE TABLE returns (
     return_id VARCHAR(20) PRIMARY KEY,
     order_id VARCHAR(20) NOT NULL,
     customer_id VARCHAR(20) NOT NULL,
     product_id VARCHAR(20) NOT NULL,
     return_date DATE NOT NULL,
     return_reason VARCHAR(50) NOT NULL,
     refund_amount DECIMAL(12,2) NOT NULL
       CHECK (refund_amount >= 0),
     return_status VARCHAR(30) NOT NULL,
     CONSTRAINT fk_returns_order
       FOREIGN KEY (order_id)
       REFERENCES orders(order_id)
       ON DELETE CASCADE ON UPDATE CASCADE,
     CONSTRAINT fk_returns_customer
       FOREIGN KEY (customer_id)
       REFERENCES customers(customer_id)
       ON DELETE RESTRICT ON UPDATE CASCADE,
     CONSTRAINT fk_returns_product
       FOREIGN KEY (product_id)
       REFERENCES products(product_id)
       ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE customer_reviews (
     review_id VARCHAR(20) PRIMARY KEY,
     order_id VARCHAR(20) NOT NULL,
     customer_id VARCHAR(20) NOT NULL,
     product_id VARCHAR(20) NOT NULL,
     review_date DATE NOT NULL,
     rating SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
     review_sentiment VARCHAR(20) NULL,
     verified_purchase BOOLEAN NOT NULL DEFAULT FALSE,
     CONSTRAINT fk_reviews_order
       FOREIGN KEY (order_id)
       REFERENCES orders(order_id)
       ON DELETE CASCADE ON UPDATE CASCADE,
     CONSTRAINT fk_reviews_customer
       FOREIGN KEY (customer_id)
       REFERENCES customers(customer_id)
       ON DELETE RESTRICT ON UPDATE CASCADE,
     CONSTRAINT fk_reviews_product
       FOREIGN KEY (product_id)
       REFERENCES products(product_id)
       ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE INDEX idx_orders_date
     ON orders(order_date);

CREATE INDEX idx_orders_status
     ON orders(order_status);

CREATE INDEX idx_orders_state
     ON orders(delivery_state);

CREATE INDEX idx_items_product
     ON order_items(product_id);

CREATE INDEX idx_items_order_product
     ON order_items(order_id, product_id);

CREATE INDEX idx_payments_method_status
  ON payments(payment_method, payment_status);

CREATE INDEX idx_shipments_wh_method
  ON shipments(warehouse_city, shipping_method);

CREATE INDEX idx_orders_shipping_status
  ON orders(shipping_method, order_status);

CREATE INDEX idx_returns_product
  ON returns(product_id);

CREATE INDEX idx_returns_reason
  ON returns(return_reason);

CREATE INDEX idx_reviews_product
  ON customer_reviews(product_id);

CREATE INDEX idx_customers_channel
  ON customers(acquisition_channel);

CREATE INDEX idx_orders_coupon
  ON orders(coupon_code);
