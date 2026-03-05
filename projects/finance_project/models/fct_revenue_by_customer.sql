with customers as (
  select *
  from {{ ref('core_project', 'dim_customers') }}
),
orders as (
  select
    cast(order_id as integer) as order_id,
    cast(customer_id as integer) as customer_id,
    cast(amount as double) as amount
  from {{ ref('orders') }}
)
select
  c.customer_id,
  c.customer_name,
  c.customer_tier,
  sum(o.amount) as total_revenue
from orders o
join customers c
  on o.customer_id = c.customer_id
group by 1, 2, 3
order by 1
