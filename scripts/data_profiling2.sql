-- ===== A) CUSTOMERS =====
-- A1) Are duplicate customer rows identical copies or do they conflict?
select * from raw.raw_customers
where customer_id in (
    select customer_id from raw.raw_customers group by 1 having count(*) > 1)
order by customer_id limit 12;

-- A2) How many signup dates use each format?
select case when signup_date ~ '^\d{4}-\d{2}-\d{2}' then 'YYYY-MM-DD'
            when signup_date ~ '^\d{2}/\d{2}/\d{4}$' then 'DD/MM/YYYY'
            when trim(signup_date) = '' then 'empty'
            else 'other' end as fmt,
       count(*)
from raw.raw_customers group by 1;

-- ===== B) ORDERS =====
-- B1) Are duplicate order rows identical copies or do they conflict?
select * from raw.raw_orders
where order_id in (
    select order_id from raw.raw_orders group by 1 having count(*) > 1)
order by order_id limit 12;

-- B2) How many order dates use each format?
select case when order_date ~ '^\d{4}-\d{2}-\d{2}' then 'YYYY-MM-DD'
            when order_date ~ '^\d{2}/\d{2}/\d{4}$' then 'DD/MM/YYYY'
            when trim(order_date) = '' then 'empty'
            else 'other' end as fmt,
       count(*)
from raw.raw_orders group by 1;

-- B3) Classify every amount
select case when trim(amount) = '' then 'empty'
            when amount !~ '^-?\d+(\.\d+)?$' then 'not numeric'
            when amount::numeric < 0 then 'negative'
            when amount::numeric = 0 then 'zero'
            else 'positive' end as amount_type,
       count(*)
from raw.raw_orders group by 1;

-- B4) Orphan orders after ignoring case and spaces: real orphans or formatting?
select count(*) as real_orphans from raw.raw_orders o
where not exists (
    select 1 from raw.raw_customers c
    where upper(trim(c.customer_id)) = upper(trim(o.customer_id)));

-- B5) A sample of the orphan customer ids as they appear in orders
select distinct customer_id from raw.raw_orders o
where not exists (
    select 1 from raw.raw_customers c where c.customer_id = o.customer_id)
limit 10;

-- ===== C) PAYMENTS =====
-- C1) Duplicate payment ids?
select count(*) as total_rows, count(distinct payment_id) as distinct_ids
from raw.raw_payments;

-- C2) How many successful payments does each order have?
select coalesce(s.n, 0) as successful_payments, count(*) as orders
from (select distinct order_id from raw.raw_orders) o
left join (
    select order_id, count(*) as n
    from raw.raw_payments where status = 'success' group by 1) s
  using (order_id)
group by 1 order by 1;