select
  cast(customer_id as integer) as customer_id,
  cast(customer_name as varchar) as customer_name,
  cast(customer_tier as varchar) as customer_tier
from {{ ref('customers') }}
