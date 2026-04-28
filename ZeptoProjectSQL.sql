         ###“Pricing, Discounts & Inventory Intelligence in Quick Commerce: A SQL-Based Analysis of Zepto”
         
## DATABASE AND TABLE SETUP 
CREATE DATABASE zepto_analysis;
USE zepto_analysis;
	
##CREATION OF RAW TABLE 
CREATE TABLE zepto_raw (
    category VARCHAR(100),
    name VARCHAR(255),
    mrp DECIMAL(10,2),
    discountPercent DECIMAL(5,2),
    availableQuantity INT,
    discountedSellingPrice DECIMAL(10,2),
    weightInGms INT,
    outofstock VARCHAR(20), 
    quantity INT
);

DROP TABLE ZEPTO_RAW ; 

SELECT COUNT(*) FROM zepto_raw;
SELECT* FROM ZEPTO_RAW ; 

DESCRIBE zepto_raw;
SELECT * FROM zepto_raw LIMIT 10;
                 
                 ###CREATION ON CLEAN DATA TABLE 

CREATE TABLE zepto_clean AS
SELECT
    category,
    name,
    CAST(mrp AS DECIMAL(10,2)) AS mrp,
    CAST(discountPercent AS DECIMAL(5,2)) AS discount_percent,
    CAST(availableQuantity AS SIGNED) AS stock_qty,
    CAST(discountedSellingPrice AS DECIMAL(10,2)) AS selling_price,
    CAST(weightInGms AS SIGNED) AS weight_gms,
    CASE
        WHEN outofstock = 'TRUE' THEN 1
        WHEN outofstock = 'FALSE' THEN 0
        ELSE NULL
    END AS out_of_stock,
    CAST(quantity AS SIGNED) AS pack_quantity
FROM zepto_raw
WHERE mrp IS NOT NULL
  AND discountedSellingPrice IS NOT NULL;
SELECT* FROM ZEPTO_RAW ;
DESCRIBE zepto_clean;
SELECT out_of_stock, COUNT(*)
FROM zepto_clean
GROUP BY out_of_stock;
SELECT* FROM ZEPTO_CLEAN ; 
SELECT COUNT(*) FROM ZEPTO_CLEAN ;

## CREATION OF TABLE ZEPTO METRICS 
CREATE TABLE zepto_metrics AS
SELECT
    *,
    (mrp - selling_price) AS discount_value,
    ROUND((mrp - selling_price) / NULLIF(mrp, 0) * 100, 2) AS computed_discount,
    ROUND(selling_price / NULLIF(weight_gms, 0), 2) AS price_per_gram,
    CASE
        WHEN discount_percent >= 40 THEN 'Very High Discount'
        WHEN discount_percent BETWEEN 20 AND 39 THEN 'High Discount'
        WHEN discount_percent BETWEEN 10 AND 19 THEN 'Medium Discount'
        ELSE 'Low Discount'
    END AS discount_band
FROM zepto_clean
WHERE mrp > 0
  AND weight_gms > 0;
SELECT COUNT(*) FROM zepto_metrics;
DESCRIBE zepto_metrics;

## KPI 1 : OVERALL BUSINESS SNAPSHOT 
SELECT
    COUNT(*) AS total_products,
    ROUND(AVG(discount_percent), 2) AS avg_discount_percent,
    ROUND(AVG(price_per_gram), 2) AS avg_price_per_gram,
    SUM(stock_qty) AS total_inventory_units
FROM zepto_metrics;

## KPI 2: CATEGORY PERFORMANCE MATRIX
SELECT
    category,
    COUNT(*) AS sku_count,
    ROUND(AVG(price_per_gram), 2) AS avg_price_per_gram,
    ROUND(AVG(discount_percent), 2) AS avg_discount,
    SUM(stock_qty) AS total_stock
FROM zepto_metrics
GROUP BY category
ORDER BY avg_price_per_gram DESC;

## KPI 3: DISCOUNT DISTRIBUTION (MARKETING VIEW)
SELECT
    discount_band,
    COUNT(*) AS product_count
FROM zepto_metrics
GROUP BY discount_band
ORDER BY product_count DESC;

## KPI 4: REVENUE LEAKAGE RISK 
SELECT
    name,
    category,
    discount_percent,
    discount_value,
    stock_qty
FROM zepto_metrics
WHERE discount_percent > 35
ORDER BY discount_value DESC
LIMIT 10;

## KPI 5: INVENTORY STRESS DASHBOARD 

SELECT
    category,
    COUNT(*) AS risky_products
FROM zepto_metrics
WHERE stock_qty < 10
  AND discount_percent > 25
GROUP BY category
ORDER BY risky_products DESC;

## KPI 6: FAKE DEAL / OVERPRICED ALERT (CONSUMER TRUST)
SELECT
    z.name,
    z.category,
    z.discount_percent,
    z.price_per_gram
FROM zepto_metrics z
WHERE z.discount_percent > 30
AND z.price_per_gram >
(
    SELECT AVG(price_per_gram)
    FROM zepto_metrics
    WHERE category = z.category
)
ORDER BY z.price_per_gram DESC;






