with source as (
    select * from {{ source('raw', 'work_orders') }}
)

select
    work_order_id,
    property_id,
    initcap(category)                           as category,
    opened_date,
    closed_date,
    cost,
    priority,
    closed_date is null                         as is_open,
    datediff('day', opened_date, closed_date)   as days_to_close
from source