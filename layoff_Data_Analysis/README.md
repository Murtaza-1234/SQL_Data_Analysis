# 🌍 Global Layoffs — SQL Data Cleaning & Exploratory Analysis
### MySQL | Data Quality | CTEs | Window Functions

An end-to-end SQL project exploring company layoffs across industries, countries, funding stages, and time. The project starts by preparing a staging copy of the raw dataset, then uses exploratory queries to identify patterns in workforce reductions.

> **Project focus:** turn inconsistent raw records into a structured dataset, then use SQL to investigate where, when, and across which sectors layoffs occurred.

---

## Project overview

This project is organized into two phases:

1. **Data cleaning** — preserve the source table, identify duplicate records, standardize text values, convert dates, and handle missing or blank industry information where possible.
2. **Exploratory data analysis (EDA)** — summarize layoffs by company, industry, country, year, month, and company stage; calculate rolling totals; and rank companies by yearly layoffs.

The scripts use MySQL features such as Common Table Expressions (CTEs), joins, aggregate functions, and window functions.

## Questions explored

- Which companies recorded the largest total layoffs?
- Which records show a 100% workforce layoff?
- Which industries and countries had the highest reported layoffs?
- How did layoffs change year by year?
- How did monthly layoffs accumulate over time?
- Which company stages recorded the largest totals?
- Which companies ranked among the top five by layoffs in each year?

## Dataset

The SQL workflow expects a source table named `layoffs` with these fields:

| Column | Description |
|---|---|
| company | Company name |
| location | City or region |
| industry | Business sector |
| total_laid_off | Number of employees laid off |
| percentage_laid_off | Share of workforce laid off |
| date | Layoff announcement date |
| stage | Company funding/business stage |
| country | Country |
| funds_raised_millions | Reported funding amount in millions |

The source dataset is not included in this project folder. Load it into MySQL as `layoffs` before running the cleaning script.

## Tools & SQL concepts

- **MySQL 8.0+**
- Staging tables created with `CREATE TABLE ... LIKE`
- Duplicate detection using `ROW_NUMBER()`
- Text standardization with `TRIM()` and conditional updates
- Date parsing with `STR_TO_DATE()`
- Missing-value investigation and self-join updates
- Aggregations with `SUM()`, `MIN()`, and `MAX()`
- CTEs for readable multi-step analysis
- Window functions: `ROW_NUMBER()`, `DENSE_RANK()`, and cumulative `SUM() OVER()`

## Project structure

```text
layoff_Data_Analysis/
├── Data_Cleaning.sql
├── Exploratory_Data_Analysis.sql
└── README.md
```

## Phase 1 — Data cleaning

The cleaning script:

- Creates `layoffs_staging` as a working copy of the source table.
- Uses `ROW_NUMBER()` to identify repeated records based on the available business fields.
- Builds `layoffs_staging2` with a row-number column and removes records ranked after the first occurrence.
- Trims company names and standardizes selected industry values, including Crypto-related labels.
- Standardizes country text by removing a trailing period in the United States value.
- Converts text dates into MySQL `DATE` values.
- Investigates rows where both layoff count and layoff percentage are missing.
- Uses a self-join to populate missing industry values when another record for the same company has a known industry.

The script keeps staging tables so the cleaning process can be inspected. Review the SQL and source data before re-running it in an existing database, because its table-creation statements assume the staging tables do not already exist.

## Phase 2 — Exploratory data analysis

The EDA script explores:

- Maximum reported layoff count and percentage.
- Companies with 100% reported layoffs, ordered by funding raised.
- Total layoffs by company.
- Earliest and latest dates in the dataset.
- Layoffs by industry, country, year, and company stage.
- Monthly layoff totals.
- Cumulative monthly layoffs using a rolling total.
- Top five companies by total layoffs for each year using `DENSE_RANK()`.

These queries are intended to reveal patterns in the available records. They do not, by themselves, establish the cause of layoffs or represent a complete measure of unemployment.

## How to run

### 1. Create/select your database

Use your MySQL database and load the source CSV into a table named `layoffs` with the columns listed in the Dataset section.

### 2. Run the cleaning script first

Execute:

`Data_Cleaning.sql`

This creates the staging tables `layoffs_staging` and `layoffs_staging2`.

### 3. Run the EDA script

Once `layoffs_staging2` is prepared, execute:

`Exploratory_Data_Analysis.sql`

The EDA queries read from `layoffs_staging2`.

## Repository contents

| File | Purpose |
|---|---|
| `Data_Cleaning.sql` | Staging, duplicate handling, standardization, date conversion, and missing-industry handling |
| `Exploratory_Data_Analysis.sql` | Company, industry, country, year, month, stage, rolling-total, and ranking analysis |
| `README.md` | Project documentation and execution guide |

## Scope & limitations

- The source CSV is not currently included in this folder; the SQL scripts expect a preloaded `layoffs` table.
- The cleaning script reflects the operations currently present in the SQL file; it should not be interpreted as a fully automated production data pipeline.
- The EDA summarizes the records available in the source dataset. Missing values and dataset coverage can affect comparisons.
- No specific totals or rankings are claimed in this README because those results must be generated from the dataset in the user's MySQL environment.

## Learning reference

This project was developed as a SQL learning project, with **Alex The Analyst's SQL tutorial** as the learning reference.

---

*Built to practise practical SQL data cleaning, exploratory analysis, and analytical thinking.*
