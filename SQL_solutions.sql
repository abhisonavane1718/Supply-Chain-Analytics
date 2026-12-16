-- KPIs
-- TOTAL SALES REVENUE
SELECT CONCAT(ROUND(SUM(REVENUE)/(POW(10,6)),2),"M") TOTAL_SALES_REVENUE FROM fact_orders;

-- TOTAL ORDERS
SELECT COUNT(`Order_ID`) TOTAL_ORDERS FROM fact_orders;

-- TOTAL STOCK ON-HAND
SELECT CONCAT(ROUND(SUM(Stock_On_Hand)/(POW(10,6)),2),"M") Stock_On_Hand FROM fact_inventory;

-- ON-TIME DELIVERY
SELECT 
    CONCAT((SELECT COUNT(ORDER_ID)
        FROM fact_orders WHERE Delivery_Status = "On-Time") * 100 /
    (SELECT COUNT(ORDER_ID) FROM fact_orders),"%") ON_TIME_DELIVERY;

-- FILL RATE
SELECT CONCAT(ROUND(AVG(Fill_Rate_Pct),2),"%") FILL_RATE
    FROM fact_orders;




-- VISUALS
-- ORDERS BY SHIP MODE
SELECT SHIP_MODE,COUNT(ORDER_ID) ORDERS
    FROM fact_orders
    GROUP BY `Ship_Mode`
    order by COUNT(ORDER_ID) DESC;

-- ORDERS BY REGION
WITH X AS(
    SELECT * FROM fact_orders
        LEFT JOIN dim_customer
        USING (`Customer_ID`)
)
SELECT `Customer_Region` REGION,COUNT(ORDER_ID) ORDERS
    FROM X
    GROUP BY `Customer_Region`
    ORDER BY COUNT(ORDER_ID) DESC;

-- TOP 5 ORDERS BY CITY
WITH X AS(
    SELECT * FROM fact_orders
        LEFT JOIN dim_customer
        USING (`Customer_ID`)
)
SELECT `Customer_City` CITY,COUNT(ORDER_ID) ORDERS
    FROM X
    GROUP BY `Customer_City`
    ORDER BY COUNT(ORDER_ID) DESC LIMIT 5;


-- AVG LEAD TIME BY SHIP MODE
WITH X AS(
    SELECT *,
        DATEDIFF(Actual_Delivery_Date,Order_Date) LEAD_TIME
        FROM fact_orders
)
SELECT SHIP_MODE,AVG(LEAD_TIME) AVG_LEAD_TIME
    FROM X
    GROUP BY SHIP_MODE
    ORDER BY AVG(LEAD_TIME) DESC;

-- ACTUAL VS FORECAST DEMAND
-- I AM CALCULATING DEMAND FOR TOTAL QUANTITIES / UNITS

WITH MonthlyDemand AS (
    SELECT
        DATE_FORMAT(order_date, '%Y-%m') AS `Year-Month`,
        SUM(order_quantity) AS `Actual Demand`
    FROM fact_orders
    GROUP BY DATE_FORMAT(order_date, '%Y-%m')
	ORDER BY DATE_FORMAT(order_date, '%Y-%m')
)
, Forecast AS (
    SELECT `Year-Month`,`Actual Demand`,
        AVG(`Actual Demand`) OVER (ORDER BY `Year-Month`
            ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING
        ) AS `Forecast Demand`,
        ROW_NUMBER() OVER (ORDER BY `Year-Month`) AS month_number
    FROM MonthlyDemand
)
SELECT
    `Year-Month`,
    `Actual Demand`,
    CASE
        WHEN month_number <= 3 THEN NULL
        ELSE `Forecast Demand`
    END AS `Forecast Demand`
FROM Forecast
ORDER BY `Year-Month`;

-- Re-order ratio
-- (PRODUCTS THAT HAVE BEEN REORDERED ACROSS MULTIPLE ORDERS) * 100 / (TOTAL NUMBER OF  PRODUCTS)

WITH ProductReorders AS (
    SELECT
        product_id,
        COUNT(DISTINCT order_id) AS order_count   # IN HOW MANY DISTINCT ORDERS THE PRODUCT IS PRESENT
    FROM fact_orders
    GROUP BY product_id
)
, Reorder_count AS (   # CALCULATING THE NUMBER OF PRODUCTS ORDERED ACROSS MULTIPLE ORDERS
    SELECT
        COUNT(*) AS total_products,
        SUM(CASE WHEN order_count > 1 THEN 1 ELSE 0 END    # REORDERED PRODUCTS COUNT
			) AS reordered_products
    FROM ProductReorders
)
SELECT
    total_products,
    reordered_products,
    ROUND(reordered_products * 100.0 / total_products, 2) AS reorder_ratio
FROM Reorder_count;






