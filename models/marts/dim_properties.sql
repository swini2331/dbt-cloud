with properties as (
    select * from {{ ref('stg_properties') }}
),

current_lease as (
    select *
    from {{ ref('stg_leases') }}
    where current_date between lease_start and lease_end
    qualify row_number() over (partition by property_id order by lease_start desc) = 1
)

select
    p.property_id,
    p.address,
    p.city,
    p.state,
    p.market,
    p.bedrooms,
    p.bathrooms,
    p.sqft,
    p.acquisition_date,
    p.acquisition_price,
    p.property_status,
    cl.lease_id                     as current_lease_id,
    cl.tenant_name,
    cl.monthly_rent                 as current_rent,
    cl.lease_end                    as current_lease_end,
    cl.lease_id is not null         as is_occupied,
    round(cl.monthly_rent * 12 / nullif(p.acquisition_price, 0), 4) as gross_yield
from properties p
left join current_lease cl
    on p.property_id = cl.property_id