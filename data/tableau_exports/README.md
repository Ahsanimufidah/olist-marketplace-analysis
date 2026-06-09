# Tableau Export Files

The Tableau export CSV files are not included in this repository due to file size limitations.

These files were generated from the SQL mart views:

- `mart.vw_dashboard1_seller_quality`
- `mart.vw_dashboard2_delivery_impact`
- `mart.vw_dashboard3_category_concentration`

To reproduce the Tableau input files, run the SQL scripts in the `sql/` folder, then export the three mart views from PostgreSQL or Google Colab.

Expected exported files:

- `vw_dashboard1_seller_quality.csv`
- `vw_dashboard2_delivery_impact.csv`
- `vw_dashboard3_category_concentration.csv`