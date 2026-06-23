with customer as (
    select * from {{ ref('stg_customer') }}
),

nation as (
    select * from {{ ref('stg_nation') }}
),

region as (
    select * from {{ ref('stg_region') }}
),

joined as (
    select
        c.customer_id,
        c.customer_name,
        c.market_segment,
        c.address,
        c.phone,
        c.account_balance,
        n.nation_id,
        n.nation_name,
        r.region_id,
        r.region_name
    from customer c
    left join nation n on c.nation_id = n.nation_id
    left join region r on n.region_id = r.region_id
)

select * from joined
