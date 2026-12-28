# TPC-H q12 in MonetDB: classic vs pipeline

I run the same query on both engines and compare how each one does the join.

## 1. Start

I use two terminals.

Terminal 1, the server:

```bash
source ~/usar-dev.sh
monetdbd stop ~/farms/teste
mserver5 --dbpath=$HOME/farms/direta/tpch --pipeline
```

It is ready when it says `Listening for connection requests`. If `monetdbd` was not running, the second line gives an error that I ignore.

Terminal 2, the queries:

```bash
source ~/usar-dev.sh
mclient -d tpch
```

To close: `\q` in terminal 2, then `Ctrl+C` in terminal 1.

I use three versions of the data. The foreign key is `lineitem.l_orderkey` → `orders.o_orderkey`.

| Schema | `lineitem` | `orders` | Foreign key |
|---|---|---|---|
| `sys` | 60,175 rows | 15,000 rows | yes |
| `tx100` | 100 times more, sorted | 100 times more, sorted | no |
| `tx100sh` | 100 times more, shuffled | 100 times more, shuffled | no |

## 2. The query and its result

```sql
set schema sys;
select count(*) from lineitem;
select count(*) from orders;
select * from q12;
```

q12 joins `orders` with `lineitem` and counts high and low priority orders for MAIL and SHIP.

## 3. Classic engine

```sql
set sys.pipeline = false;
\|grep -E "join|hash|pipelines"
explain physical select * from q12;
\|
```

The join is a single `algebra.join`. The plan does not say which algorithm it uses: MonetDB picks it at run time.

## 4. Pipeline engine

```sql
set sys.pipeline = true;
\|grep -E "join|hash|pipelines"
explain physical select * from q12;
\|
```

The join is now split in two: `fhash.build` reads `orders`, then `fhash.probe` reads the filtered `lineitem` rows. Each one sits inside a `language.pipelines` block, where workers take slices of up to 100,000 rows. These tables are small, so each has only one slice.

There is no hashing by value here. The foreign key already gives the position of the matching order, so `fhash` is just an array lookup.

## 5. Mitosis: classic engine, larger tables

```sql
set schema tx100sh;
set sys.pipeline = false;
\|grep -c algebra.join
explain physical select * from q12;
\|
```

This counts the `algebra.join` copies in the plan. Mitosis splits `lineitem` into pieces, normally one per thread, and each piece gets its own join.

In section 3 there was only one join because the table was too small to split. The pipeline engine does not use mitosis: its workers pick up slices as they go.

## 6. Which algorithm does classic pick?

`explain` only shows `algebra.join`, so I run the query with `trace` to see the choice. First, the sorted tables:

```sql
set schema tx100;
trace select * from q12;
select splitpart(stmt, '#', 2) as algorithm
from sys.tracelog() where stmt like '%algebra.join%';
```

Then the shuffled ones:

```sql
set schema tx100sh;
trace select * from q12;
select splitpart(stmt, '#', 2) as algorithm
from sys.tracelog() where stmt like '%algebra.join%';
```

Same plan, different algorithm: `mergejoin_int` when the keys are sorted, `hashjoin` when they are shuffled. There is one row per mitosis piece. The hash table is kept, so later runs say `using existing hash`.

The pipeline engine cannot switch like this: its algorithm is already written in the plan.

## 7. Hash join: pipeline engine, larger tables

```sql
set schema tx100sh;
set sys.pipeline = true;
\|grep oahash
explain physical select * from q12;
\|
```

Without the foreign key, the pipeline engine needs a real hash join. The sides also swap: it builds on the filtered `lineitem` and probes with `orders`.

| Step | What happens |
|---|---|
| `oahash.new` (two for the join) | creates two tables shared by all workers: one for the keys, one for repeated keys |
| `oahash.build` (first) | inserts each distinct `l_orderkey` once |
| `oahash.frequency` | counts how many times each key appears |
| `oahash.build` (second) | stores every row of a key, because one order can have several lines |
| `oahash.probe` | looks up every key from `orders` |
| `oahash.expand`, `oahash.explode` | write one row per match, using the counts and the second table |

The `oahash.new` with size 5 belongs to the `GROUP BY`, not to the join.

The initial size of both tables is set in the plan from an estimate: 406,202 rows. Only 30,700 rows actually pass the filter. The tables can grow, but they never shrink. This is where my thesis comes in: choosing the join strategy at run time, using the real size.
