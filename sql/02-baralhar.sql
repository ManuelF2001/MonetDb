create schema tx100sh; set schema tx100sh;
create table orders as select * from tx100.orders order by mod(cast(o_orderkey as bigint)*7919, 1000003);
create table lineitem as select * from tx100.lineitem order by mod(cast(l_orderkey as bigint)*104729+l_linenumber, 1000033);
analyze tx100sh;
