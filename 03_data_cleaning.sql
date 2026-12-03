
---- Phase 3 Retail Sales Data Cleaning ----


---- 3.1 · Deduplicate and verify ----

with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
)


select 
	count (*) as raw_rows,
	count(*) filter (where row_num = 1) as deduplicated_rows,
	count (*) filter (where row_num > 1) as rows_removed,
	count(distinct order_id) filter (where row_num = 1) as deduplicated_distinct_order_id_count,
	count(distinct customer_id) filter (where row_num = 1) as deduplicated_distinct_customer_id_count
from deduplicated
;

-- 5 duplicate rows detected of 500 raw rows
-- 495 deduplicated_distinct_order_id_count
-- 146 deduplicated_distinct_customer_id_count

---- product_name ----

with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
)

select 	
	count(distinct trim(product_name)) as distinct_trimmed_product_name,
	count(*) filter (where  product_name <> trim(product_name)) as rows_with_product_name_whitespace
from deduplicated
where row_num = 1
;

-- 12 distinct_trimmed_product_name
-- 3 rows_with_product_name_whitespace

with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
),

cleaned as (
	select 
		trim(product_name) as product_name,
		row_num
	from deduplicated

	)

select 	
	count(*) as total_records,
	count(distinct product_name) as distinct_product_name,
	count(*) filter (where  product_name <> trim(product_name)) as rows_with_product_name_whitespace
from cleaned
where row_num = 1
;

-- 495 total deduplicated records
-- 12 distinct_product_name
-- 0 rows_with_product_name_whitespace

---- standardize store locations ----

with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
	
	
)

select 	
	count(*) as total_records,
	count(distinct store_location) as untrimmed_distinct_locations_count,
	count(distinct trim(store_location)) as trimmed_distinct_locations_count,
	count(*) filter(where store_location <> trim(store_location)) as rows_with_locations_whitespace
from deduplicated
where row_num = 1
;

with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
	
)

select 
	distinct trim(store_location) as trimmed_distinct_locations
from deduplicated
where row_num = 1
;

-- Store location: 4 of 495 retained rows had leading or trailing spaces.
-- TRIM() reduced 7 distinct labels to 4: Asheville, Charlotte, Greensboro, and Raleigh.
-- Use the trimmed labels so sales for each city appear under one label in Power BI.

---- Standardize product categories ----


with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
	
	
)

select 	
	count(*) as total_records,
	count(distinct product_category) as untrimmed_distinct_product_category_count,
	count(distinct lower(trim(product_category))) as trimmed_distinct_product_category_count,
	count(*) filter(where product_category <> trim(product_category)) as rows_with_product_category_whitespace
from deduplicated
where row_num = 1
;



select 
	distinct initcap(trim(product_category))
from retail_sales_project.retail_sales

-- Product category: Normalizing case reduced 7 distinct labels to 4
-- across 495 retained rows. No category values had leading or trailing spaces.
-- Use consistent display labels so each category has one revenue total.
	
---- NULL and blank payment methods ----

with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
	
),

cleaned as (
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
	case 
		when lower(trim(payment_method)) in ('', 'unknown') 		
		then null else trim(payment_method)
	end as payment_method,
	store_location
from deduplicated
where row_num = 1

)

select 
	count(*) as total_records,
	COUNT(*) FILTER (
    WHERE LOWER(TRIM(payment_method)) IN ('', 'unknown')
) AS remaining_payment_placeholders,
	count(*) filter (where payment_method is null) as null_payment_method_count
from cleaned
;

-- Payment cleanup: The output retained 495 orders.
-- No blank or Unknown placeholders remained, and 6 orders had a NULL
-- payment method (1.21%). Keep those orders in sales totals.

---- cleaned combined product name, categories, locations, and null or blank payment method values output ----


with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
	
),

cleaned as (
select 
	order_id,
	order_date, 
	customer_id, 
	TRIM(product_name) AS product_name,
	INITCAP(TRIM(product_category)) AS product_category, 
	quantity, 
	unit_price, 
	unit_cost, 
	discount_percent,
	case 
		when lower(trim(payment_method)) in ('', 'unknown') 		
		then null else trim(payment_method)
	end as payment_method,
	TRIM(store_location) AS store_location
from deduplicated
where row_num = 1

)

