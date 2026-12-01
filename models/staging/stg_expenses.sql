select
    expense_id,
    property_id,
    expense_date,
    date_trunc('month', expense_date)   as expense_month,
    initcap(trim(category))             as category,
    amount
from {{ source('raw', 'expenses') }}
qualify row_number() over (partition by expense_id order by expense_date) = 1