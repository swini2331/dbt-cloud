select
    fund,
    rent_month,
    count(*)                                                     as total_homes,
    count_if(is_occupied)                                        as occupied_homes,
    round(count_if(is_occupied) / count(*), 4)                   as occupancy_rate,
    sum(rent_billed)                                             as rent_billed,
    sum(rent_collected)                                          as rent_collected,
    round(sum(rent_collected) / nullif(sum(rent_billed), 0), 4)  as collection_rate,
    sum(operating_expenses)                                      as operating_expenses,
    sum(noi)                                                     as noi
from {{ ref('fct_property_monthly') }}
group by fund, rent_month