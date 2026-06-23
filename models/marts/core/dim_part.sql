select
    part_id,
    part_name,
    manufacturer,
    brand,
    part_type,
    container,
    size,
    retail_price
from {{ ref('stg_part') }}
