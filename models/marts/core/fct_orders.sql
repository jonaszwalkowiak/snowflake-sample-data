select
    order_id,
    customer_id,
    order_status,
    order_priority,
    clerk,
    ship_priority,
    total_price,
    order_date,
    comment
from {{ ref('stg_orders') }}
