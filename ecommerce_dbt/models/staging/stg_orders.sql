
with source as (
    select * from {{ source('raw', 'raw_orders') }}
),


cleaned as (
    select
        cast(trim(order_id) as integer)                  as order_id,

        cast(nullif(trim(customer_id), '') as integer)   as customer_id,

        -- Two date formats: YYYY-MM-DD or DD/MM/YYYY
        case
            when trim(order_date) ~ '^\d{4}-\d{2}-\d{2}'
                then to_date(left(trim(order_date), 10), 'YYYY-MM-DD')
            when trim(order_date) ~ '^\d{2}/\d{2}/\d{4}$'
                then to_date(trim(order_date), 'DD/MM/YYYY')
        end                                              as order_date,

        lower(trim(status))                              as status,

        cast(trim(amount) as numeric(12, 2))             as amount
    from source
),

deduplicated as (
    select
        *,
        row_number() over (partition by order_id order by order_date) as rn
    from cleaned
)

select order_id, customer_id, order_date, status, amount
from deduplicated
where rn = 1