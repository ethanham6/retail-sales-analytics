# Retail Sales | Phase 2 — Data Quality Assessment

**Status:** Assessment complete; remediation and post-cleaning verification pending  
**Source:** `retail_sales_project.retail_sales` | PostgreSQL (Neon), DBeaver  
**Scope:** 500 raw records, 11 columns, January 1–December 31, 2025

## 1. Executive summary

The assessment evaluated structural integrity, uniqueness, completeness, formatting, numerical validity, dates, calculated financial metrics and cross-field relationships. The principal issue is five additional exact duplicate records (1.00% of raw rows). Assuming these copies are erroneous, they inflate net revenue by $2,006.60 and gross profit by $652.60. Six payment method values are blank or unknown, and product names, categories and store locations require standardization. No violations were found under the tested numerical, date, financial or cross-field rules. External accuracy remains unverified. Preserve the raw source and create a separate cleaned output before using financial totals in reporting.

## 2. Dataset and methodology

The observed grain is one product per order, with 495 distinct order IDs and 146 distinct customer IDs. SQL techniques included metadata inspection, ROW_NUMBER over all source columns, conditional aggregation, JSONB-based profiling, normalization with LOWER/TRIM, descriptive statistics, interquartile range (IQR) analysis, date coverage checks, sequential CTEs and financial reconciliation.

| Column | Type |
|---|---|
| order_id | integer |
| order_date | date |
| customer_id | integer |
| product_name | varchar(100) |
| product_category | varchar(50) |
| quantity | integer |
| unit_price | numeric(10,2) |
| unit_cost | numeric(10,2) |
| discount_percent | numeric(5,2) |
| payment_method | varchar(50) |
| store_location | varchar(50) |

All columns are nullable with no defaults; types are suitable for observed values. No raw records were changed during assessment.

## 3. Data quality scorecard

| Dimension | Observed result | Disposition |
|---|---|---|
| Schema | 11 appropriately typed columns | Retain; consider cleaned-table constraints |
| Uniqueness | 5 additional exact copies | Deduplicate subject to grain assumption |
| Completeness | 0 SQL NULLs; 6 blank/unknown payment methods | Standardize missing values |
| Whitespace | 3 product names, 4 store locations | Trim |
| Categorical consistency | Category 7→4, product 14→12, location 7→4 normalized distinct values | Standardize |
| Numerical validity | 0 tested range violations | Retain |
| Statistical outliers | 52 laptop rows flagged in both price and cost | Retain based on internal consistency |
| Dates | 0 future/out-of-period dates; all 12 months present | Retain; coverage caveat |
| Financial validity | 500 positive gross profits; 0 tested violations | Retain formulas; reconcile after cleaning |
| Cross-field relationships | No detected violations under tested rules | Retain |
| External accuracy | No independent source supplied | Unverified |

## 4. Detailed findings

### 2.2 — Uniqueness

Order IDs 8, 66, 122, 251 and 391 each occur twice. All five additional copies match across all 11 fields. Ten raw rows belong to duplicate groups; five are excess copies. After excluding exact copies, no additional matches were detected using the ten non-ID attributes. Repeat that test after standardization. Repeated customer IDs are expected.

### 2.3–2.5 — Completeness and standardization

There are zero SQL NULLs among 5,500 field values. Six payment method values (1.20% of rows) are blank or unknown after normalization, giving 99.89% field completeness under the tested missing-value definition. Do not invent payment methods. Ordinary leading/trailing spaces affect seven field values, not necessarily seven different rows.

| Field | Original distinct | Normalized distinct | Whitespace values |
|---|---:|---:|---:|
| product_category | 7 | 4 | 0 |
| product_name | 14 | 12 | 3 |
| store_location | 7 | 4 | 4 |
| payment_method | 5 | 5 | 0 |

Observed variants include category capitalization (Accessories/accessories, Furniture/furniture, Office Supplies/office supplies), leading spaces on Keyboard and Monitor, and padded Asheville, Greensboro and Raleigh. Distinct counts above describe LOWER/TRIM profiling, not the final missing-value policy.

### 2.6 — Numerical validity and outliers

| Field | Min | Max | Mean | Median | Population SD |
|---|---:|---:|---:|---:|---:|
| quantity | 1 | 5 | 3.04 | 3 | 1.39 |
| unit_price | 6 | 799 | 158.08 | 59 | 230.15 |
| unit_cost | 2 | 530 | 98.17 | 28 | 154.00 |
| discount_percent | 0 | 20 | 7.17 | 5 | 7.40 |

No nonpositive quantities, prices or costs, or discounts outside 0–100%, were detected. IQR flagged 52 unit prices above 454.50 and 52 unit costs above 278.50; all belong to the same 52 laptop rows ($799 price, $530 cost). No quantity or discount outliers were detected. All 12 normalized products have exactly one observed unit price and cost. Retain the laptop records; statistical rarity is not proof of error.

### 2.7 — Date validity and coverage

The observed period is January 1 through December 31, 2025. All twelve months are represented. There are 259 distinct transaction dates and 106 calendar dates without transactions. No future dates or dates outside the assumed 2025 scope were identified. Days with no transactions are not proven missing data because store schedules and source coverage are unknown. Monthly raw counts reconcile to 500 and distinct orders to 495.

