with customers as (
  select *
  from {{ ref('core_project', 'dim_customers') }}
),
events as (
  select
    cast(event_id as integer) as event_id,
    cast(customer_id as integer) as customer_id,
    cast(clicks as integer) as clicks
  from {{ ref('campaign_events') }}
)
select
  c.customer_id,
  c.customer_name,
  c.customer_tier,
  sum(e.clicks) as total_clicks
from events e
join customers c
  on e.customer_id = c.customer_id
group by 1, 2, 3
order by 1
