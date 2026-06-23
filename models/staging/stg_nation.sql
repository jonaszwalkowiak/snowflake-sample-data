with source as (
    select * from {{ ref('raw_nation') }}
),

renamed as (
    select
        n_nationkey as nation_id,
        n_regionkey as region_id,
        n_name as nation_name,
        n_comment as comment
    from source
)

select * from renamed
