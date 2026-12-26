"""
Exploration des données Olist : chiffres pour la page 4 du Livrable 2.
À lancer depuis le dossier projet_bi_dbt, après load_source_data.py.
"""
import duckdb

con = duckdb.connect("projet_bi.duckdb", read_only=True)
S = "source_data"

checks = {
    "Nombre total de commandes":
        f"SELECT COUNT(*) FROM {S}.olist_orders_dataset",

    "Commandes annulées (canceled)":
        f"SELECT COUNT(*) FROM {S}.olist_orders_dataset WHERE order_status = 'canceled'",

    "Commandes indisponibles (unavailable)":
        f"SELECT COUNT(*) FROM {S}.olist_orders_dataset WHERE order_status = 'unavailable'",

    "Commandes sans date de livraison réelle":
        f"SELECT COUNT(*) FROM {S}.olist_orders_dataset WHERE order_delivered_customer_date IS NULL",

    "Commandes 'delivered' mais sans date de livraison":
        f"""SELECT COUNT(*) FROM {S}.olist_orders_dataset
            WHERE order_status = 'delivered' AND order_delivered_customer_date IS NULL""",

    "Commandes livrées avant la date d'achat (anomalie)":
        f"""SELECT COUNT(*) FROM {S}.olist_orders_dataset
            WHERE order_delivered_customer_date < order_purchase_timestamp""",

    "Géolocalisation : nombre de lignes":
        f"SELECT COUNT(*) FROM {S}.olist_geolocation_dataset",

    "Géolocalisation : codes postaux distincts":
        f"SELECT COUNT(DISTINCT geolocation_zip_code_prefix) FROM {S}.olist_geolocation_dataset",

    "Commandes avec plusieurs avis":
        f"""SELECT COUNT(*) FROM (
                SELECT order_id FROM {S}.olist_order_reviews_dataset
                GROUP BY order_id HAVING COUNT(*) > 1)""",

    "Produits sans catégorie":
        f"SELECT COUNT(*) FROM {S}.olist_products_dataset WHERE product_category_name IS NULL",

    "Catégories sans traduction anglaise":
        f"""SELECT COUNT(DISTINCT p.product_category_name)
            FROM {S}.olist_products_dataset p
            LEFT JOIN {S}.product_category_name_translation t
              ON p.product_category_name = t.product_category_name
            WHERE p.product_category_name IS NOT NULL
              AND t.product_category_name IS NULL""",

    "Commandes avec plusieurs paiements":
        f"""SELECT COUNT(*) FROM (
                SELECT order_id FROM {S}.olist_order_payments_dataset
                GROUP BY order_id HAVING COUNT(*) > 1)""",

    "Paiements de type 'not_defined'":
        f"SELECT COUNT(*) FROM {S}.olist_order_payments_dataset WHERE payment_type = 'not_defined'",

    "Nombre de customer_id":
        f"SELECT COUNT(DISTINCT customer_id) FROM {S}.olist_customers_dataset",

    "Nombre de customer_unique_id (vrais clients)":
        f"SELECT COUNT(DISTINCT customer_unique_id) FROM {S}.olist_customers_dataset",
}

print("=" * 62)
print("EXPLORATION DES DONNÉES OLIST")
print("=" * 62)
for label, sql in checks.items():
    try:
        n = con.execute(sql).fetchone()[0]
        print(f"{label:<52} {n:>9,}".replace(",", " "))
    except Exception as e:
        print(f"{label:<52} ERREUR : {e}")

print("\nCatégories sans traduction :")
rows = con.execute(f"""
    SELECT DISTINCT p.product_category_name
    FROM {S}.olist_products_dataset p
    LEFT JOIN {S}.product_category_name_translation t
      ON p.product_category_name = t.product_category_name
    WHERE p.product_category_name IS NOT NULL
      AND t.product_category_name IS NULL
""").fetchall()
for (name,) in rows:
    print(f"  - {name}")

print("\nRépartition des statuts de commande :")
for status, n in con.execute(f"""
    SELECT order_status, COUNT(*) FROM {S}.olist_orders_dataset
    GROUP BY order_status ORDER BY 2 DESC
""").fetchall():
    print(f"  {status:<15} {n:>7}")

con.close()