with rent_roll as (
    select * from {{ ref('stg_rent_roll') }}
),

properties as (
    select * from {{ ref('stg_properties') }}
),

-- sum expenses to property + month FIRST, so the join doesn't duplicate rent rows
expenses_monthly as (
    select
        property_id,
        expense_month,
        sum(amount) as operating_expenses
    from {{ ref('stg_expenses') }}
    group by property_id, expense_month
)

select
    r.rent_roll_id,
    r.property_id,
    p.address,
    p.market,
    p.fund,
    r.rent_month,
    r.lease_status,
    r.is_occupied,
    r.rent_billed,
    r.rent_collected,
    coalesce(e.operating_expenses, 0)                      as operating_expenses,
    r.rent_collected - coalesce(e.operating_expenses, 0)   as noi
from rent_roll r
join properties p
    on r.property_id = p.property_id
left join expenses_monthly e
    on r.property_id = e.property_id
   and r.rent_month  = e.expense_month