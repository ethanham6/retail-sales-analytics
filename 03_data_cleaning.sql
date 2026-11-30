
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

---- store locations ----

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



	