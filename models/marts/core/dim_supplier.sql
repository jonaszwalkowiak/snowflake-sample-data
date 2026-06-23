with supplier as (
    select * from {{ ref('stg_supplier') }}
),

nation as (
    select * from {{ ref('stg_nation') }}
),

region as (
    select * from {{ ref('stg_region') }}
),

joined as (
    select
        s.supplier_id,
        s.supplier_name,
        s.address,
        s.phone,
        s.account_balance,
        n.nation_id,
        n.nation_name,
        r.region_id,
        r.region_name
    from supplier s
    left join nation n on s.nation_id = n.nation_id
    left join region r on n.region_id = r.region_id
)

select * from joined
