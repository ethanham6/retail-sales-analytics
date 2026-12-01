---- phase 4 sales performance analysis ----

---- sales performance by month breakdown ----


with cleaned_calculations as (
select 
	order_date,
	(quantity * unit_price) as gross_revenue,
	(quantity * unit_price) * (discount_percent / 100.0) as discount_amount,
	(quantity * unit_cost) as cogs
from retail_sales_project.retail_sales_cleaned
	
)

select 
	DATE_TRUNC('month', order_date)::date AS month_start,
	ROUND(SUM(gross_revenue - discount_amount), 2) AS total_net_revenue,
	ROUND(SUM(gross_revenue - discount_amount - cogs), 2) AS total_gross_profit,
	ROUND(SUM(gross_revenue), 2) AS total_gross_revenue,
	ROUND(SUM(discount_amount), 2) AS total_discount_amount,
	ROUND(SUM(cogs), 2) AS total_cogs,
	ROUND(
    100.0 * SUM(gross_revenue - discount_amount - cogs)
    / NULLIF(SUM(gross_revenue - discount_amount), 0),
    2
) AS overall_gross_margin_pct
from cleaned_calculations
group by month_start
order by month_start asc
;

---- highest net revenue month ----

with cleaned_calculations as (
select 
	order_date,
	(quantity * unit_price) as gross_revenue,
	(quantity * unit_price) * (discount_percent / 100.0) as discount_amount,
	(quantity * unit_cost) as cogs
from retail_sales_project.retail_sales_cleaned
	
)

select 
	DATE_TRUNC('month', order_date)::date AS month_start,
	ROUND(SUM(gross_revenue - discount_amount), 2) AS total_net_revenue,
	ROUND(SUM(gross_revenue - discount_amount - cogs), 2) AS total_gross_profit,
	ROUND(SUM(gross_revenue), 2) AS total_gross_revenue,
	ROUND(SUM(discount_amount), 2) AS total_discount_amount,
	ROUND(SUM(cogs), 2) AS total_cogs,
	ROUND(
    100.0 * SUM(gross_revenue - discount_amount - cogs)
    / NULLIF(SUM(gross_revenue - discount_amount), 0),
    2
) AS overall_gross_margin_pct
from cleaned_calculations
group by month_start
order by total_net_revenue desc 
limit 1

---- highest margin month ----


with cleaned_calculations as (
select 
	order_date,
	(quantity * unit_price) as gross_revenue,
	(quantity * unit_price) * (discount_percent / 100.0) as discount_amount,
	(quantity * unit_cost) as cogs
from retail_sales_project.retail_sales_cleaned
	
)

select 
	DATE_TRUNC('month', order_date)::date AS month_start,
	product_category,
	ROUND(SUM(gross_revenue - discount_amount), 2) AS total_net_revenue,
	ROUND(SUM(gross_revenue - discount_amount - cogs), 2) AS total_gross_profit,
	ROUND(SUM(gross_revenue), 2) AS total_gross_revenue,
	ROUND(SUM(discount_amount), 2) AS total_discount_amount,
	ROUND(SUM(cogs), 2) AS total_cogs,
	ROUND(
    100.0 * SUM(gross_revenue - discount_amount - cogs)
    / NULLIF(SUM(gross_revenue - discount_amount), 0),
    2
) AS monthly_gross_margin_pct
from cleaned_calculations
group by month_start
ORDER BY
    SUM(gross_revenue - discount_amount - cogs)
        / NULLIF(SUM(gross_revenue - discount_amount), 0) DESC NULLS LAST,
    month_start ASC
LIMIT 1
;

-- May had the highest net revenue ($34,464.95) and a 29.20% gross margin.
-- June had the highest gross margin (36.33%), 7.13 percentage points above May.
-- May generated $3,067.00 more gross profit than June.

---- findings from may to june 2025 ----

with cleaned_calculations as (
select 
	order_date,
	product_category,
	(quantity * unit_price) as gross_revenue,
	(quantity * unit_price) * (discount_percent / 100.0) as discount_amount,
	(quantity * unit_cost) as cogs
from retail_sales_project.retail_sales_cleaned
	
)


