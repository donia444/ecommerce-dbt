
with source as (
    select * from {{ source('raw', 'raw_payments') }}
)


select
    cast(trim(payment_id) as integer)       as payment_id,
    cast(trim(order_id) as integer)         as order_id,


    lower(trim(payment_method))             as payment_method,
    lower(trim(status))                     as status,

    
    cast(trim(amount) as numeric(12, 2))    as amount
from source