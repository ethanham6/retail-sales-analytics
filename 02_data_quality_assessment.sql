select 
	column_name, 
	column_default, 
	is_nullable, 
	data_type, 
	character_maximum_length,
	numeric_precision, 
	numeric_scale
from information_schema.columns 
where table_schema = 'retail_sales_project'
and table_name = 'retail_sales'
order by ordinal_position asc


-- Findings:
-- The dataset consists of 11 columns.
-- All columns have appropriate data types for their
-- intended business purposes.
-- Monetary fields use NUMERIC(10,2), preserving
-- decimal precision for financial calculations.
-- Discount percentages use NUMERIC(5,2).
-- Order dates are stored using the DATE data type.
-- All 11 columns permit NULL values.
-- No column defaults are defined.

-- Business Implications:
-- Appropriate data types support reliable financial
-- calculations and time-based analysis.
-- Nullable critical fields may introduce incomplete
-- transactions and inaccurate business metrics.
-- Numeric data types alone do not enforce valid
-- business ranges.

-- Recommended Actions:
-- Retain the existing data types.
-- Assess actual missing values across all columns.
-- Evaluate NOT NULL constraints for critical fields
-- in the final cleaned table.
-- Validate numeric values against business rules.
-- Assess uniqueness before defining primary keys.
-- Preserve the original raw table.

---- Occurance Count ----

select order_id, count(*) as occurrence_count
from retail_sales_project.retail_sales
group by order_id
having count(*) > 1
order by order_id asc

-- Findings:
-- Five order IDs appear more than once.
-- Repeated order IDs: 8, 66, 122, 251, and 391.
-- Each repeated order ID occurs exactly twice.
-- A total of 10 records are associated with repeated IDs.

-- Business Implications:
-- If these records are erroneous duplicates, they may
-- inflate revenue, profit, and quantity sold.
-- Repeated order IDs may also represent legitimate
-- transactions containing multiple products.

-- Recommended Actions:
-- Investigate repeated order IDs at the record level.
-- Assess exact duplicates across all columns.
-- Confirm the intended grain of the dataset before
-- removing records or enforcing uniqueness.

---- Duplicate Count ----

with duplicate_cte as 

(

select 
	*, 
	row_number() over
	(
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
			store_location
		order by order_id
	) as row_num
	
from retail_sales_project.retail_sales

)

select *
from duplicate_cte
where row_num > 1
;

-- Findings:
-- Five additional exact duplicate records were identified
-- across all 11 columns.
-- Affected order IDs: 8, 66, 122, 251, and 391.
-- All previously identified repeated order IDs
-- correspond to exact duplicate records.
-- Exact duplicates account for 18 additional units sold.

-- Business Implications:
-- Retaining erroneous duplicate records may overstate
-- revenue, profit, cost of goods sold, and quantity sold.
-- Duplicate records may also distort product and
-- store-level performance metrics.

-- Recommended Actions:
-- Remove the five additional duplicate records during
-- Phase 3, assuming they are confirmed ingestion errors.
-- Retain one occurrence of each identical record.
-- Validate record counts and order ID uniqueness
-- following deduplication.
-- Preserve the original raw dataset.


---- potential business duplicates ----

with duplicate_cte1 as 

(

select 
	*, 
	row_number() over
	(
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
			store_location
	
	) as row_num
	
from retail_sales_project.retail_sales

),

duplicate_cte2 as 

(

select 
	*,
	row_number() over
	(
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
			store_location
		order by order_id
	
	) as business_row_num
	
from duplicate_cte1
where row_num = 1
	


)

select * 
from duplicate_cte2
where business_row_num  > 1
order by order_id asc
;

-- Findings:
-- No potential business duplicates were identified
-- after temporarily excluding exact duplicate records.
-- No transactions with different order IDs had
-- identical values across all 10 non-ID columns.

-- Business Implications:
-- No evidence of duplicated transactions under
-- different order IDs was identified by this assessment.

-- Recommended Actions:
-- Remove only the five confirmed exact duplicates
-- during Phase 3, assuming they are ingestion errors.
-- Reassess potential business duplicates following
-- text standardization and whitespace removal.


