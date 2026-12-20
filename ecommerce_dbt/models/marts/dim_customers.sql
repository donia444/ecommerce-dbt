
with customers as (
    select * from {{ ref('stg_customers') }}
),

order_stats as (
    select
        customer_id,
        count(*)         as total_orders,
        sum(paid_amount) as lifetime_value,
        min(order_date)  as first_order_date,
        max(order_date)  as last_order_date
    from {{ ref('fct_orders') }}
    group by customer_id
)


select
    c.customer_id,
    c.customer_name,
    c.email,
    c.city,
    c.signup_date,
    coalesce(s.total_orders, 0)   as total_orders,
    coalesce(s.lifetime_value, 0) as lifetime_value,
    s.first_order_date,
    s.last_order_date
from customers c
left join order_stats s on s.customer_id = c.customer_id