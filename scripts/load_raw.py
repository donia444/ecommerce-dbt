import os
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

# Read credentials from the .env file (OS environment variables take priority)
load_dotenv()

EXCEL_PATH = Path("data/raw/ecommerce_raw_data.xlsx")
SHEETS = ["raw_customers", "raw_orders", "raw_payments"]

# URL.create escapes special characters in the password safely
url = URL.create(
    "postgresql+psycopg2",
    username=os.environ["POSTGRES_USER"],
    password=os.environ["POSTGRES_PASSWORD"],
    host="localhost",
    port=int(os.environ["POSTGRES_PORT"]),
    database=os.environ["POSTGRES_DB"],
)
engine = create_engine(url)

# Create the raw schema if it does not exist yet
with engine.begin() as conn:
    conn.execute(text("create schema if not exists raw"))

for sheet in SHEETS:
    # dtype=str keeps every value exactly as it appears in Excel (no type guessing).
    # keep_default_na=False stops pandas from silently turning text like "NA" into NULL.
    df = pd.read_excel(EXCEL_PATH, sheet_name=sheet, dtype=str, keep_default_na=False)

    # if_exists="replace" makes the script safe to re-run: same input, same result
    df.to_sql(sheet, engine, schema="raw", if_exists="replace", index=False)
    print(f"{sheet}: loaded {len(df)} rows")