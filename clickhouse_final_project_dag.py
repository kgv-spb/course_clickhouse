from datetime import datetime
import requests
from airflow.decorators import dag, task
from airflow.hooks.base import BaseHook

CLICKHOUSE_CONN_ID = "clickhouse_src"

@dag(
    dag_id="load_data_for_dst_stocs",
    start_date=datetime(2026, 12, 1),
    schedule=None,
    catchup=False,
    tags=["test"],
)

def get_last_refresh_date() -> str:

    conn = BaseHook.get_connection(CLICKHOUSE_CONN_ID)

    host = conn.host
    port = conn.port or 8123

    url = f"http://{host}:{port}/"

    sql = "select 1"

    response = requests.post(
        url=url,
        data=sql.encode("utf-8"),
        auth=(conn.login, conn.password) if conn.login else None,
        timeout=30,
    )
    response.raise_for_status()
    
    max_dt = response.text.strip()
        
    if not max_dt or max_dt == "\\N":
       return "2026-12-01 00:00:00"
            
    return max_dt

def load_dst_stock():

    conn = BaseHook.get_connection(CLICKHOUSE_CONN_ID)
    
    host = conn.host
    port = conn.port or 8123
    
    url = f"http://{host}:{port}/"

    from_refresh_date = get_last_refresh_date()
    
    sql = f"insert into dst_stocks.temp_stocks (
            period,quantity,barcode,nomenclature,nomenclature_artikul,nomenclature_name,nomenclature_brand,
           nomenclature_collection,nomenclature_collection_month,sizes_code,sizes_name,colours_code,colours_name,
           heights_code,storages,storages_name,price,refresh_date)
            select period,quantity,barcode,nomenclature,nomenclature_artikul,nomenclature_name,nomenclature_brand,
                nomenclature_collection,nomenclature_collection_month,sizes_code,sizes_name,colours_code,
                colours_name,heights_code,storages,storages_name,price,refresh_date
            from remote(remote_src, database = 'src_stocks', `table` = 'src_stocks')
            where refresh_date >= '{from_refresh_date}'"

    response = requests.post(
        url=url,
        data=sql.encode("utf-8"),
        auth=(conn.login, conn.password) if conn.login else None,
        timeout=30,
    )
    response.raise_for_status()


load_dst_stock()
