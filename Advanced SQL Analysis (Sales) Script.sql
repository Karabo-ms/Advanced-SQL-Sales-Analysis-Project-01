-- Sales Performance Analysis

-- 1. Change Over Time Analysis

-- Analyse sales performance over time
SELECT 
	YEAR(order_date) AS order_year,
	MONTH(order_date) AS order_month,
	SUM(sales_amount) AS total_sales,
	COUNT(DISTINCT customer_key) AS total_customers,
	SUM(quantity) AS total_quantity
FROM dbo.fact_sales
WHERE order_date IS NOT NULL
GROUP BY YEAR(order_date), MONTH(order_date)
ORDER BY YEAR(order_date), MONTH(order_date);

-- DATETRUNC()
SELECT 
	DATETRUNC(MONTH, order_date) AS order_date,
	SUM(sales_amount) AS total_sales,
	COUNT(DISTINCT customer_key) AS total_customers,
	SUM(quantity) AS total_quantity
FROM dbo.fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATETRUNC(MONTH, order_date)
ORDER BY DATETRUNC(MONTH, order_date);

-- FORMAT()
SELECT 
	FORMAT(order_date, 'yyyy-MMM') AS order_date,
	SUM(sales_amount) AS total_sales,
	COUNT(DISTINCT customer_key) AS total_customers,
	SUM(quantity) AS total_quantity
FROM dbo.fact_sales
WHERE order_date IS NOT NULL
GROUP BY FORMAT(order_date, 'yyyy-MMM')
ORDER BY FORMAT(order_date, 'yyyy-MMM');



-- 2. Cumulative Analysis

/* -- Calculate the total sales per month 
      and the running total of sales over time */
SELECT
	order_date,
	total_sales,
	SUM(total_sales) OVER(ORDER BY order_date) AS running_total,
	AVG(avg_price) OVER (ORDER BY order_date) AS moving_average_price
FROM
(
	SELECT 
	DATETRUNC(year, order_date) AS order_date,
	SUM(sales_amount) AS total_sales,
	AVG(price) AS avg_price
FROM dbo.fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATETRUNC(year, order_date)
) t



-- 3. Performance Analysis (Year-Over-Year, Month-Over-Month)

/* --  Analyze the yearly performance of products by comparing their sales 
       to both the average sales performance of the product and the previous year's sales */
WITH yearly_product_sales AS
(
	SELECT 
		YEAR(s.order_date) AS order_year, 
		p.product_name,
		SUM(s.sales_amount) AS current_sales
	FROM dbo.fact_sales s
	LEFT JOIN dbo.dim_products p
	ON p.product_key = s.product_key
	WHERE order_date IS NOT NULL
	GROUP BY YEAR(s.order_date), p.product_name
)
	SELECT
		order_year,
		product_name,
		current_sales,
		AVG(current_sales) OVER(PARTITION BY product_name) AS avg_sales,
		current_sales - AVG(current_sales) OVER(PARTITION BY product_name) AS avg_diff,
		CASE 
			WHEN current_sales - AVG(current_sales) OVER(PARTITION BY product_name) > 0 THEN 'Above Avg'
			WHEN current_sales - AVG(current_sales) OVER(PARTITION BY product_name) < 0 THEN 'Below Avg'
			ELSE 'Avg'
		END AS avg_change,

-- Year-Over-year Analysis
		LAG(current_sales) OVER(PARTITION BY product_name ORDER BY order_year) AS py_diff,
		CASE 
			WHEN current_sales - LAG(current_sales) OVER(PARTITION BY product_name ORDER BY order_year) > 0 THEN 'Increase'
			WHEN current_sales - LAG(current_sales) OVER(PARTITION BY product_name ORDER BY order_year) < 0 THEN 'Decrease'
			ELSE 'No Change'
		END AS py_change
	FROM yearly_product_sales
	ORDER BY product_name, order_year;



-- 4. Data Segmentation Analysis 

-- Segment products into cost ranges and count how many products fall into each segment.
WITH product_segment AS
(
	SELECT 
		product_key,
		product_name,
		cost,
		CASE
			WHEN cost < 100 THEN 'Below 100'
			WHEN cost BETWEEN 100 AND 500 THEN '100-500'
			WHEN cost BETWEEN 500 AND 1000 THEN '500-1000'
			ELSE 'Above 1000'
		END AS cost_range
	FROM dbo.dim_products
)
	SELECT 
		cost_range,
		COUNT(product_key) AS total_products
	FROM product_segment
	GROUP BY cost_range
	ORDER BY total_products DESC;

/*Group customers into three segments based on their spending behavior:
	- VIP: Customers with at least 12 months of history and spending more than  5,000.
	- Regular: Customers with at least 12 months of history but spending  5,000 or less.
	- New: Customers with a lifespan less than 12 months.
And find the total number of customers by each group
*/
WITH customer_spending AS
(
	SELECT 
		c.customer_key,
		SUM(s.sales_amount) AS total_spending,
		MIN(s.order_date) AS first_order,
		MAX(s.order_date) AS last_order,
		DATEDIFF(month, MIN(s.order_date), MAX(s.order_date)) AS lifespan
	FROM dbo.fact_sales s
	LEFT JOIN dbo.dim_customers c
	ON c.customer_key = s.customer_key
	GROUP BY c.customer_key
)
	SELECT 
		customer_segment,
		COUNT(customer_key) AS total_customers
	FROM (
		SELECT 
			customer_key,
			CASE 
				WHEN lifespan >= 12 AND total_spending > 5000 THEN 'VIP'
				WHEN lifespan >= 12 AND total_spending <= 5000 THEN 'Regular'
				ELSE 'New'
			END AS customer_segment
		FROM customer_spending
	) AS segmented_customers
	GROUP BY customer_segment
	ORDER BY total_customers DESC;



