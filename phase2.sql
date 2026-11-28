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



