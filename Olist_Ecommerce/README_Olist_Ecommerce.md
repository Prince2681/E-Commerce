# Olist E-Commerce: Sustainable Growth, Retention and Experience Analysis

An end-to-end analytics project that loads nine Olist tables into MySQL, validates and models them with SQL views, and uses Python to analyze revenue growth, customer retention, RFM segmentation, and the statistical link between late delivery and customer satisfaction.

---

## Overview

This project follows the workflow of a real analytics engagement, from raw CSV files to business findings. Nine relational CSV files from the Olist marketplace are ingested into a MySQL database using Python. SQL is then used to profile the data, audit quality issues, and build clean, analysis-ready views at order level and order-item level. Finally, a Python notebook connects directly to those views and answers five management objectives covering baseline KPIs, revenue concentration, customer behavior, delivery experience, and recommendations.

The project is built around three layers:

| Layer | Purpose | File |
|---|---|---|
| Ingestion | Load 9 CSV files into MySQL | create_database.py, Database_creation.ipynb |
| Data modeling and validation | Profile, audit, and build SQL views | SQL_EDA.sql |
| Analysis | KPIs, trends, RFM, hypothesis testing | Analysis.ipynb |

---

## Problem Statement

Olist has grown quickly in order volume and customer acquisition, but management has flagged five structural concerns:

1. High one-time buyer churn
2. Revenue concentration across categories and regions
3. Delivery delays hurting customer satisfaction
4. Unclear promotion and payment economics
5. No visibility into long-term customer value

The analysis is organized into five objectives that map to these concerns:

1. Data validation and baseline KPIs: verify table grain, handle missing values cleanly, and establish core business health metrics.
2. Revenue optimization and category/geo performance: analyze monthly growth, Pareto concentration, freight burden, payment methods, and high-revenue but low-satisfaction categories.
3. Customer behavior and RFM segmentation: measure repeat purchase rate, customer revenue concentration, and build an actionable RFM segmentation.
4. Customer experience and statistical investigation: quantify the impact of delivery delays on review scores using a hypothesis test.
5. Business recommendations: translate findings into prioritized strategies.

---

## Dataset

**Source:** Brazilian E-Commerce Public Dataset by Olist (Kaggle)  
**Period covered:** September 2016 to October 2018  
**Database:** MySQL 8.0, schema named `e-commerce`

| Table | Description |
|---|---|
| olist_orders_dataset | Order status and purchase, approval, carrier, delivery, and estimated delivery timestamps |
| olist_order_items_dataset | Items in each order with price, freight value, product, and seller |
| olist_order_payments_dataset | Payment type, installments, and value per order |
| olist_order_reviews_dataset | Review scores and comments per order |
| olist_customers_dataset | Customer IDs, unique IDs, city, and state |
| olist_products_dataset | Product category and physical dimensions |
| olist_sellers_dataset | Seller city and state |
| olist_geolocation_dataset | Zip code prefix to latitude and longitude |
| product_category_name_translation | Portuguese to English category names |

**Scale after modeling:** 99,441 orders, 112,650 order items, and 103,886 payment records.

Monetary values are in the dataset's native currency, the Brazilian Real. Figures in this README are shown as plain numbers without a currency symbol.

---

## Tools and Technologies

| Tool | Purpose |
|---|---|
| MySQL 8.0 | Data storage, validation queries, and analytical views |
| SQL | Profiling, null audits, CTEs, views, date handling, aggregation |
| Python 3 | Ingestion and analysis |
| Pandas and NumPy | Data manipulation, aggregation, and segmentation |
| SQLAlchemy and PyMySQL | Python to MySQL connection and bulk loading |
| SciPy | Chi-square test of independence |
| Matplotlib and Seaborn | Annotated, presentation-style visualizations |
| Jupyter Notebook | Development and reporting environment |

---

## Methods

**Step 1: Database creation (Python)**
- Connected to MySQL through SQLAlchemy with `pool_pre_ping` enabled and the password captured securely with `getpass`.
- Looped through every CSV in the `data` folder and loaded each one as a table with `to_sql`, using the file name as the table name.

