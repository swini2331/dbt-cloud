select
    market,
    rent_month,
    count(*)                                            as payments_due,
    sum(amount_due)                                     as rent_billed,
    sum(amount_paid)                                    as rent_collected,
    sum(outstanding_amount)                             as delinquent_amount,
    round(sum(amount_paid) / nullif(sum(amount_due), 0), 4) as collection_rate,
    count_if(payment_status = 'Unpaid')                 as unpaid_count,
    count_if(payment_status = 'Partial')                as partial_count
from {{ ref('fct_rent_payments') }}
group by market, rent_month