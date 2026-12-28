-- A mesma q9, com as condições do WHERE escritas de outra forma: supplier e part ligam-se
-- a partsupp em vez de a lineitem. O resultado é igual, mas o motor clássico passa lineitem por um hash join em vez de dois.
set schema sys;
create or replace view q9b as
select nation, o_year, sum(amount) as sum_profit
from (
  select n_name as nation, extract(year from o_orderdate) as o_year,
         l_extendedprice * (1 - l_discount) - ps_supplycost * l_quantity as amount
  from part, supplier, lineitem, partsupp, orders, nation
  where ps_suppkey = l_suppkey
    and ps_partkey = l_partkey
    and s_suppkey = ps_suppkey
    and p_partkey = ps_partkey
    and o_orderkey = l_orderkey
    and s_nationkey = n_nationkey
    and p_name like '%green%'
) as profit
group by nation, o_year
order by nation, o_year desc;