**Step 2: Data validation and modeling (SQL)**
- Checked column data types through `information_schema` and confirmed row counts across all nine tables.
- Audited NULL values in the orders and order items tables using conditional aggregation.
- Reviewed order status distribution and validated delivery timestamps for impossible sequences, such as delivery before carrier pickup.
- Checked for duplicate primary keys in orders, customers, and sellers.
- Built `vw_order_summary`, one row per order, using four CTEs that roll up items, payments, and reviews to order level before joining. This prevents row duplication from one-to-many joins. It also derives `delivery_status` (On Time, Late, Not delivered, Delivery data missing) and a validated `delivery_days` measure.
- Built `vw_product_summary` at item level, joining customers, products, sellers, and the English category translation, with a COALESCE fallback so uncategorized products appear as Unknown.
- Resolved a text-to-datetime issue in the timestamp columns by building `vw_order_summary_fixed`, which parses each column with `STR_TO_DATE` after `TRIM` and `NULLIF`.

**Step 3: Analysis (Python)**
- Loaded the SQL views directly into Pandas and re-validated data types and null counts.
- Defined delivery delay as delivered date minus estimated date, and flagged orders as late when the delay is greater than zero.
- Restricted KPIs to delivered orders, and restricted trend analysis to January 2017 through August 2018 because late 2016 volumes are too small to be meaningful (1, 265, and 1 delivered orders in the first three active months).
- Computed month-over-month growth, average order value, revenue concentration by category and state, and payment method economics.
- Built customer-level features at the `customer_unique_id` grain: first order, last order, frequency, monetary value, and recency.
- Scored customers on Recency (quintiles) and Monetary (quintiles), used a frequency rule that reflects how few customers ever reorder, and mapped them into six business segments.
- Tested the delivery and satisfaction relationship with a chi-square test of independence after grouping review scores into Negative, Neutral, and Positive.
- Wrote the final RFM summary back to MySQL as a `customer_rfm` table.

---

## Key Insights

**Business health**
- 96,478 delivered orders (97.02% of all orders) generated 13.22M in product revenue, with an average order value of 137.04 and an average review score of 4.16.
- Freight charges total 2.20M, which is 16.63% of product revenue, a significant cost burden on customers.

**Growth**
- Monthly revenue grew from 111.8K in January 2017 to a peak of 987.8K in November 2017, close to a 9x increase, with the peak month growing 52.37% over the month before.
- Growth then stalled. By August 2018, monthly revenue was 838.6K, and average order value stayed flat, so growth in 2018 did not come from larger baskets.

**Concentration**
- Health and beauty, watches and gifts, bed bath table, sports and leisure, and computers and accessories are the top five categories by revenue.
- Sao Paulo, Rio de Janeiro, and Minas Gerais together generate about 63% of delivered revenue. Sao Paulo alone contributes 5.07M.
- Freight is a regional barrier. Sao Paulo has the lowest average freight among top states at 17.33, while Bahia pays 29.96.
- Six of the top ten revenue categories score below the 4.16 platform average on reviews: bed bath table (3.92), furniture decor (3.95), computers accessories (3.99), watches gifts (4.07), housewares (4.11), and auto (4.12).

**Payments**
- Credit card accounts for 78.46% of paid value with an average of 3.5 installments, followed by boleto at 17.96%. Voucher and debit card together are under 4%.

**Retention**
- 97.00% of customers (90,557 of 93,358) bought only once. Repeat buyers are just 3.00% of customers and contribute only 5.51% of revenue.
- The top 20% of customers generate 56.6% of product revenue.
- High-value one-time buyers, the Dormant High-Spenders and High-Value Recent segments, represent 37.7% of customers but 71.2% of revenue.

**Delivery and satisfaction**
- The chi-square test returned a statistic of 13,249.82 with a p-value below 0.05, so the null hypothesis is rejected: delivery performance is significantly associated with satisfaction.
- Among late orders, 54.0% receive a negative review, compared with 9.2% of on-time orders.
- Review scores fall sharply once delivery passes the estimated date.

---

## Dashboard / Model / Output

**SQL outputs**
- `vw_order_summary`: one row per order with items, revenue, freight, payments, review score, delivery status, and delivery days.
- `vw_order_summary_fixed`: the same view with robust datetime parsing.
- `vw_product_summary`: one row per order item with customer, product, English category, and seller details.

