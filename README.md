# Superstore Sales and Profit Analysis: Where Discounts Hurt Profit

I analysed 9,994 retail order lines (2014-2017) from the Superstore dataset to answer one question: **where does the business make money, and where does it lose it?** I used SQL for cleaning and analysis, Excel for PivotTables, and Power BI for the dashboard.

![Dashboard](Dashboard.png)

## Headline finding

The business makes **$2.3M in sales and $286K in profit (12.5% margin)**, but discounts above 20% turn orders into losses.

![Profit margin by discount band](Discount%20band.png)

| Discount band | Profit margin |
|---|---|
| 0% | 29.5% |
| up to 10% | 16.6% |
| 10-20% | 11.6% |
| 20-30% | -10.1% |
| 30-50% | -24.8% |
| over 50% | -119.2% |

About 14% of order lines are discounted by more than 20%, and together they lost about **$135K**.

## Other findings

- **Furniture sells but barely profits.** Its margin is 2.5%, against about 17% for Technology and Office Supplies. Tables, Bookcases and Supplies lose money overall.
- **Ten states lose money**, about $98K combined. Texas is the largest loss (about $26K), followed by Ohio, Pennsylvania and Illinois.
- **Sales peak in September, November and December** every year. Sales and profit grew every year from 2014 to 2017.
- **Home Office customers are the most profitable per customer ($408)**, ahead of Corporate ($390) and Consumer ($328).

## How I did it

1. **Cleaned the data (SQL / SQLite).** Dates were stored as text (M/D/YYYY), so I converted them to proper dates. I found and removed one exact duplicate row (9,994 to 9,993 rows, 5,009 distinct orders).
2. **Analysed it (SQL).** Queries for discount bands, categories and sub-categories, regions and states, time trends and customer segments are in [`queries.sql`](queries.sql).

![SQL results](Sql_results.png)

3. **Explored it (Excel).** PivotTables and charts to check patterns from different angles.
4. **Built the dashboard (Power BI).** KPI cards, slicers for year, region and category, and five charts that each state their finding in the title.
5. **Checked the numbers.** Total sales, profit and order count matched across SQL, Excel and Power BI.

## Suggestions from the analysis

- Review discounts above 20%, especially on Binders, Tables and Machines, which account for about 73% of the loss from heavy discounting.
- Look at pricing and costs for Furniture, since even its non-discounted sales earn a thin margin.
- Check the heavily discounted states, such as Texas, Ohio and Pennsylvania, to see why so many lines there are discounted.

## What I checked that did not explain everything

The share of heavily discounted lines was flat by year (about 14%), so it does not explain the dip in margin in 2017. That would need more digging.

## Tools

SQL (SQLite, DB Browser for SQLite), Microsoft Excel, Power BI

## Data

Superstore dataset from Kaggle (9,994 rows, 21 columns). The raw data is not included here.
