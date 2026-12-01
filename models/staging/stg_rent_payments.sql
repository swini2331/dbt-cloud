with source as (
    select * from {{ source('raw', 'rent_payments') }}
)

select
    payment_id,
    lease_id,
    due_date,
    paid_date,
    amount_due,
    coalesce(amount_paid, 0)               as amount_paid,
    upper(payment_method)                  as payment_method,
    datediff('day', due_date, paid_date)   as days_late
from source
qualify row_number() over (partition by payment_id order by paid_date desc nulls last) = 1