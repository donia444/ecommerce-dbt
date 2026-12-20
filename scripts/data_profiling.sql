-- ===== CUSTOMERS =====
-- 1) Rows vs distinct customer ids (duplicates?)
select count(*) as total_rows, count(distinct customer_id) as distinct_ids
from raw.raw_customers;

-- 2) Same email written differently (case or spaces)
select lower(trim(email)) as email_clean, count(*) as n
from raw.raw_customers
group by 1 having count(*) > 1
order by n desc limit 10;

-- 3) City spellings
select city, count(*) from raw.raw_customers group by 1 order by 1;

-- 4) Signup dates that do not look like YYYY-MM-DD
select signup_date, count(*) from raw.raw_customers
where signup_date !~ '^\d{4}-\d{2}-\d{2}' group by 1 order by 2 desc limit 15;

-- ===== ORDERS =====
-- 5) Duplicate order ids
select count(*) as total_rows, count(distinct order_id) as distinct_ids
from raw.raw_orders;

-- 6) Status spellings
select status, count(*) from raw.raw_orders group by 1 order by 2 desc;

-- 7) Amounts that are not plain numbers, and negative amounts
select amount, count(*) from raw.raw_orders
where amount !~ '^\d+(\.\d+)?$' group by 1 order by 2 desc limit 15;

-- 8) Orders whose customer does not exist (orphans)
select count(*) as orphan_orders from raw.raw_orders o
where not exists (select 1 from raw.raw_customers c where c.customer_id = o.customer_id);

-- ===== PAYMENTS =====
-- 9) Payment status and method spellings
select status, payment_method, count(*) from raw.raw_payments group by 1, 2 order by 3 desc;

-- 10) Orders with more than one payment
select count(*) as orders_with_multiple_payments from (
  select order_id from raw.raw_payments group by 1 having count(*) > 1) t;

-- 11) Payments whose order does not exist
select count(*) as orphan_payments from raw.raw_payments p
where not exists (select 1 from raw.raw_orders o where o.order_id = p.order_id);