# E-commerce dbt Pipeline

An end-to-end dbt pipeline on PostgreSQL that loads raw e-commerce data (customers, orders, payments), cleans it in a staging layer, and builds an analytics-ready `fct_orders` fact table and `dim_customers` dimension.

```
raw (text) -> staging (views) -> marts (tables)
```

## Tech stack

- PostgreSQL 16 (Docker)
- dbt Core 1.12 with dbt-postgres 1.11
- Python 3.11 (loader script: pandas, SQLAlchemy)

## Setup and run

1. **Start PostgreSQL**
   ```bash
   cp .env.example .env          # then set your own password in .env
   docker compose up -d
   ```
   If your machine already defines a `POSTGRES_USER` environment variable, it overrides `.env`. Use the same user in step 4.

2. **Create the Python environment** (Python 3.11)
   ```bash
   python -m venv .venv
   .venv\Scripts\activate         # Linux/macOS: source .venv/bin/activate
   pip install -r requirements.txt
   ```

3. **Load the raw data** into the `raw` schema (all columns stay text, staging does the casting)
   ```bash
   python scripts/load_raw.py
   ```
   Source file: `data/raw/ecommerce_raw_data.xlsx`. Expected rows: 515 customers, 2,030 orders, 2,178 payments.

4. **Configure dbt and run the pipeline**
   ```bash
   cd ecommerce_dbt
   cp profiles.yml.example profiles.yml     # then fill in your DB user and password
   dbt build --profiles-dir .
   ```
   Expected result: `PASS=32` (5 models and 27 tests).

5. **Browse the documentation and lineage graph**
   ```bash
   dbt docs generate --profiles-dir .
   dbt docs serve --profiles-dir .
   ```

Schemas created in the database: `raw`, `staging`, `marts` (a `generate_schema_name` macro overrides dbt's default `<target>_<custom>` naming).

## Project structure

```
data/                     raw Excel file
scripts/load_raw.py       loads the Excel sheets into schema raw
docker-compose.yml        PostgreSQL service
ecommerce_dbt/
  models/staging/         stg_customers, stg_orders, stg_payments (views)
  models/marts/           fct_orders, dim_customers (tables)
  tests/                  custom singular tests
  macros/                 generate_schema_name override
docs/lineage.png          lineage graph screenshot
```

## Lineage graph

![dbt lineage graph](docs/lineage.png)

## Data quality tests

27 tests, all passing:

- `unique` and `not_null` on every primary key
- `relationships`: `fct_orders.customer_id` to `dim_customers.customer_id`, and `stg_payments.order_id` to `stg_orders.order_id`
- `accepted_values` on order status, payment status, payment method and city
- 3 custom singular tests: no zero or negative amounts in `fct_orders`, no order placed before the customer's signup date, and the paid amount equals the order amount

## Assumptions and data cleaning decisions

**Approach.** Raw data is loaded as text without changes. Staging fixes formats and removes exact duplicates but never drops business rows. Business exclusions happen only in `fct_orders`, so problem rows stay visible in staging.

### Issues found and how they were handled

| # | Issue | Evidence | Decision |
|---|---|---|---|
| C1 | Duplicate customer rows | 515 rows, 500 unique ids, 15 exact copies | Keep one row per `customer_id` |
| C2 | Blank emails | 20 rows | Converted to NULL |
| C3 | Mixed-case emails | 47 customers | Lower-cased |
| C4 | City spelled in different cases | 29 spellings for 10 cities | `lower(trim(city))` |
| C5 | Two signup date formats | 471 `YYYY-MM-DD`, 44 `DD/MM/YYYY` | Both parsed to `date` |
| O1 | Duplicate order rows | 2,030 rows, 2,000 unique ids, 30 exact copies | Keep one row per `order_id` |
| O2 | Two order date formats | 1,870 `YYYY-MM-DD`, 160 `DD/MM/YYYY` | Both parsed to `date` |
| O3 | Negative order amounts | 109 orders (97 returned, 12 completed) | Excluded from `fct_orders` |
| O4 | Orders with blank `customer_id` | 27 orders | Stored as NULL, excluded from `fct_orders` |
| O5 | Orders for unknown customers | 30 orders (ids 9991 to 9994) | Excluded from `fct_orders` |
| O6 | Orders placed before customer signup | 32 orders, 1 to 15 days earlier | Excluded from `fct_orders` |
| P1 | Payment method in mixed case | 10 spellings for 5 methods | `lower(trim())` |
| P2 | Orders with two payments | 178 orders, at most one successful each | Only `status = 'success'` payments are joined |
| P3 | Orders without a successful payment | 181 orders, all `pending` | Not in `fct_orders` |
| P4 | Negative payment amounts | 111 payments (109 successful, matching O3) | Same as O3 |

### Assumptions

- Dates written with `/` are `DD/MM/YYYY`. In the data the first part exceeds 12 in 146 of 204 such dates and the second part never does.
- Only `completed` orders count as sales. `pending` and `returned` are excluded.
- A payment is counted only if its status is `success`. Failed attempts are not money received.
- An order placed before its customer's signup date is treated as invalid. Keeping it and flagging it is the alternative and would add 26 orders (revenue 653,179.93 instead of 643,704.87).
- Customers without valid orders stay in `dim_customers` with `total_orders = 0` and `lifetime_value = 0`; their first and last order dates are NULL.
- The paid amount equals the order amount for all 1,819 successful payments.

### How `fct_orders` shrinks from 2,000 to 1,568 orders

| Step | Rule | Remaining |
|---|---|---|
| 1 | All orders after removing duplicates | 2,000 |
| 2 | `status = 'completed'` | 1,649 |
| 3 | Has a successful payment | 1,649 |
| 4 | `amount > 0` | 1,637 |
| 5 | Customer exists | 1,594 |
| 6 | `order_date >= signup_date` | 1,568 |

Result: `fct_orders` has 1,568 orders with total revenue 643,704.87. `dim_customers` has 500 customers, 473 of them with at least one valid order.