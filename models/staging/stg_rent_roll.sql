select
    property_id || '-' || to_char(rent_month, 'YYYY-MM')   as rent_roll_id,
    property_id,
    rent_month,
    initcap(trim(lease_status))                          as lease_status,
    initcap(trim(lease_status)) = 'Occupied'             as is_occupied,
    rent_billed,
    coalesce(rent_collected, 0)                          as rent_collected
from {{ source('raw', 'rent_roll') }}