select 
	count(*) as total_records,
	count (distinct order_id) as distinct_orders,
    count(distinct (product_name)) as distinct_trimmed_product_name,
    count(distinct store_location) as trimmed_distinct_locations,
    count(distinct product_category) as trimmed_distinct_product_category_count,
	count(*) filter (where payment_method is null) as null_payment_method_count
from cleaned
;	

-- Combined validation: 495 rows and 495 distinct order IDs.
-- Cleaned text contains 12 product names, 4 store locations, and 4 categories.
-- Six orders have a NULL payment method.

---- calculations after cleaning results ----


with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
	
),

cleaned as (
select 
	order_id,
	order_date, 
	customer_id, 
	TRIM(product_name) AS product_name,
	INITCAP(TRIM(product_category)) AS product_category, 
	quantity, 
	unit_price, 
	unit_cost, 
	discount_percent,
	case 
		when lower(trim(payment_method)) in ('', 'unknown') 		
		then null else trim(payment_method)
	end as payment_method,
	TRIM(store_location) AS store_location
from deduplicated
where row_num = 1

),

cleaned_calculations as (
select 
	(quantity * unit_price) as gross_revenue,
	(quantity * unit_price) * (discount_percent / 100.0) as discount_amount,
	(quantity * unit_cost) as cogs
from cleaned
	
)


select 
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
;
	

-- Financial reconciliation: All six cleaned metrics matched the Phase 2 targets.
-- Removing five exact duplicate copies reduced net revenue by $2,006.60
-- to $225,369.55 and gross profit by $652.60 to $74,401.55.
-- Overall gross margin was 33.01% after rounding, both before and after cleaning.

---- post cleaning duplication check ----

with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
	
),

cleaned as (
select 
	order_id,
	order_date, 
	customer_id, 
	TRIM(product_name) AS product_name,
	INITCAP(TRIM(product_category)) AS product_category, 
	quantity, 
	unit_price, 
	unit_cost, 
	discount_percent,
	case 
		when lower(trim(payment_method)) in ('', 'unknown') 		
		then null else trim(payment_method)
	end as payment_method,
	TRIM(store_location) AS store_location
from deduplicated
where row_num = 1

),


potential_duplicates as(

select 
	*, 
		count(*) over (
		partition by 
			order_date, 
			customer_id, 
			product_name, 
			product_category, 
			quantity, 
			unit_price, 
			unit_cost, 
			discount_percent,
			payment_method,
			store_location) as matching_order_count
from cleaned

)

select *
from potential_duplicates
where matching_order_count > 1
;

-- Post-cleaning duplicate check returned zero rows.
-- No orders with different IDs matched on all ten cleaned non-ID fields.
-- All 495 cleaned orders were retained.

---- Revalidate the cleaned data ----

with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
	
),

cleaned as (
select 
	order_id,
	order_date, 
	customer_id, 
	TRIM(product_name) AS product_name,
	INITCAP(TRIM(product_category)) AS product_category, 
	quantity, 
	unit_price, 
	unit_cost, 
	discount_percent,
	case 
		when lower(trim(payment_method)) in ('', 'unknown') 		
		then null else trim(payment_method)
	end as payment_method,
	TRIM(store_location) AS store_location
from deduplicated
where row_num = 1

)

select 
	count(*) as total_records,
	COUNT(*) FILTER (WHERE quantity IS NULL OR quantity <= 0)
    AS invalid_quantity_count,
COUNT(*) FILTER (WHERE unit_price IS NULL OR unit_price <= 0)
    AS invalid_unit_price_count,
COUNT(*) FILTER (WHERE unit_cost IS NULL OR unit_cost <= 0)
    AS invalid_unit_cost_count,
COUNT(*) FILTER (
    WHERE discount_percent IS NULL
       OR discount_percent NOT BETWEEN 0 AND 100
) AS invalid_discount_percent_count
from cleaned
	
	
	
-- Numeric validation: All 495 cleaned orders passed the four checks.
-- Quantities, unit prices, and unit costs were present and positive.
-- All discounts were present and within the inclusive 0–100% range.

