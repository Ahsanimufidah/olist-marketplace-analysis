# Raw Dataset

The raw CSV files are not included in this repository due to file size limitations.

This project uses the **Brazilian E-Commerce Public Dataset by Olist** from Kaggle.

Dataset link: https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce

## How to Reproduce

To reproduce this project:

1. Download the dataset from the Kaggle link above.
2. Extract the CSV files.
3. Place the original CSV files in this folder:

```text
data/raw/
```

Expected raw files:

```text
olist_orders_dataset.csv
olist_order_items_dataset.csv
olist_order_payments_dataset.csv
olist_order_reviews_dataset.csv
olist_customers_dataset.csv
olist_sellers_dataset.csv
olist_products_dataset.csv
olist_geolocation_dataset.csv
product_category_name_translation.csv
```

After placing the files in this folder, run the upload notebook in:

```text
notebooks/upload_data_to_neon.ipynb
```

The notebook uploads the raw CSV files into Neon PostgreSQL, then the SQL scripts in the `sql/` folder create the clean analytical view and Tableau-ready mart views.