---- Null Values ----


select 
	column_name, 
	count(*) as total_records,
	count(*) filter (where column_value is null) as null_count,
	round(count(*) filter (where column_value is null) * 100.0 / count(*),2) as null_percentage
from retail_sales_project.retail_sales t
cross join lateral
	jsonb_each_text(to_jsonb(t))
	j(column_name, column_value)
group by column_name
order by null_percentage desc, column_name asc 
;

-- Findings:
-- The dataset contains 500 records across 11 columns.
-- All 5,500 individual field values were assessed.
-- No SQL NULL values were identified.
-- All columns have a NULL percentage of 0.00%.

-- Business Implications:
-- No missing data caused by SQL NULL values was identified.
-- However, empty strings and placeholder values may
-- still represent missing business information.

-- Recommended Actions:
-- No NULL value treatment is currently required.
-- Assess empty strings, whitespace-only values,
-- and placeholder values.
-- Reassess completeness following data standardization.

---- missing values ----

select 
	column_name, 
	count(*) as total_records,
	count(*) filter (where lower(trim(column_value)) in ('','unknown' )) as missing_count,
	round(count(*) filter (where lower(trim(column_value)) in ('','unknown' )) * 100.0 / count(*),2) as missing_percentage
from retail_sales_project.retail_sales t
cross join lateral
	jsonb_each_text(to_jsonb(t))
	j(column_name, column_value)
group by column_name
order by missing_percentage desc, column_name asc 
;

-- Findings:
-- Six records contain blank or unknown payment methods.
-- Payment method has a missing value rate of 1.20%.
-- No blank or unknown values were identified in the
-- remaining 10 columns.
-- Overall dataset completeness is approximately 99.89%
-- under the current missing value assessment criteria.

-- Business Implications:
-- Missing payment methods may affect payment method
-- distribution and customer payment preference analysis.
-- Removing these transactions could unnecessarily
-- reduce reported revenue and sales volume.

-- Recommended Actions:
-- Retain records with missing payment methods.
-- Standardize missing payment methods during Phase 3.
-- Do not impute payment methods without supporting data.
-- Reassess completeness after deduplication and cleaning.

-- Limitations:
-- Blank strings and unknown values were counted together.
-- Other potential placeholder values were not assessed.

---- Whitespace and Formatting Assessment ----

select 
	column_name, 
	count(*) as total_records,
	count(*) filter (where column_value <> (trim(column_value))) as whitespace_count,
	round(count(*) filter (where column_value <> (trim(column_value))) * 100.0 / count(*),2) as whitespace_percentage
from retail_sales_project.retail_sales t
cross join lateral
	jsonb_each_text(to_jsonb(t))
	j(column_name, column_value)
group by column_name
order by whitespace_percentage desc, column_name asc 
;

-- Findings:
-- Two of the 11 columns contain leading or trailing spaces.
-- Store_location contains 4 affected values (0.80%).
-- Product_name contains 3 affected values (0.60%).
-- A total of 7 field values contain whitespace issues.
-- No leading or trailing spaces were identified
-- in the remaining 9 columns.

-- Business Implications:
-- Whitespace inconsistencies may create redundant
-- categories during grouping, filtering, and joins.
-- Product and store-level performance metrics
-- may become fragmented.

-- Recommended Actions:
-- Apply TRIM() to affected text columns during Phase 3.
-- Reassess whitespace following standardization.
-- Validate distinct categorical values after cleaning.

-- Limitations:
-- Assessment only detects ordinary leading and
-- trailing spaces, not all forms of whitespace.

---- Categorical Consistency Assessment ----

select 
	column_name, 
	count(*) as total_records,
	count(distinct column_value) as original_distinct,
	count(distinct lower(trim(column_value)))  as normalized_distinct,
	count(distinct column_value) - count(distinct lower(trim(column_value))) as distinct_difference
from retail_sales_project.retail_sales t
cross join lateral
	jsonb_each_text(to_jsonb(t))
	j(column_name, column_value)
