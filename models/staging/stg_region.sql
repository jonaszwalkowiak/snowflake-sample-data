with source as (
    select * from {{ ref('raw_region') }}
),

renamed as (
    select
        r_regionkey as region_id,
        r_name as region_name,
        r_comment as comment
    from source
)

select * from renamed