-- 5. Part-To-Whole Analysis

-- Which categories contribute the most to overall sales?
WITH category_sales AS
(
	SELECT
		p.category,
        SUM(s.sales_amount) AS total_sales
    FROM dbo.fact_sales s
    LEFT JOIN dbo.dim_products p
        ON p.product_key = s.product_key
    GROUP BY p.category
)
	SELECT 
		category,
		total_sales,
		SUM(total_sales) OVER () AS overall_sales,
		ROUND((CAST(total_sales AS FLOAT) / SUM(total_sales) OVER ()) * 100, 2) AS percentage_of_total
	FROM category_sales
	ORDER BY total_sales DESC;

	

-- 6. Customer Report 

IF OBJECT_ID('dbo.report_customers_view', 'V') IS NOT NULL
    DROP VIEW dbo.report_customers_view;
GO

CREATE VIEW dbo.report_customers_view AS

WITH base_query AS
(
	SELECT
	s.order_number,
	s.product_key,
	s.order_date,
	s.sales_amount,
	s.quantity,
	c.customer_key,
	c.customer_number,
	CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
	DATEDIFF(year, c.birthdate, GETDATE()) age
	FROM dbo.fact_sales s
	LEFT JOIN dbo.dim_customers c
	ON c.customer_key = s.customer_key
	WHERE order_date IS NOT NULL
)
, customer_aggregation AS 
  (
  SELECT 
	 customer_key,
	 customer_number,
	 customer_name,
	 age,
	 COUNT(DISTINCT order_number) AS total_orders,
	 SUM(sales_amount) AS total_sales,
	 SUM(quantity) AS total_quantity,
	 COUNT(DISTINCT product_key) AS total_products,
	 MAX(order_date) AS last_order_date,
	 DATEDIFF(month, MIN(order_date), MAX(order_date)) AS lifespan
  FROM base_query
  GROUP BY 
	   customer_key,
	   customer_number,
	   customer_name,
	   age
  )
SELECT
	customer_key,
	customer_number,
	customer_name,
	age,
	CASE 
		 WHEN age < 20 THEN 'Under 20'
		 WHEN age between 20 and 29 THEN '20-29'
		 WHEN age between 30 and 39 THEN '30-39'
		 WHEN age between 40 and 49 THEN '40-49'
		 ELSE '50 and above'
	END AS age_group,
	CASE 
		WHEN lifespan >= 12 AND total_sales > 5000 THEN 'VIP'
		WHEN lifespan >= 12 AND total_sales <= 5000 THEN 'Regular'
		ELSE 'New'
	END AS customer_segment,
	last_order_date,
	DATEDIFF(month, last_order_date, GETDATE()) AS recency,
	total_orders,
	total_sales,
	total_quantity,
	total_products
	lifespan,

	-- Computate average order value (AVO)
	CASE WHEN total_sales = 0 THEN 0
		 ELSE total_sales / total_orders
	END AS avg_order_value,

	-- Computate average monthly spend
	CASE WHEN lifespan = 0 THEN total_sales
		 ELSE total_sales / lifespan
	END AS avg_monthly_spend
FROM customer_aggregation;



-- 7. Product Report

 IF OBJECT_ID('dbo.report_products_view', 'V') IS NOT NULL
    DROP VIEW dbo.report_products_view;
GO

CREATE VIEW dbo.report_products_view AS

WITH base_query AS 
(
    SELECT
	    s.order_number,
        s.order_date,
		s.customer_key,
        s.sales_amount,
        s.quantity,
        p.product_key,
        p.product_name,
        p.category,
        p.subcategory,
        p.cost
    FROM dbo.fact_sales s
    LEFT JOIN dbo.dim_products p
        ON s.product_key = p.product_key
    WHERE order_date IS NOT NULL  -- only consider valid sales dates
),

product_aggregations AS 
(
SELECT
    product_key,
    product_name,
    category,
    subcategory,
    cost,
    DATEDIFF(MONTH, MIN(order_date), MAX(order_date)) AS lifespan,
    MAX(order_date) AS last_sale_date,
    COUNT(DISTINCT order_number) AS total_orders,
	COUNT(DISTINCT customer_key) AS total_customers,
    SUM(sales_amount) AS total_sales,
    SUM(quantity) AS total_quantity,
	ROUND(AVG(CAST(sales_amount AS FLOAT) / NULLIF(quantity, 0)),1) AS avg_selling_price
FROM base_query

GROUP BY
    product_key,
    product_name,
    category,
    subcategory,
    cost
)

SELECT 
	product_key,
	product_name,
	category,
	subcategory,
	cost,
	last_sale_date,
	DATEDIFF(MONTH, last_sale_date, GETDATE()) AS recency_in_months,
	CASE
		WHEN total_sales > 50000 THEN 'High-Performer'
		WHEN total_sales >= 10000 THEN 'Mid-Range'
		ELSE 'Low-Performer'
	END AS product_segment,
	lifespan,
	total_orders,
	total_sales,
	total_quantity,
	total_customers,
	avg_selling_price,

	-- Average Order Revenue (AOR)
	CASE 
		WHEN total_orders = 0 THEN 0
		ELSE total_sales / total_orders
	END AS avg_order_revenue,

	-- Average Monthly Revenue
	CASE
		WHEN lifespan = 0 THEN total_sales
		ELSE total_sales / lifespan
	END AS avg_monthly_revenue

FROM product_aggregations;





/*
SELECT * FROM dbo.dim_products
SELECT * FROM dbo.dim_customers
SELECT * FROM dbo.fact_sales 
*/ 