where column_name in ('product_category', 'product_name', 'store_location', 'payment_method' )
group by column_name
order by distinct_difference desc, column_name asc 
;

-- Preliminary findings
-- Product category: Capitalization inconsistencies appear to account for three redundant representations, since our previous assessment found no leading or trailing spaces.
-- Store location: Three redundant representations are identified. Whitespace is a confirmed contributing factor.
-- Product name: Two redundant representations are identified. Whitespace is also a confirmed contributing factor.
-- Payment method: Normalization does not reduce the distinct count. However, the six previously identified missing values still require treatment.

---- Final Categorical Consistency Findings ----

select 
	column_name, 
	lower(trim(column_value)) as normalized_value,
	STRING_AGG(DISTINCT QUOTE_LITERAL(column_value), ' | ') as original_variations,
	count(distinct column_value) as variation_count
from retail_sales_project.retail_sales t
cross join lateral
	jsonb_each_text(to_jsonb(t))
	j(column_name, column_value)
where column_name in ('product_category', 'product_name', 'store_location', 'payment_method' )
group by column_name, normalized_value
having count(distinct column_value) > 1
order by variation_count desc, column_name asc
;

-- Findings:
-- Three of the four categorical columns contain
-- inconsistent representations.
-- Product_category contains three capitalization
-- inconsistencies involving Accessories, Furniture,
-- and Office Supplies.
-- Product_name contains whitespace inconsistencies
-- involving Keyboard and Monitor.
-- Store_location contains whitespace inconsistencies
-- involving Asheville, Greensboro, and Raleigh.
-- Normalization reduces the combined distinct count
-- from 33 to 25, eliminating 8 redundant representations.
-- No redundant payment method representations
-- were identified through normalization.
-- Detailed variation counts reconcile with the
-- previous distinct count assessment.

-- Business Implications:
-- Inconsistent categorical values may fragment
-- revenue, profit, and sales volume aggregations.
-- These inconsistencies may also create redundant
-- dashboard categories and unreliable filters.

-- Recommended Actions:
-- Standardize product categories using title case.
-- Remove leading and trailing spaces from product
-- names and store locations.
-- Address missing payment methods separately.
-- Validate distinct counts following standardization.

-- Limitations:
-- Assessment detects capitalization and ordinary
-- whitespace inconsistencies.
-- Spelling errors, abbreviations, and synonymous
-- categories are not detected by this approach.

---- Baseline Statistics ----


select 
	column_name, 
	min(column_value::NUMERIC) as min, 
	max(column_value::NUMERIC) as max,
	ROUND(AVG(column_value::NUMERIC), 2) AS mean,
	ROUND(
    (PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY column_value::NUMERIC
    ))::NUMERIC, 2
) AS median,
	round(STDDEV_POP(column_value::NUMERIC),2) as std_dev
from retail_sales_project.retail_sales t
cross join lateral
	jsonb_each_text(to_jsonb(t))
	j(column_name, column_value)
where column_name in ('quantity', 'unit_price', 'unit_cost', 'discount_percent')
group by column_name
order by column_name
;
	
-- Findings:
-- Quantity ranges from 1 to 5 units, with a mean
-- of 3.04 and a median of 3.00.
-- Discount percentages range from 0% to 20%.
-- Unit prices range from $6.00 to $799.00.
-- Unit costs range from $2.00 to $530.00.
-- Unit price and unit cost have substantially higher
-- means than medians, suggesting right-skewed distributions.
-- No negative or zero quantities, prices, or costs
-- were identified through descriptive statistics.
-- No discounts outside the 0-100% range were identified.

-- Business Implications:
-- High variability in prices and costs may reflect
-- differences in product types and pricing structures.
-- Median values may better represent typical prices
-- and costs when distributions are right-skewed.
-- Extreme values may disproportionately influence
-- average-based performance metrics.

-- Recommended Actions:
-- Explicitly validate numeric business rules.
-- Assess potential outliers using the IQR method.
-- Investigate unusual values at the product level.
-- Retain legitimate high-value transactions.

