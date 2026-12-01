with payments as (
    select * from {{ ref('stg_rent_payments') }}
),

leases as (
    select * from {{ ref('stg_leases') }}
),

properties as (
    select * from {{ ref('stg_properties') }}
)

select
    pay.payment_id,
    pay.lease_id,
    l.property_id,
    p.market,
    pay.due_date,
    date_trunc('month', pay.due_date)       as rent_month,
    pay.paid_date,
    pay.amount_due,
    pay.amount_paid,
    pay.amount_due - pay.amount_paid        as outstanding_amount,
    pay.days_late,
    case
        when pay.amount_paid = 0                 then 'Unpaid'
        when pay.amount_paid < pay.amount_due    then 'Partial'
        when pay.days_late > 5                   then 'Paid Late'
        else 'Paid On Time'
    end                                     as payment_status
from payments pay
join leases l      on pay.lease_id = l.lease_id
join properties p  on l.property_id = p.property_id