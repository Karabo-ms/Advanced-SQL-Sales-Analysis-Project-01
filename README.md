# Advanced-SQL-Sales-Analysis-Project-01

📌 Project Overview
This project delivers an end-to-end relational database analytics solution engineered in SQL Server (T-SQL). Utilizing a dataset of 50k+ sales records, the project uncovers deep revenue trends, evaluates product performance baselines, and segments customer behavior.

The core focus is translating raw transactional logs into structured business intelligence using advanced analytical queries, window functions, and database views.

🛠️ Technical Stack
Database Engine: Microsoft SQL Server
Language: T-SQL (Transact-SQL)
Key Features Platform: Common Table Expressions (CTEs), Window Functions, Views, Aggregate Functions

📊 Key Analytical Features & Modules
1. Change Over Time Analysis
   - Evaluates sales performance trajectories across daily, weekly, and monthly intervals.
   - Identifies seasonal spikes and macro-level revenue trends.
2. Cumulative & Rolling Analysis
   - Calculates total sales per month alongside a continuous running total over time.
   - Implemented using SUM() OVER (ORDER BY ...) to monitor year-to-date (YTD) financial growth.
3. Performance Analysis (YoY & MoM)
   - Benchmarks product lines against their historical averages.
   - Compares current sales to previous periods using LAG() functions to compute exact Year-Over-Year and Month-Over-Month growth metrics.
4. Data Segmentation Analysis
   - Groups the product catalog into distinct cost ranges.
   - Analyzes inventory density by counting product distributions across price brackets.
5. Part-To-Whole Analysis
   - Identifies which product categories dominate the revenue stream.
   - Computes percentage contributions to pinpoint top-performing business lines.
6. Database Engineering & View Creation
   - Customer Report VIEW: Consolidates demographic data with key customer-level aggregations (e.g., total spend, order frequency).
   - Product Report VIEW: Blends product metadata with localized performance metrics for instant, reusable reporting pipelines.
