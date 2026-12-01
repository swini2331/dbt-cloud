select
    market,
    count(*)                                        as total_units,
    count_if(is_occupied)                           as occupied_units,
    round(count_if(is_occupied) / count(*), 4)      as occupancy_rate,
    round(avg(current_rent), 2)                     as avg_current_rent
from {{ ref('dim_properties') }}
group by market