---- Revalidate record dates ----

with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
	
),

cleaned as (
select 
	order_id,
	order_date, 
	customer_id, 
	TRIM(product_name) AS product_name,
	INITCAP(TRIM(product_category)) AS product_category, 
	quantity, 
	unit_price, 
	unit_cost, 
	discount_percent,
	case 
		when lower(trim(payment_method)) in ('', 'unknown') 		
		then null else trim(payment_method)
	end as payment_method,
	TRIM(store_location) AS store_location
from deduplicated
where row_num = 1

)

select 
	min(order_date) as min_order_date,
	max(order_date) as max_order_date,
	COUNT(*) FILTER (
    WHERE order_date < DATE '2025-01-01'
       OR order_date >= DATE '2026-01-01'
) AS out_of_period_dates,
	count(*) filter (where order_date is null) as missing_dates
from cleaned
	
-- Date validation: Cleaned orders span 2025-01-01 through 2025-12-31.
-- No order dates were missing or outside the 2025 reporting period.


---- Verify customer coverage and category consistency ----


with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
	
),

cleaned as (
select 
	order_id,
	order_date, 
	customer_id, 
	TRIM(product_name) AS product_name,
	INITCAP(TRIM(product_category)) AS product_category, 
	quantity, 
	unit_price, 
	unit_cost, 
	discount_percent,
	case 
		when lower(trim(payment_method)) in ('', 'unknown') 		
		then null else trim(payment_method)
	end as payment_method,
	TRIM(store_location) AS store_location
from deduplicated
where row_num = 1	

)


select 
	count(distinct customer_id) as unique_customers
from cleaned
;

-- 146 unique customers

with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
	
),

cleaned as (
select 
	order_id,
	order_date, 
	customer_id, 
	TRIM(product_name) AS product_name,
	INITCAP(TRIM(product_category)) AS product_category, 
	quantity, 
	unit_price, 
	unit_cost, 
	discount_percent,
	case 
		when lower(trim(payment_method)) in ('', 'unknown') 		
		then null else trim(payment_method)
	end as payment_method,
	TRIM(store_location) AS store_location
from deduplicated
where row_num = 1	

)

select 
	product_name,
	count(distinct product_category) as distinct_categories
from cleaned
group by product_name
HAVING COUNT(DISTINCT product_category) <> 1
;

-- Customer coverage: 146 distinct customer IDs before and after cleaning.
-- Product consistency: Each of the 12 cleaned product names had exactly
-- one distinct non-null category.


CREATE VIEW retail_sales_project.retail_sales_cleaned as (


with deduplicated as (
	select 
		*, 
		row_number() over (
		partition by 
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
			store_location) as row_num
	from retail_sales_project.retail_sales
	
),

cleaned as (
select 
	order_id,
	order_date, 
	customer_id, 
	TRIM(product_name) AS product_name,
	INITCAP(TRIM(product_category)) AS product_category, 
	quantity, 
	unit_price, 
	unit_cost, 
	discount_percent,
	case 
		when lower(trim(payment_method)) in ('', 'unknown') 		
		then null else trim(payment_method)
	end as payment_method,
	TRIM(store_location) AS store_location
from deduplicated
where row_num = 1	

)

select *
from  cleaned


)
;

---- create cleaned view ----


SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT order_id) AS distinct_orders,
    COUNT(DISTINCT customer_id) AS distinct_customers
FROM retail_sales_project.retail_sales_cleaned
;

-- View validation: 495 rows, 495 distinct order IDs, and 146 distinct customers.

---- cleaned view financial validation ----

with cleaned_calculations as (
select 
	(quantity * unit_price) as gross_revenue,
	(quantity * unit_price) * (discount_percent / 100.0) as discount_amount,
	(quantity * unit_cost) as cogs
from retail_sales_project.retail_sales_cleaned
	
)


select 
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

-- Final view validation: 495 unique orders from 146 customers.
-- The saved view reproduced all six verified financial metrics.
-- Removing five exact duplicate copies reduced net revenue by $2,006.60
-- and gross profit by $652.60 compared with the raw data.