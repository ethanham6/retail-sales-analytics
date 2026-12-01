select *
from  retail_sales_project.retail_sales_cleaned
limit 10
;

---- create financial metrics view ----


CREATE OR REPLACE VIEW retail_sales_project.retail_sales_analytics as (


with cleaned_calculations as (
select 
	order_id,
	order_date,
	customer_id,
	product_name,
	product_category,
	quantity,
	unit_price,
	unit_cost,
	discount_percent,
	payment_method,
	store_location,
	(quantity * unit_price) as gross_revenue,
	(quantity * unit_price) * (discount_percent / 100.0) as discount_amount,
	(quantity * unit_cost) as cogs
from retail_sales_project.retail_sales_cleaned
	
)

---- verify retail_sales_project.retail_sales_analytics structure ----

select 
	count(*) as total_records,
	count(distinct order_id) as unique_orders,
	count(distinct customer_id) as distinct_customers,
	count(distinct product_name) as distinct_products,
	count(distinct product_category) as distinct_categories,
	count(distinct store_location) as unique_stores,
	count (distinct payment_method) as unique_payment_methods
from retail_sales_project.retail_sales_analytics
;

select 
	ROUND(SUM(net_revenue), 2) AS total_net_revenue,
ROUND(SUM(gross_profit), 2) AS total_gross_profit,
	ROUND(SUM(gross_revenue), 2) AS total_gross_revenue,
	ROUND(SUM(discount_amount), 2) AS total_discount_amount,
	ROUND(SUM(cogs), 2) AS total_cogs,
	ROUND(
    100.0 * SUM(gross_revenue - discount_amount - cogs)
    / NULLIF(SUM(gross_revenue - discount_amount), 0),
    2
) AS overall_gross_margin_pct
from retail_sales_project.retail_sales_analytics
;

---- Financial consistency ----

select *
from retail_sales_project.retail_sales_analytics
where (gross_revenue - discount_amount) is distinct from net_revenue
or (net_revenue - cogs) is distinct from gross_profit
or (gross_revenue - net_revenue) is distinct from discount_amount
;


-- FINDINGS: FINANCIAL RECONCILIATION
-- Total gross revenue: $242,579.00
-- Total discount amount: $17,209.45
-- Total net revenue: $225,369.55
-- Total COGS: $150,968.00
-- Total gross profit: $74,401.55
-- Overall gross profit margin: 33.01%

-- IMPLICATIONS:
-- All financial aggregates match Phase 3 benchmarks.
-- No financial discrepancies were identified at the
-- aggregate level.

-- ACTION:
-- Retain these figures as reconciliation benchmarks
-- for Power BI measures and dashboard validation.