-- Limitations:
-- Statistics include the five known exact duplicates.
-- Mean and median comparisons alone do not confirm
-- distribution skewness or identify erroneous outliers.


---- Invalid values ----

select 
	column_name,
	count(*) as total_records,
	count(*) filter (
		where 
			(column_name in ('quantity', 'unit_price', 'unit_cost') 
				and column_value::numeric <= 0) 
		or (column_name = ('discount_percent') 
				and column_value::numeric not between 0 and 100)
				
					) as invalid_count,
	round(count(*) filter (
		where 
			(column_name in ('quantity', 'unit_price', 'unit_cost') 
				and column_value::numeric <= 0) 
		or (column_name = ('discount_percent') 
				and column_value::numeric not between 0 and 100)
				
					) * 100.0 / count(*),2) as invalid_percentage
from retail_sales_project.retail_sales t
cross join lateral
	jsonb_each_text(to_jsonb(t))
	j(column_name, column_value)
where column_name in ('quantity', 'unit_price', 'unit_cost', 'discount_percent')
group by column_name
order by column_name
;

-- All discount percentages fall within 0-100%.
-- Results reconcile with descriptive statistics.

-- Business Implications:
-- No individual numeric range violations were
-- identified that could directly compromise
-- revenue, cost, or sales volume calculations.
-- Valid numeric ranges do not guarantee accurate
-- values or consistent relationships between fields.

-- Recommended Actions:
-- No numeric range corrections are currently required.
-- Consider implementing CHECK constraints in the
-- final cleaned table.
-- Proceed with statistical outlier detection.
-- Assess cross-field business logic separately.

-- Limitations:
-- Validation is based on proposed business rules.
-- Assessment includes known exact duplicates.
-- Valid numeric values may still contain anomalies.

---- Statistical outlier detection ----

with quartile_ranges as (
	select 
		column_name,
		PERCENTILE_CONT(0.25) within group (order by column_value::numeric) as q1,
		PERCENTILE_CONT(0.75) within group (order by column_value::numeric) as q3
	from retail_sales_project.retail_sales t
	cross join lateral
		jsonb_each_text(to_jsonb(t))
		j(column_name, column_value)
	where column_name in ('quantity', 'unit_price', 'unit_cost', 'discount_percent')
	group by column_name
)

select *, q3 - q1 as iqr
from quartile_ranges
order by iqr desc, column_name
;

-- Findings:
-- Unit price has an IQR of 177.00.
-- Unit cost has an IQR of 109.00.
-- Discount percentage has an IQR of 15.00 percentage points.
-- Quantity has an IQR of 2 units.
-- Unit price and unit cost exhibit long upper ranges
-- relative to their central distributions.

-- Business Implications:
-- Higher-priced products may contribute substantially
-- to variability in revenue and cost metrics.
-- Potential statistical outliers require further
-- investigation before any cleaning decisions.

-- Recommended Actions:
-- Calculate lower and upper outlier boundaries
-- using the 1.5 IQR method.
-- Investigate observations outside these boundaries.
-- Retain legitimate high-value products.
	
---- outlier boundaries ----

with quartile_ranges as (
	select 
		column_name,
		PERCENTILE_CONT(0.25) within group (order by column_value::numeric) as q1,
		PERCENTILE_CONT(0.75) within group (order by column_value::numeric) as q3
	from retail_sales_project.retail_sales t
	cross join lateral
		jsonb_each_text(to_jsonb(t))
		j(column_name, column_value)
	where column_name in ('quantity', 'unit_price', 'unit_cost', 'discount_percent')
	group by column_name
)

select 
	*, 
	q3 - q1 as iqr, 
	q1 - 1.5 * (q3 - q1) as lower_bounds, 
	q3 + 1.5 * (q3 - q1) as upper_bounds
from quartile_ranges
order by column_name
;