**Python outputs**
- KPI table covering orders, revenue, freight share, AOV, unique customers, and average review score
- Order status audit with missing delivery date counts
- Three-panel chart of monthly revenue, average order value, and month-over-month growth
- Top 15 category revenue chart highlighting concentration
- Category risk table of high-revenue categories scoring below the platform review average
- State revenue share and average freight comparison
- Payment method summary with installments and review scores
- RFM segment charts showing share of customers against share of revenue
- Contingency table and chi-square result for delivery performance against satisfaction
- Average review score by delay bucket, from early to more than 14 days late
- `customer_rfm` table written back to MySQL for downstream use

**RFM segments**

| Segment | Customers | Share of Customers | Share of Revenue |
|---|---|---|---|
| Dormant High-Spenders | 20,687 | 22.16% | 41.88% |
| High-Value Recent (1x) | 14,520 | 15.55% | 29.33% |
| Hibernating / Lost (1x) | 33,646 | 36.04% | 14.16% |
| Recent One-Time Buyers | 21,704 | 23.25% | 9.12% |
| At-Risk Repeat | 1,592 | 1.71% | 3.04% |
| Champions / Loyal Repeat | 1,209 | 1.30% | 2.47% |

---

## How to Run this Project

**Project structure**

```
olist-ecommerce-analysis
  create_database.py        Script to load all CSVs into MySQL
  Database_creation.ipynb   Notebook version of the loading step
  SQL_EDA.sql               Validation queries and SQL views
  Analysis.ipynb            Main analysis notebook
  data/                     Olist CSV files (not committed)
  README.md
```

**Step 1: Prerequisites**
- MySQL 8.0 running locally
- Python 3.9 or later

**Step 2: Install dependencies**
```bash
pip install pandas numpy matplotlib seaborn scipy sqlalchemy pymysql cryptography notebook
```

**Step 3: Get the data**

Download the Brazilian E-Commerce Public Dataset by Olist from Kaggle and place all nine CSV files inside a folder named `data` in the project root.

**Step 4: Create the database**
```sql
CREATE DATABASE `e-commerce`;
```

**Step 5: Load the tables**
```bash
python create_database.py
```
You will be prompted for your MySQL password. Each table is printed as it is ingested.

**Step 6: Build the views**

Run `SQL_EDA.sql` in your MySQL client. It runs the validation checks and creates `vw_order_summary`, `vw_product_summary`, and `vw_order_summary_fixed`.

**Step 7: Run the analysis**

Open `Analysis.ipynb`, set your own connection details in the `DB_CONFIG` block, and run all cells in order.

```bash
jupyter notebook Analysis.ipynb
```

Do not store your database password in the notebook or commit it to the repository. Read it from an environment variable or `getpass` instead.

---

## Results and Conclusion

Olist's growth story is strong but fragile. Revenue grew almost ninefold through 2017 and then plateaued in 2018, while nearly every customer bought only once. The business is acquiring customers effectively but not bringing them back. Because 97% of customers never reorder, and the one-time buyers who spend the most account for over 70% of revenue, retention is the largest untapped lever.

Delivery performance is the clearest operational driver of dissatisfaction. The statistical test confirms that late delivery is strongly associated with poor reviews, and several of the highest-revenue categories already sit below the platform average rating.

Recommendations that follow from the findings:
- Launch win-back and second-purchase campaigns for the Dormant High-Spenders and High-Value Recent segments, which are the highest-value pool of customers.
- Tighten delivery promises and carrier performance in the high-revenue categories scoring below average, since a late order sharply raises the chance of a negative review.
- Review freight pricing for distant states such as Bahia, where freight is far above the Sao Paulo level and may suppress conversion.
- Encourage repeat purchasing through loyalty incentives, since repeat customers are a very small share of the base.
- Monitor credit card installment behavior, since it carries nearly four fifths of paid value.

---

## Future Work

- Build a Power BI or Tableau dashboard on top of the SQL views for stakeholder reporting
- Add a customer lifetime value model and a repeat purchase prediction model
- Include seller-level performance analysis using the seller and review tables
- Use review comment text for sentiment analysis to identify the root causes behind low scores
- Run a cohort retention analysis to track repeat behavior by acquisition month
- Automate the pipeline with scheduled ingestion and view refresh

---

## Author and Contact

Ankit Saini  
Aspiring Data Analyst and Data Scientist with 3.6 years of travel-domain experience at WNS Global Services, building end-to-end analytics projects in Python, SQL, Excel, and Power BI.

LinkedIn: https://www.linkedin.com/in/ankit-saini-6aaba781/  
GitHub: https://github.com/Prince2681  
Email: princesaini2681@gmail.com