select 
	DATE_TRUNC('month', order_date)::date AS month_start,
	product_category,
	ROUND(SUM(gross_revenue - discount_amount), 2) AS total_net_revenue,
	ROUND(SUM(gross_revenue - discount_amount - cogs), 2) AS total_gross_profit,
	ROUND(SUM(gross_revenue), 2) AS total_gross_revenue,
	ROUND(SUM(discount_amount), 2) AS total_discount_amount,
	ROUND(SUM(cogs), 2) AS total_cogs,
	ROUND(
    100.0 * SUM(gross_revenue - discount_amount - cogs)
    / NULLIF(SUM(gross_revenue - discount_amount), 0),
    2
) AS monthly_gross_margin_pct
from cleaned_calculations
WHERE order_date >= DATE '2025-05-01'
  AND order_date <  DATE '2025-07-01'
group by month_start, product_category
ORDER BY product_category ASC, month_start ASC
;

-- Findings for May to June 2025
-- Electronics had the largest margin gain (+8.16 percentage points),
-- but its gross profit fell $3,129.45 as net revenue fell $14,916.45.
-- Furniture earned $48.40 more gross profit despite lower net revenue.
-- Office Supplies had the highest margin in both months.


---- may to june comparison ----

with cleaned_calculations as (
select 
	order_date,
	product_name,
	product_category,
	quantity,
	(quantity * unit_price) as gross_revenue,
	(quantity * unit_price) * (discount_percent / 100.0) as discount_amount,
	(quantity * unit_cost) as cogs
from retail_sales_project.retail_sales_cleaned
	
),

profit_calculations as (

SELECT
    DATE_TRUNC('month', order_date)::date AS month_start,
    SUM(quantity) AS units_sold,
    SUM(gross_revenue - discount_amount - cogs)
        / NULLIF(SUM(quantity), 0) AS gross_profit_per_unit
FROM cleaned_calculations
WHERE order_date >= DATE '2025-05-01'
  AND order_date < DATE '2025-07-01'
  AND product_category = 'Electronics'
  AND product_name = 'Laptop'
GROUP BY month_start

),


month_comparison as (
SELECT
    MAX(units_sold) FILTER (WHERE month_start = DATE '2025-05-01') AS may_units,
    MAX(gross_profit_per_unit) FILTER (WHERE month_start = DATE '2025-05-01')
        AS may_profit_per_unit,
    MAX(units_sold) FILTER (WHERE month_start = DATE '2025-06-01') AS june_units,
MAX(gross_profit_per_unit) FILTER (WHERE month_start = DATE '2025-06-01')
    AS june_profit_per_unit
FROM profit_calculations

)

SELECT
    ROUND((june_units - may_units) * may_profit_per_unit, 2)
        AS volume_effect,
    ROUND(june_units * (june_profit_per_unit - may_profit_per_unit), 2)
        AS profit_per_unit_effect
FROM month_comparison
;

-- May to June 2025: Laptop sales fell from 35 to 11 units.
-- At May's profit per unit, the lower volume reduced gross profit by $4,593.19.
-- Higher profit per unit in June offset $693.99, leaving a net decline of $3,899.20.

---- month over month breakdown ----

with cleaned_calculations as (
select 
	order_date,
	quantity,
	(quantity * unit_price) as gross_revenue,
	(quantity * unit_price) * (discount_percent / 100.0) as discount_amount,
	(quantity * unit_cost) as cogs
from retail_sales_project.retail_sales_cleaned
WHERE order_date >= DATE '2025-01-01'
  AND order_date <  DATE '2026-01-01'
	
),

monthly_analysis as (
select 
	DATE_TRUNC('month', order_date)::date AS month_start,
	ROUND(SUM(gross_revenue - discount_amount), 2) AS total_net_revenue,
	SUM(gross_revenue - discount_amount - cogs) AS total_gross_profit,
	ROUND(SUM(gross_revenue), 2) AS total_gross_revenue,
	ROUND(SUM(discount_amount), 2) AS total_discount_amount,
	ROUND(SUM(cogs), 2) AS total_cogs,
	ROUND(
    100.0 * SUM(gross_revenue - discount_amount - cogs)
    / NULLIF(SUM(gross_revenue - discount_amount), 0),
    2
) AS monthly_gross_margin_pct,
sum(quantity) as units_sold
from cleaned_calculations
group by month_start

)

SELECT
    month_start,
	total_net_revenue,
	ROUND(total_gross_profit, 2) AS total_gross_profit,
	 total_gross_revenue,
	total_discount_amount,
	total_cogs,
	monthly_gross_margin_pct,
	units_sold,
    ROUND(LAG(total_gross_profit) OVER (ORDER BY month_start), 2)
    AS prior_month_gross_profit,
ROUND(
    total_gross_profit - LAG(total_gross_profit) OVER (ORDER BY month_start),
    2
) AS mom_gross_profit_change
FROM monthly_analysis
ORDER BY month_start
;

