"""
Create the small data sample used by the CI (GitHub Actions).

    python scripts/create_ci_sample.py

Run from the projet_bi_dbt folder, with the 9 Olist CSV files in data/.
Files are written to ci/sample_data/, which is versioned.

The orders are chosen first, then only the rows linked to them are kept in the other
files, so every foreign key still finds its parent. Rows are copied unchanged.
The choice is deterministic: running the script again gives the same sample.
"""
from pathlib import Path

import duckdb

SOURCE = Path("data")
OUTPUT = Path("ci/sample_data")
NB_RANDOM_ORDERS = 800
NB_PER_EDGE_CASE = 5
NB_POINTS_PER_ZIP = 3

TABLES = {
    "customers": "olist_customers_dataset",
    "geolocation": "olist_geolocation_dataset",
    "items": "olist_order_items_dataset",
    "payments": "olist_order_payments_dataset",
    "reviews": "olist_order_reviews_dataset",
    "orders": "olist_orders_dataset",
    "products": "olist_products_dataset",
    "sellers": "olist_sellers_dataset",
    "translation": "product_category_name_translation",
}

# Data problems handled by the models: the sample must contain each of them,
# otherwise the CI would not test the code that fixes them.
EDGE_CASES = {
    "several payments": "select order_id from payments group by 1 having count(*) > 1",
    "several payment types": "select order_id from payments group by 1 having count(distinct payment_type) > 1",
    "several reviews": "select order_id from reviews group by 1 having count(*) > 1",
    "several items": "select order_id from items group by 1 having count(*) > 1",
    "no payment": "select order_id from orders where order_id not in (select order_id from payments)",
    "no review": "select order_id from orders where order_id not in (select order_id from reviews)",
    "no item": "select order_id from orders where order_id not in (select order_id from items)",
    "delivered without a date": """
        select order_id from orders
        where order_status = 'delivered' and order_delivered_customer_date is null""",
    "late delivery": """
        select order_id from orders
        where cast(order_delivered_customer_date as date) > cast(order_estimated_delivery_date as date)""",
    "customer with several addresses": """
        select order_id from orders join customers using (customer_id)
        where customer_unique_id in (
            select customer_unique_id from customers
            group by 1 having count(distinct customer_zip_code_prefix) > 1)""",
    "product without category": """
        select order_id from items join products using (product_id)
        where product_category_name is null""",
    "category without translation": """
        select order_id from items join products using (product_id)
        where product_category_name not in (select product_category_name from translation)""",
    "malformed seller city": """
        select order_id from items join sellers using (seller_id)
        where seller_city like '%/%' or regexp_matches(seller_city, '^[0-9]+$')""",
}

con = duckdb.connect()   # in memory: projet_bi.duckdb is not touched

# all_varchar: values are copied as text, without any conversion
for name, file in TABLES.items():
    path = (SOURCE / f"{file}.csv").as_posix()
    con.execute(f"create table {name} as select * from read_csv('{path}', header=true, all_varchar=true)")

for status, in con.execute("select distinct order_status from orders order by 1").fetchall():
    EDGE_CASES[f"status {status}"] = f"select order_id from orders where order_status = '{status}'"
for payment, in con.execute("select distinct payment_type from payments order by 1").fetchall():
    EDGE_CASES[f"payment {payment}"] = f"select order_id from payments where payment_type = '{payment}'"

# Orders of the seller whose city is an e-mail address are left out:
# there is no reason to publish an e-mail address in the repository.
con.execute("""
    create table candidates as
    select order_id from orders
    where order_id not in (
        select order_id from items join sellers using (seller_id) where seller_city like '%@%')
""")

# md5(order_id): pseudo-random order, identical at every run
con.execute(f"""
    create table picked as
    select order_id from candidates order by md5(order_id) limit {NB_RANDOM_ORDERS}
""")
for case, query in EDGE_CASES.items():
    con.execute(f"""
        insert into picked
        select order_id from candidates where order_id in ({query})
        order by md5(order_id) limit {NB_PER_EDGE_CASE}
    """)

# All the orders of each selected customer, to keep repeat customers complete
con.execute("""
    create table sample_orders as
    select orders.* from orders join customers using (customer_id)
    where order_id in (select order_id from candidates)
      and customer_unique_id in (
          select customer_unique_id from orders join customers using (customer_id)
          where order_id in (select order_id from picked))
""")

for case, query in EDGE_CASES.items():
    n = con.execute(f"select count(*) from sample_orders where order_id in ({query})").fetchone()[0]
    if n == 0:
        raise SystemExit(f"Edge case missing from the sample: {case}")

LINKED = "order_id in (select order_id from sample_orders)"
SAMPLE = {
    "orders": "select * from sample_orders",
    "items": f"select * from items where {LINKED}",
    "payments": f"select * from payments where {LINKED}",
    "reviews": f"select * from reviews where {LINKED}",
    "customers": "select * from customers where customer_id in (select customer_id from sample_orders)",
    "products": f"select * from products where product_id in (select product_id from items where {LINKED})",
    "sellers": f"select * from sellers where seller_id in (select seller_id from items where {LINKED})",
    "translation": "select * from translation",
    # a few points per zip code, plus the points outside Brazil removed by stg_geolocation
    "geolocation": f"""
        select * from geolocation
        where geolocation_zip_code_prefix in (
            select customer_zip_code_prefix from customers
            where customer_id in (select customer_id from sample_orders)
            union
            select seller_zip_code_prefix from sellers
            where seller_id in (select seller_id from items where {LINKED}))
        qualify row_number() over (
            partition by geolocation_zip_code_prefix
            order by geolocation_lat, geolocation_lng, geolocation_city) <= {NB_POINTS_PER_ZIP}
        union all
        select * from geolocation
        where cast(geolocation_lat as double) not between -33.75 and 5.27
           or cast(geolocation_lng as double) not between -73.99 and -34.79""",
}

OUTPUT.mkdir(parents=True, exist_ok=True)
for name, query in SAMPLE.items():
    path = OUTPUT / f"{TABLES[name]}.csv"
    con.execute(f"copy (select * from ({query}) order by all) to '{path.as_posix()}' (format csv, header true)")
    n = con.execute(f"select count(*) from ({query})").fetchone()[0]
    print(f"{path.as_posix()}: {n} rows, {path.stat().st_size / 1024:.0f} KB")
con.close()
