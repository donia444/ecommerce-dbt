-- Fails if any order or payment amount is zero or negative
select order_id, order_amount, paid_amount
from {{ ref('fct_orders') }}
where order_amount <= 0 or paid_amount <= 0