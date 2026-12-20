
with source as (
    select * from {{ source('raw', 'raw_customers') }}
),


cleaned as (
    select
        cast(trim(customer_id) as integer)  as customer_id,
        
        trim(name)                          as customer_name,

        nullif(lower(trim(email)), '')      as email,

        lower(trim(city))          as city,

        case
            when trim(signup_date) ~ '^\d{4}-\d{2}-\d{2}'
                then to_date(left(trim(signup_date), 10), 'YYYY-MM-DD')
            when trim(signup_date) ~ '^\d{2}/\d{2}/\d{4}$'
                then to_date(trim(signup_date), 'DD/MM/YYYY')
        end                                 as signup_date
    from source
),


deduplicated as (
    select
        *,
        row_number() over (partition by customer_id order by signup_date) as rn
    from cleaned
)

select customer_id, customer_name, email, city, signup_date
from deduplicated
where rn = 1