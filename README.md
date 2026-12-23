# Indian E-Commerce Sales Analytics (PostgreSQL)

A group course project (Introduction to Data Management, Dhirubhai Ambani University) on a **synthetic** Indian e-commerce dataset covering 2023 to 2025.

**Team:** Arham Shah, Priyanshu Madi, Vrinda Teli

## What's inside
- `01_schema.sql`: 9 tables with keys, constraints and indexes
- `02_queries.sql`: 22 analytical queries
- `03_views.sql`: 7 reusable views
- `load_data.py`: loads the CSV files into PostgreSQL

## Key findings (from this synthetic data)
- Delayed deliveries averaged 3.37 stars, against 3.93 for on-time ones.
- Order items discounted above 20% made a loss overall.
- Electronics brought in the most revenue but had only a 0.66% profit margin.

## How to run
1. Download the CSV files from [Kaggle](https://www.kaggle.com/datasets/shiyalkishan01/indian-e-commerce-sales-and-customer-analytics) into a `data/` folder.
2. Install the requirements: `pip install -r requirements.txt`
3. Create the tables (this drops existing tables of the same names): `psql -d your_db -f 01_schema.sql`
4. Set `DATABASE_URL`, then run `python load_data.py`
5. Run the queries and views: `psql -d your_db -f 02_queries.sql` and `psql -d your_db -f 03_views.sql`
