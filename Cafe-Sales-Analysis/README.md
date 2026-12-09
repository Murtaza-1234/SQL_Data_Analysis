# Cafe Sales Analysis

A MySQL project focused on cleaning and exploring café transaction data. The project transforms a messy sales dataset into a more analysis-ready table and uses SQL queries to investigate sales performance and customer transaction patterns.

## Project Structure

```text
Cafe-Sales-Analysis/
├── 01_data_cleaning.sql
├── 02_exploratory_data_analysis.sql
└── README.md
```

## Dataset

The dataset contains 10,000 café transactions with the following columns:

- Transaction ID
- Item
- Quantity
- Price Per Unit
- Total Spent
- Payment Method
- Location
- Transaction Date

## Tools Used

- **MySQL** — data cleaning, transformation, and exploratory analysis
- **SQL** — filtering, aggregation, joins/CTEs, and window-function-based analysis

## Workflow

Run the SQL scripts in this order:

1. **`01_data_cleaning.sql`**
   - Inspects and prepares the raw café sales data.
   - Handles blank, `ERROR`, and `UNKNOWN` values.
   - Converts fields to appropriate data types.
   - Recalculates transaction totals where possible.
   - Handles unrecoverable missing values and prepares the cleaned table.

2. **`02_exploratory_data_analysis.sql`**
   - Explores overall sales and revenue.
   - Examines item-wise performance.
   - Analyses sales by location and payment method.
   - Looks at monthly sales trends.
   - Uses SQL aggregations, CTEs, and window functions to derive insights.

## Database Tables

The project uses the database `cafe_project` and works with:

- `dirty_cafe_sales` — raw source table.
- `cleaned_cafe_sales` — cleaned table used for analysis.

Make sure the database and raw table are available in your MySQL environment before running the scripts.

## How to Run

1. Open MySQL Workbench or your preferred MySQL client.
2. Select or create the `cafe_project` database.
3. Load the raw dataset into the `dirty_cafe_sales` table using the column structure listed above.
4. Execute `01_data_cleaning.sql`.
5. Execute `02_exploratory_data_analysis.sql`.

## Project Goal

The goal is to demonstrate an end-to-end SQL workflow: taking raw transactional data, improving its quality, and using exploratory queries to understand café sales patterns.
