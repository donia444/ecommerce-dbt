-- Fails if an order was placed before its customer signed up
select o.order_id, o.order_date, c.signup_date
from {{ ref('fct_orders') }} o
join {{ ref('dim_customers') }} c on c.customer_id = o.customer_id
where o.order_date < c.signup_date