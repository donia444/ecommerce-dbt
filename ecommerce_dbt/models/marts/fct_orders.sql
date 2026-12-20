-- Step 1: bring in the three staging models
with orders as (
    select * from {{ ref('stg_orders') }}
),

customers as (
    select customer_id, signup_date
    from {{ ref('stg_customers') }}
),

-- Step 2: keep only successful payments BEFORE joining.
-- An order can have several payments (failed attempts); filtering first
-- guarantees one payment row per order, so the join cannot duplicate orders.
payments as (
    select
        order_id,
        payment_method,
        amount as paid_amount
    from {{ ref('stg_payments') }}
    where status = 'success'
)

-- Step 3: join and apply the business rules
select
    o.order_id,
    o.customer_id,
    o.order_date,
    o.amount          as order_amount,
    p.payment_method,
    p.paid_amount
from orders o
-- inner join: drops orders without a successful payment
inner join payments  p on p.order_id = o.order_id
-- inner join: drops orders whose customer is missing or unknown (orphans)
inner join customers c on c.customer_id = o.customer_id
where o.status = 'completed'              -- only completed orders count as sales
  and o.amount > 0                        -- negative amounts are invalid
  and o.order_date >= c.signup_date       -- an order cannot precede signup