-- September had the largest month-over-month gross profit decline in 2025
-- at $3,636.40. Net revenue fell $10,519.40, units sold fell from 142 to 129,
-- and gross margin fell 0.83 percentage points.
-- June had the second-largest gross profit decline at $3,067.00.

with cleaned_calculations as (
select 
	order_date,
	product_name,
	product_category,
	quantity,
	(quantity * unit_price) as gross_revenue,
	(quantity * unit_price) * (discount_percent / 100.0) as discount_amount,
	(quantity * unit_cost) as cogs
from retail_sales_project.retail_sales_cleaned
	
),

profit_calculations as (

SELECT
    DATE_TRUNC('month', order_date)::date AS month_start,
    product_category,
    SUM(quantity) AS units_sold,
    SUM(gross_revenue - discount_amount - cogs)
        / NULLIF(SUM(quantity), 0) AS gross_profit_per_unit,
        SUM(gross_revenue - discount_amount - cogs) AS gross_profit
FROM cleaned_calculations
WHERE order_date >= DATE '2025-08-01'
  AND order_date <  DATE '2025-10-01'
GROUP BY month_start, product_category

),


month_comparison as (
SELECT
    product_category,
    COALESCE(
        MAX(gross_profit) FILTER (WHERE month_start = DATE '2025-08-01'),
        0
    ) AS august_gross_profit,
    COALESCE(
        MAX(gross_profit) FILTER (WHERE month_start = DATE '2025-09-01'),
        0
    ) AS september_gross_profit
FROM profit_calculations
GROUP BY product_category
)

SELECT
    product_category,
    ROUND(august_gross_profit, 2) AS august_gross_profit,
    ROUND(september_gross_profit, 2) AS september_gross_profit,
    ROUND(september_gross_profit - august_gross_profit, 2) AS gross_profit_change
FROM month_comparison
ORDER BY gross_profit_change asc
;

-- September gross profit fell $3,636.40 from August, the largest drop of 2025.
-- Electronics (-$2,143.85) and Furniture (-$1,611.20) led the decline.
-- Laptop accounted for $1,105.30 of the Electronics decline.
-- Office Supplies offset $210.25 of the losses.


with cleaned_calculations as (
select 
	order_date,
	product_name,
	product_category,
	quantity,
	(quantity * unit_price) as gross_revenue,
	(quantity * unit_price) * (discount_percent / 100.0) as discount_amount,
	(quantity * unit_cost) as cogs
from retail_sales_project.retail_sales_cleaned
	
),

profit_calculations as (

SELECT
    DATE_TRUNC('month', order_date)::date AS month_start,
    product_category,
    product_name,
    SUM(quantity) AS units_sold,
    SUM(gross_revenue - discount_amount - cogs)
        / NULLIF(SUM(quantity), 0) AS gross_profit_per_unit,
        SUM(gross_revenue - discount_amount - cogs) AS gross_profit
FROM cleaned_calculations
WHERE order_date >= DATE '2025-08-01'
  AND order_date <  DATE '2025-10-01'
  and product_category in ('Electronics', 'Furniture')
GROUP BY product_name, product_category,month_start

),


month_comparison as (
SELECT
    product_category,
    product_name,
    COALESCE(
        MAX(gross_profit) FILTER (WHERE month_start = DATE '2025-08-01'),
        0
    ) AS august_gross_profit,
    COALESCE(
        MAX(gross_profit) FILTER (WHERE month_start = DATE '2025-09-01'),
        0
    ) AS september_gross_profit
FROM profit_calculations
GROUP BY product_category, product_name
)

SELECT
    product_category,
    product_name,
    ROUND(august_gross_profit, 2) AS august_gross_profit,
    ROUND(september_gross_profit, 2) AS september_gross_profit,
    ROUND(september_gross_profit - august_gross_profit, 2) AS gross_profit_change
FROM month_comparison
ORDER BY gross_profit_change asc
;

-- August to September 2025 product-level findings
-- Desk Chair accounted for $1,425.50 of Furniture's $1,611.20 decline.
-- Laptop and Monitor together accounted for $1,902.00 of the
-- $2,143.85 Electronics decline.
-- Product-level changes reconcile exactly to both category totals.

SELECT
    COUNT(*) AS sales_rows,
    COALESCE(SUM(quantity), 0) AS units_sold
FROM retail_sales_project.retail_sales_cleaned
WHERE order_date >= DATE '2025-09-01'
  AND order_date <  DATE '2025-10-01'
  AND product_category = 'Furniture'
  AND product_name = 'Desk Chair'
;


