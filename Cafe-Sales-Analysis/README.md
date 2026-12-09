# ☕ Cafe Sales Analysis
### MySQL | Data Cleaning | Exploratory Data Analysis

A SQL portfolio project that takes a messy café transaction dataset and turns it into a cleaner, analysis-ready table, then explores sales performance across products, payment methods, locations, and time.

> **Project focus:** data quality first, business questions second. The goal is not just to write queries, but to make the data reliable enough to support meaningful analysis.

---

## Overview

The project works with **10,000 café transactions** containing transaction details, item information, quantities, prices, payment methods, locations, and transaction dates.

The workflow is split into two stages:

1. **Data cleaning** — inspect the raw data, standardize inconsistent values, handle missing information, validate numeric/date fields, and create a cleaned table.
2. **Exploratory analysis** — use SQL aggregations, CTEs, and window functions to examine revenue, product demand, payment preferences, location performance, and monthly trends.

## Questions explored

- What is the overall revenue and average transaction value?
- Which products sell the most by quantity?
- Which products contribute the most revenue?
- How do revenue and transaction counts vary by payment method?
- Which locations generate the highest known-location revenue?
- What do monthly revenue and cumulative sales trends look like?
- Which products perform best within each location or month?

## Dataset

The raw dataset contains **10,000 rows** and these eight fields:

| Column | Description |
|---|---|
| Transaction ID | Unique transaction identifier |
| Item | Café product purchased |
| Quantity | Number of units |
| Price Per Unit | Price for one unit |
| Total Spent | Transaction amount |
| Payment Method | Payment type used |
| Location | Transaction location |
| Transaction Date | Date of the transaction |

The SQL scripts expect the raw data to be loaded into a MySQL table named `dirty_cafe_sales`. The dataset itself is not included in this project folder.

## Tools & SQL concepts

- **MySQL 8.0+**
- Data type conversion and schema modification
- `UPDATE`, `DELETE`, `ALTER TABLE`, `CASE`
- Aggregations: `SUM()`, `AVG()`, `COUNT()`
- Common Table Expressions (CTEs)
- Window functions: `ROW_NUMBER()`, `RANK()`, `SUM() OVER()`
- Date functions and data-quality validation

## Project structure

```text
Cafe-Sales-Analysis/
├── 01_data_cleaning.sql
├── 02_exploratory_data_analysis.sql
└── README.md
```

## Data preparation approach

The cleaning script creates a working copy rather than modifying the raw source table. It then:

- Renames columns to consistent SQL-friendly names.
- Trims text and standardizes category casing.
- Converts blank, `ERROR`, and `UNKNOWN` placeholders to missing values before applying field-specific handling.
- Checks repeated transaction IDs and retains the most complete record for each repeated ID.
- Converts quantity, price, total, and date fields to appropriate data types.
- Recovers missing values only when the available data supports a defensible calculation or unambiguous mapping.
- Recalculates `total_spent` when quantity and unit price are available.
- Removes records with at least two unrecoverable missing values among the core transaction fields.
- Labels missing payment methods and locations as `UNKNOWN`.
- Runs final checks for missing values, duplicate IDs, and arithmetic consistency.

**Important:** missing item names and transaction dates may remain NULL when they cannot be reliably inferred. The analysis script also excludes unknown locations from location comparisons and missing dates from time-based analysis. Those subtotals therefore may not equal overall revenue.

## How to run

### 1. Prepare the database

Create the database and load the source CSV into a table named `dirty_cafe_sales`, with the eight columns listed above.

```sql
CREATE DATABASE cafe_project;
USE cafe_project;
```

### 2. Run data cleaning

Open and execute:

`01_data_cleaning.sql`

This creates or rebuilds `cleaned_cafe_sales` from `dirty_cafe_sales`.

### 3. Run exploratory analysis

After the cleaned table has been created, execute:

`02_exploratory_data_analysis.sql`

The analysis queries use `cleaned_cafe_sales`.

## Repository contents

| File | Purpose |
|---|---|
| `01_data_cleaning.sql` | Data preparation, cleaning rules, and validation checks |
| `02_exploratory_data_analysis.sql` | Sales, product, payment, location, and time-based analysis |
| `README.md` | Project documentation and run instructions |

## Scope & limitations

- This repository contains the SQL scripts and documentation; it does not currently include the source CSV or exported result tables.
- The scripts are written for MySQL 8.0+.
- Results depend on the source data loaded into `dirty_cafe_sales`.
- No numerical business findings are stated here because the README is intended to document the analysis workflow, not invent results.

---

*Built as a hands-on SQL data cleaning and exploratory analysis project.*
