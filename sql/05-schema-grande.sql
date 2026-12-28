-- Multiplica os dados do teste por @N@, no schema tx@N@, com chaves primárias e estrangeiras.
-- Só tem as colunas que a q9 e a q12 usam. Usado por scripts/criar-schema-grande.sh.
-- Cada cópia das linhas de lineitem aponta para partes de cópias diferentes, para os acessos
-- ficarem espalhados como no TPC-H verdadeiro. Os totais dão exatamente @N@ vezes os da base pequena.
create schema tx@N@; set schema tx@N@;
create table nation as select n_nationkey, n_name from sys.nation;
create table supplier as select cast(s_suppkey + s.value * 1000 as int) as s_suppkey, s_nationkey
  from sys.generate_series(0, @N@) s, sys.supplier;
create table part as select cast(p_partkey + s.value * 10000 as int) as p_partkey, p_name
  from sys.generate_series(0, @N@) s, sys.part;
create table partsupp as select cast(ps_partkey + s.value * 10000 as int) as ps_partkey,
    cast(ps_suppkey + s.value * 1000 as int) as ps_suppkey, ps_supplycost
  from sys.generate_series(0, @N@) s, sys.partsupp;
create table orders as select cast(o_orderkey + s.value * 60000 as int) as o_orderkey, o_orderdate, o_orderpriority
  from sys.generate_series(0, @N@) s, sys.orders;
create table lineitem as select cast(l_orderkey + s.value * 60000 as int) as l_orderkey,
    cast(l_partkey + ((s.value + l_orderkey * 7 + l_linenumber * 131) % @N@) * 10000 as int) as l_partkey,
    cast(l_suppkey + ((s.value + l_orderkey * 7 + l_linenumber * 131) % @N@) * 1000 as int) as l_suppkey,
    l_quantity, l_extendedprice, l_discount, l_shipdate, l_commitdate, l_receiptdate, l_shipmode
  from sys.generate_series(0, @N@) s, sys.lineitem;
alter table nation add primary key (n_nationkey);
alter table supplier add primary key (s_suppkey);
alter table supplier add foreign key (s_nationkey) references nation;
alter table part add primary key (p_partkey);
alter table partsupp add primary key (ps_partkey, ps_suppkey);
alter table partsupp add foreign key (ps_suppkey) references supplier;
alter table partsupp add foreign key (ps_partkey) references part;
alter table orders add primary key (o_orderkey);
alter table lineitem add foreign key (l_orderkey) references orders;
alter table lineitem add foreign key (l_partkey, l_suppkey) references partsupp;
analyze tx@N@;