-- Findings:
-- Outlier boundaries were calculated for all four
-- numeric fields using the 1.5 IQR method.
-- Discount percentage and quantity remain within
-- their respective statistical boundaries.
-- Unit cost exceeds its upper boundary of 278.50,
-- with an observed maximum of 530.00.
-- Unit price exceeds its upper boundary of 454.50,
-- with an observed maximum of 799.00.
-- No lower-bound outliers are indicated.

-- Business Implications:
-- High-value products may disproportionately
-- influence average-based financial metrics.
-- Statistical outliers may represent legitimate
-- differences in product pricing and costs.

-- Recommended Actions:
-- Quantify observations outside the IQR boundaries.
-- Investigate flagged observations at the product level.
-- Do not remove outliers without business justification.

-- Limitations:
-- Boundaries are calculated across all products.
-- Product-specific pricing differences are not considered.
-- Statistics include previously identified exact duplicates.


---- Statistical Outlier Results ----

with numeric_values as(
	select 
		column_name,
		column_value::numeric as numeric_value
	from retail_sales_project.retail_sales t
	cross join lateral
		jsonb_each_text(to_jsonb(t))
		j(column_name, column_value)
	where column_name in ('quantity', 'unit_price', 'unit_cost', 'discount_percent')
	
	
),

quartile_ranges as (
	select 
		column_name,
		PERCENTILE_CONT(0.25) within group (order by numeric_value) as q1,
		PERCENTILE_CONT(0.75) within group (order by numeric_value) as q3
	from numeric_values
	group by column_name
),

outlier_boundaries as (

select *, 
	q3 - q1 as iqr, 
	q1 - 1.5 * (q3 - q1) as lower_bounds, 
	q3 + 1.5 * (q3 - q1) as upper_bounds 
from quartile_ranges

)

select 
o.column_name,
count(*) as total_records,
count(*) filter (where numeric_value NOT BETWEEN lower_bounds AND upper_bounds) as outlier_count,
round(count(*) filter (where numeric_value NOT BETWEEN lower_bounds AND upper_bounds) * 100.0 / count(*),2) as outlier_percentage
from outlier_boundaries as o
inner join numeric_values as n
on o.column_name = n.column_name
group by o.column_name
order by outlier_percentage desc, o.column_name asc
;

-- Findings:
-- A total of 2,000 numeric observations were assessed
-- using the 1.5 IQR method.
-- Unit_cost contains 52 statistical outliers (10.40%).
-- Unit_price contains 52 statistical outliers (10.40%).
-- No outliers were identified in quantity or discount_percent.
-- A total of 104 outlier field values were identified,
-- representing 5.20% of assessed numeric observations.
-- All identified outliers exceed their upper boundaries.

-- Business Implications:
-- High-value products may influence average-based
-- revenue and cost metrics.
-- Identical outlier counts for unit price and unit cost
-- suggest a potential relationship between flagged values.
-- Statistical outliers do not necessarily represent
-- erroneous transactions.

-- Recommended Actions:
-- Investigate flagged transactions at the product level.
-- Determine whether price and cost outliers occur
-- within the same records.
-- Validate pricing consistency within individual products.
-- Retain legitimate high-value transactions.

-- Limitations:
-- Outlier boundaries are calculated across all products.
-- The assessment includes known exact duplicates.
-- Outlier counts represent field values rather than
-- unique transactions.

---- identify affected outlier products ----

select order_id, product_name, product_category, unit_price, unit_cost
from retail_sales_project.retail_sales
where unit_price > 454.50
or unit_cost > 278.50
order by product_name
;

-- Findings:
-- All 52 flagged records belong to the Laptop product
-- within the Electronics category.
-- All flagged records have a unit price of 799.00
-- and a unit cost of 530.00.
-- Unit price and unit cost outliers occur within
-- the same 52 records.
-- Outlier investigation reconciles with the
-- previous IQR assessment.
-- Laptop unit gross profit before discounts is 269.00.

-- Business Implications:
-- Statistical outliers appear to reflect legitimate
-- differences in product pricing rather than errors.
-- Removing these records could materially understate
-- revenue, profit, and electronics sales performance.

