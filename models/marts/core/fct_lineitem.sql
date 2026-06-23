with lineitem as (
    select * from {{ ref('stg_lineitem') }}
),

orders as (
    select
        order_id,
        customer_id,
        order_date,
        order_status
    from {{ ref('stg_orders') }}
),

partsupp as (
    select
        part_id,
        supplier_id,
        supply_cost
    from {{ ref('stg_partsupp') }}
),

final as (
    select
        l.order_id,
        l.line_number,
        l.part_id,
        l.supplier_id,
        o.customer_id,
        l.quantity,
        l.extended_price,
        l.discount_rate,
        l.tax_rate,
        ps.supply_cost,
        l.extended_price * (1 - l.discount_rate) as net_amount,
        l.extended_price * (1 - l.discount_rate) * (1 + l.tax_rate) as gross_amount,
        ps.supply_cost * l.quantity as cost_amount,
        l.extended_price * (1 - l.discount_rate) - ps.supply_cost * l.quantity as margin,
        l.return_flag,
        l.line_status,
        l.ship_instruction,
        l.ship_mode,
        o.order_status,
        o.order_date,
        l.ship_date,
        l.commit_date,
        l.receipt_date,
        l.comment
    from lineitem l
    left join orders o on l.order_id = o.order_id
    left join partsupp ps
        on l.part_id = ps.part_id
       and l.supplier_id = ps.supplier_id
)

select * from final
