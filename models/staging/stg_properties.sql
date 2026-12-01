select
    property_id,
    trim(address)        as address,
    trim(market)         as market,
    upper(trim(fund))    as fund,
    purchase_price,
    acquisition_date
from {{ source('raw', 'properties') }}