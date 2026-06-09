# Olist Marketplace Performance Analysis

## Project Overview

This project analyzes marketplace performance using the Olist Brazilian e-commerce dataset. The analysis focuses on three business areas: seller quality, delivery performance, and category revenue concentration.

The goal is to identify which sellers and product categories create the highest business value, where operational risks appear, and how delivery delays are associated with customer satisfaction.

## Business Questions

1. Which sellers contribute the most revenue, and how reliable are they?
2. How are delivery delays associated with customer review scores and 1-star review risk?
3. Which product categories show high revenue concentration and dependency on a small number of sellers?

## Tools Used

- PostgreSQL on Neon for database storage and SQL transformation
- Google Colab for CSV upload and data export
- SQL for data cleaning, transformation, segmentation, and validation
- Tableau Public for dashboard visualization
- GitHub for project documentation

## Data Pipeline

The project follows a layered analytics workflow:

1. **Raw Layer**  
   Original CSV files were uploaded into the `raw` schema in Neon PostgreSQL.

2. **Clean Layer**  
   A cleaned analytical view was created in the `clean` schema by joining orders, order items, products, sellers, customers, payments, and reviews.

3. **Mart Layer**  
   Three Tableau-ready views were created in the `mart` schema:
   - `mart.vw_dashboard1_seller_quality`
   - `mart.vw_dashboard2_delivery_impact`
   - `mart.vw_dashboard3_category_concentration`

4. **Visualization Layer**  
   The mart views were exported to CSV and visualized in Tableau.

## Dashboard 1: Seller Quality Segmentation

![Seller Quality Dashboard](tableau/screenshots/dashboard_1_seller_quality.png)

This dashboard segments sellers based on GMV contribution, review score, and delivery performance.

**Key findings:**

- The top 10% of sellers contribute 67.56% of total GMV.
- Champion and Reliable sellers generate the majority of marketplace revenue.
- At-risk and Critical sellers contribute lower revenue but show weaker quality indicators.

**Business recommendation:**

- Create a tiered seller management program.
- Retain and support Champion sellers.
- Provide performance coaching for At-risk sellers.
- Apply corrective action plans for Critical sellers.

## Dashboard 2: Delivery Risk and Review Impact

![Delivery Impact Dashboard](tableau/screenshots/dashboard_2_delivery_impact.png)

This dashboard analyzes the relationship between delivery delays and customer satisfaction.

**Key findings:**

- Delivered orders have a late delivery rate of 6.77%.
- On-time or early orders have an average review score of 4.29.
- Orders delayed 4 to 6 days drop to an average review score of 2.18.
- Orders delayed 7 days or more show a 1-star review rate above 66%.

**Business recommendation:**

- Implement a delay-risk scoring system at order placement.
- Use seller late-rate history, delivery distance, and product weight to identify high-risk orders.
- Trigger proactive customer communication before severe delays occur.

## Dashboard 3: Revenue Concentration and Category Risk

![Category Risk Dashboard](tableau/screenshots/dashboard_3_category_risk.png)

This dashboard identifies product categories with seller concentration risk.

**Key findings:**

- Five categories are classified as concentration risk.
- The computers category has only 9 active sellers, with the top seller controlling 74.84% of category GMV.
- The office_furniture category has 34 sellers, with the top 5 sellers controlling 87.42% of category GMV.
- High concentration indicates structural dependency on a small seller base.

**Business recommendation:**

- Prioritize seller acquisition in high-risk categories.
- Track top-seller concentration as a quarterly category health metric.
- Set a target threshold so no single seller dominates category revenue.

## Repository Structure

```text
olist-marketplace-analysis/
  README.md

  data/
    raw/
    tableau_exports/

  docs/

  notebooks/
    upload_data_to_neon.ipynb

  sql/
    01_create_raw_table.sql
    02_create_cleaned_view.sql
    03_validation_checks.sql
    04_create_tableau_mart_views.sql

  tableau/
    workbook/
      olist_marketplace_analysis.twbx

    screenshots/
      dashboard_1_seller_quality.png
      dashboard_2_delivery_impact.png
      dashboard_3_category_risk.png
```

## Key SQL Outputs

Important validation results:

| Metric | Result |
|---|---:|
| Clean order-item rows | 112,650 |
| Total GMV | R$13,591,643.70 |
| Delivered orders | 96,470 |
| Late delivery rate | 6.77% |
| Seller rows | 3,095 |
| Product categories | 74 |
| Risk categories | 5 |

## Project Summary

This project demonstrates how SQL can be used beyond basic querying. The analysis uses database design, data cleaning, analytical views, validation checks, business segmentation, and dashboard-ready data modeling.

The final Tableau dashboards translate the SQL outputs into business insights for marketplace operations, seller management, logistics improvement, and category risk monitoring.
