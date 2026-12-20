-- Fails if the successful payment differs from the order amount
select order_id, order_amount, paid_amount
from {{ ref('fct_orders') }}
where order_amount <> paid_amount