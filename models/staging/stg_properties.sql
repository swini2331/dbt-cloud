with source as (
    select * from {{ source('raw', 'properties') }}
)

select
    property_id,
    address,
    city,
    upper(state)            as state,
    market,
    bedrooms,
    bathrooms,
    sqft,
    acquisition_date,
    acquisition_price,
    initcap(trim(status))   as property_status
from source