-- Recommended Actions:
-- Retain all 52 flagged records.
-- Validate pricing and cost consistency across products.
-- Avoid removing observations solely because they
-- exceed statistical outlier boundaries.

-- Limitations:
-- Pricing accuracy has not been independently
-- verified against an external product catalog.

---- Product-Level Pricing Consistency Results ----

select 
	lower(trim(product_name)) as cleaned_product_name, 
	count(*) as total_records,
	count(distinct unit_price) as distinct_prices,
	count(distinct unit_cost) as distinct_costs,
	min(unit_price) as min_price,
	max(unit_price) as max_price,
	min(unit_cost) as min_cost,
	max(unit_cost) as max_cost
from retail_sales_project.retail_sales
group by cleaned_product_name
order by cleaned_product_name
;

-- Findings:
-- A total of 12 normalized products were assessed
-- across 500 records.
-- All products have exactly one distinct unit price
-- and one distinct unit cost.
-- Minimum and maximum prices are identical within
-- each product group.
-- Minimum and maximum costs are identical within
-- each product group.
-- All 52 laptop records have a consistent unit price
-- of 799.00 and unit cost of 530.00.
-- Results reconcile with previous categorical
-- and statistical outlier assessments.

-- Business Implications:
-- Consistent product pricing supports reliable
-- revenue, cost, and profitability calculations.
-- Laptop outliers appear to reflect legitimate
-- product-level pricing differences rather than
-- inconsistent transaction values.

-- Recommended Actions:
-- Retain all existing unit prices and unit costs.
-- Retain the 52 statistically flagged laptop records.
-- No product-level pricing corrections are recommended
-- based on the current assessment.

-- Limitations:
-- Internal pricing consistency does not independently
-- establish pricing accuracy.
-- No external product catalog is available for validation.
-- Assessment includes previously identified duplicates.

---- Phase 2.7 — Date Validity and Consistency -----

---- Phase 2.7.1 — Date Range and Validity -----

select 
	count(*) as total_records, 
	min(order_date) as earliest_date,
	max(order_date) as latest_date,
	count(distinct order_date) as distinct_dates, 
	count(*) filter (where order_date > current_date) as future_date_count,
	COUNT(*) FILTER (
    WHERE order_date NOT BETWEEN
        DATE '2025-01-01' AND DATE '2025-12-31'
) AS outside_period_count
from retail_sales_project.retail_sales
;

-- Findings:
-- All 500 records were assessed for date validity.
-- Earliest transaction date: 2025-01-01.
-- Latest transaction date: 2025-12-31.
-- A total of 259 distinct transaction dates were identified.
-- No future-dated transactions were identified.
-- No transactions fall outside the expected 2025
-- reporting period.
-- Transaction dates cover 70.96% of calendar days,
-- leaving 106 days without recorded transactions.

-- Business Implications:
-- Transaction dates support annual and monthly
-- performance analysis for 2025.
-- Days without recorded transactions may affect
-- daily sales averages and time-series analysis.

-- Recommended Actions:
-- Retain existing transaction dates.
-- Assess monthly transaction distribution.
-- Investigate potential gaps in date coverage.

-- Limitations:
-- The expected reporting period is assumed to be 2025.
-- Days without transactions do not necessarily
-- indicate missing data.
-- Assessment includes known exact duplicates.	
	
---- Phase 2.7.2 — Monthly Record Distribution ----

select 
	date_trunc('month', order_date)::date as month, 
	count(*) as total_records,
	count(distinct order_id) as distinct_orders,
	count(distinct order_date) as active_days,
	round(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(),2)  as record_percentage
from retail_sales_project.retail_sales
group by month
order by month
;

-- Findings:
-- All 12 months of 2025 contain transaction records.
-- Monthly record counts range from 35 to 55.
-- May has the highest record count of 55 (11.00%).
-- January, April, and July have the lowest record
-- counts of 35 each (7.00%).
-- Monthly active days range from 20 to 25.
-- Monthly totals reconcile to 500 records,
-- 495 distinct orders, and 259 active days.
-- Five additional duplicate records are distributed
-- across March, September, October, and December.
-- Results reconcile with previous assessments.

