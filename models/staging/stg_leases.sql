with source as (
    select * from {{ source('raw', 'leases') }}
)

select
    lease_id,
    property_id,
    tenant_name,
    lease_start,
    lease_end,
    monthly_rent,
    initcap(trim(lease_status))  as lease_status
from source