### 2.8 — Financial validation

Definitions: gross revenue = quantity × unit price; discount amount = gross revenue × discount_percent / 100; net revenue = gross revenue − discount amount; COGS = quantity × unit cost; gross profit = net revenue − COGS; overall gross margin = SUM(gross profit) / SUM(net revenue) × 100. Preserve intermediate precision and round presentation values only.

All 500 rows have unit price above unit cost and positive gross profit after discounts. No invalid gross revenue, discounts, net revenue or COGS were detected. There are zero negative, above-100% or undefined margins. Transaction margin minimum 17.08%, maximum 66.67%, median 41.33%, arithmetic mean 44.67%. Overall revenue-weighted margin is 33.01%, a difference of 11.66 percentage points from the arithmetic mean. Use the weighted margin for aggregate financial KPIs; higher-revenue records collectively have lower margins. Gross profit excludes operating expenses and taxes.

## 5. Financial impact and reconciliation targets

| Metric | Raw baseline | Additional duplicate contribution | Expected after deduplication |
|---|---:|---:|---:|
| Records | 500 | 5 | 495 |
| Gross revenue | $244,843.00 | $2,264.00 | $242,579.00 |
| Discount amount | $17,466.85 | $257.40 | $17,209.45 |
| Net revenue | $227,376.15 | $2,006.60 | $225,369.55 |
| COGS | $152,322.00 | $1,354.00 | $150,968.00 |
| Gross profit | $75,054.15 | $652.60 | $74,401.55 |
| Weighted gross margin | 33.01% | Not additive | 33.01% |

The duplicate copies contribute 18 units. Relative to expected deduplicated totals, net revenue is overstated by approximately 0.89% and gross profit by 0.88%. The expected overall margin before presentation rounding is approximately 33.0131%. These are projected reconciliation targets, not verified cleaned-table results. The overstatement interpretation assumes erroneous duplicate ingestion.

### 2.9 — Cross-field consistency

All 12 normalized products map to exactly one category. Electronics: 4 products/162 raw rows; Furniture: 3/142; Office Supplies: 3/130; Accessories: 2/66. No conflicting category assignments were found. Order IDs range from 1 to 495 without gaps among distinct IDs; customer IDs range from 1001 to 1150 with 146 observed values. All identifiers satisfy the assumed positive-integer rule. Four possible customer IDs are unrepresented; this is not evidence of missing transactions.

| Customer metric | Result |
|---|---:|
| Unique customers | 146 |
| Distinct orders | 495 |
| Minimum / maximum orders | 1 / 9 |
| Average orders | 3.39 |
| Single-purchase customers | 19 |
| Repeat customers | 127 (86.99%) |
| Single-location customers | 30 |
| Multi-location customers | 116 (79.45%) |
| Customers visiting all four locations | 18 |
| Distinct products exceeding distinct orders | 0 customers |
| Distinct locations exceeding distinct orders | 0 customers |
| First purchase after last purchase | 0 customers |

Store location belongs at transaction grain, not as a fixed customer attribute. Repeat purchase percentage is not a formal retention rate. First/last dates reflect 2025 observations; the MIN/MAX ordering check is a derived consistency check rather than independent date validation.

## 6. Phase 3 remediation plan

| Priority | Action | Acceptance criterion |
|---|---|---|
| High | Preserve raw source; create separate cleaned output | Raw count remains 500 |
| High | Remove excess exact copies using all 11 original columns | 495 rows; zero exact duplicates; 495 unique order IDs |
| Medium | Trim product names and store locations; standardize category case | Zero ordinary leading/trailing whitespace; 12 products, 4 categories, 4 locations |
| Medium | Standardize missing payment values | No blank/unknown variants; explicit missing-value policy documented |
| High | Recheck potential duplicates after normalization | Investigate any new matches; do not automatically delete legitimate orders |
| High | Recalculate financial metrics | Match section 5 targets if only expected changes occur |
| High | Revalidate numerical, date and relational rules | Zero violations under agreed rules; 146 observed customers |
| Medium | Consider cleaned-table constraints | Unique/non-null order ID and documented validity checks appropriate to grain |

Suggested missing-payment policy: represent unavailable payment methods as SQL NULL in the cleaned data, with an explicit Unknown display label in BI if needed. Confirm the count after deduplication rather than assuming all six raw missing values survive. Retain all other valid source attributes and the 52 high-value laptop rows. Do not infer missing customers, transactions or product classifications.

## 7. Limitations and conclusion

This is an internal assessment of the supplied dataset, not an external audit. No customer master, product catalog, accounting ledger, ingestion logs or store operating calendar was supplied. The one-product-per-order grain, one-category-per-product rule, positive identifiers and financial validity rules are assumed for this project. Missing-value checks cover SQL NULL, empty strings and Unknown; whitespace tests cover ordinary trim spaces. Exact duplicates are presumed erroneous, not independently confirmed. No overall numerical quality score is assigned because no weighting framework was agreed.

Phase 2 is complete within the planned scope. Phase 3 should implement and verify the remediation plan before publishing cleaned financial KPIs. Preserve this report and the assessment SQL as the audit trail for the original data.