-- Business Implications:
-- Complete monthly coverage supports monthly
-- financial reporting and trend analysis.
-- Duplicate records may inflate financial metrics
-- in the four affected months.
-- No obvious monthly coverage gaps were identified.

-- Recommended Actions:
-- Retain the existing transaction dates.
-- Remove confirmed erroneous duplicates during Phase 3.
-- Investigate daily date coverage.
-- Revalidate monthly totals following data cleaning.

-- Limitations:
-- Monthly record counts do not measure revenue
-- or profitability performance.
-- One year of data is insufficient to establish
-- recurring seasonal patterns.
-- Complete monthly coverage does not guarantee
-- complete daily transaction collection.	
	
	
---- Phase 2.7.3 — Date Coverage and Potential Gaps ----

with calendar_dates as (
	select 
		generate_series (
			DATE '2025-01-01',
    		DATE '2025-12-31',
    		INTERVAL '1 day'
		)::DATE AS calendar_date

),

transaction_dates as (

select distinct order_date
from retail_sales_project.retail_sales

)

select calendar_date
from calendar_dates 
left join transaction_dates 
on calendar_date = order_date
where order_date is null
order by calendar_date
;

-- Findings:
-- Generated all 365 calendar dates for 2025.
-- Identified 106 dates without recorded transactions.
-- A total of 259 dates contain recorded transactions.
-- Active date coverage is 70.96%.
-- Dates without transactions account for 29.04%.
-- Results reconcile with the previous date assessment.

-- Business Implications:
-- Dates without transactions may affect daily
-- averages and time-series analysis.
-- Calendar tables can support continuous time-based
-- reporting in SQL and Power BI.

-- Recommended Actions:
-- Retain existing transaction dates.
-- Do not fabricate transactions for inactive dates.
-- Consider creating a calendar dimension during
-- the data modeling phase.

-- Limitations:
-- No store operating schedules or external transaction
-- records are available to verify daily completeness.
-- Dates without transactions are not confirmed errors.

---- Phase 2.8 — Business Logic and Financial Validation ----

-- Objective: 
	-- Determine whether relationships between numeric fields 
	-- are financially reasonable and consistent with expected retail business operations.
	
---- Phase 2.8.1 — Unit Price versus Unit Cost ----	
	
select 
	count(*) as total_records,
	count(*) filter (where unit_price > unit_cost) as above_cost_count,
	count(*) filter (where unit_price = unit_cost) as equal_cost_count,
	count(*) filter (where unit_price < unit_cost) as below_cost_count,
	round(count(*) filter (where unit_price < unit_cost) * 100.0 / count(*),2) as below_cost_percentage
from retail_sales_project.retail_sales
;

-- Findings:
-- All 500 records were assessed.
-- All records have a unit price greater than unit cost.
-- No records are priced at or below unit cost.
-- Below-cost percentage is 0.00%.
-- Results reconcile with the product-level
-- pricing consistency assessment.

-- Business Implications:
-- All transactions generate positive gross profit
-- before discounts.
-- Discounts may reduce or eliminate profitability.

-- Recommended Actions:
-- Retain existing unit prices and unit costs.
-- Evaluate profitability after applying discounts.
-- No pricing corrections are currently recommended.

-- Limitations:
-- Assessment excludes discounts and operating expenses.
-- Results include previously identified exact duplicates.

---- Phase 2.8.2 — Revenue and Discount Calculations ----


select 
	order_id,
	product_name,
	quantity,
	unit_price,
	unit_cost,
	discount_percent,
	quantity * unit_price as gross_revenue,
	(quantity * unit_price) * (discount_percent / 100) as discount_amount,
	(quantity * unit_price) - ((quantity * unit_price) * (discount_percent / 100)) as net_revenue,
	quantity * unit_cost as COGS,
	((quantity * unit_price) - ((quantity * unit_price) * (discount_percent / 100))) - (quantity * unit_cost) as gross_profit
	from retail_sales_project.retail_sales
	order by product_name
	

	
