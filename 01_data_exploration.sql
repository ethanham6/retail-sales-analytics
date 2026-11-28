
---- Schema And Table Creation ----

CREATE SCHEMA retail_sales_project;


create table retail_sales_project.retail_sales
(

	order_id INTEGER,
	order_date DATE,
	customer_id INTEGER,
	product_name VARCHAR(100),
	product_category VARCHAR(50),
	quantity INTEGER,
	unit_price	NUMERIC(10,2),
	unit_cost	NUMERIC(10,2),
	discount_percent	NUMERIC(5,2),
	payment_method	VARCHAR(50),
	store_location	VARCHAR(50)

)
;

-- ============================================================
-- PHASE 1: DATA EXPLORATION SUMMARY
-- ============================================================

select *
from retail_sales_project.retail_sales
;

select count(*) as total_records
from retail_sales_project.retail_sales
;

-- Findings:
-- The dataset contains 500 records, matching
-- the expected source record count.

-- Data quality notes:
-- Record count validation passed.
-- Duplicate records, missing values, and other
-- data quality issues have not yet been assessed.


select *
from retail_sales_project.retail_sales
order by order_id asc
limit 10
;


select distinct product_category
from retail_sales_project.retail_sales
order by product_category
;


select distinct store_location
from retail_sales_project.retail_sales
order by store_location
;

select distinct payment_method
from retail_sales_project.retail_sales
order by payment_method
;

select min(order_date) as earliest_date, max(order_date) as latest_date
from retail_sales_project.retail_sales
;


select count(distinct customer_id) as unique_customers
from retail_sales_project.retail_sales
;

-- Findings:
-- 1. The dataset contains 500 records and 11 columns.
-- 2. There are 146 distinct non-NULL customer IDs.
-- 3. The observed transaction dates fall within 2025.
-- 4. Potential duplicate order IDs were identified.
-- 5. Product categories contain inconsistent capitalization.
-- 6. Store locations appear to contain unnecessary whitespace.
-- 7. Payment methods contain potentially missing values.

-- Data quality notes:
-- Initial exploration identified potential issues related
-- to uniqueness, consistency, and completeness.
--
-- These issues could negatively affect revenue calculations,
-- customer analysis, and store performance reporting.
--
-- A comprehensive data quality assessment is required
-- before cleaning and conducting financial analysis.
--
-- No records were modified during this phase.

-- Next steps:
-- 1. Investigate duplicate records.
-- 2. Assess missing values across all columns.
-- 3. Evaluate text inconsistencies.
-- 4. Validate numerical values and business rules.
-- 5. Establish an appropriate data cleaning strategy.



