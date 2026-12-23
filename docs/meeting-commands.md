# TPC-H q12 in MonetDB: classic vs pipeline

I run the same query on both engines and compare how each one does the join.

## 1. Start

```bash
source ~/usar-dev.sh
monetdbd start ~/farms/teste
mclient -d tpch
```

I use two versions of the data:

| Schema | `lineitem` | `orders` | Foreign key |
|---|---|---|---|
| `sys` | 60,175 rows | 15,000 rows | yes |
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

The join is now split into `fhash.build` and `fhash.probe`, each inside a `language.pipelines` block that the workers run in parallel.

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

## 6. Hash join: pipeline engine, larger tables

```sql
set sys.pipeline = true;
\|grep oahash
explain physical select * from q12;
\|
```

Without the foreign key, the pipeline engine needs a real hash join:

| Step | What happens |
|---|---|
| `oahash.new` | creates one hash table shared by all workers |
| `oahash.build` | inserts the filtered `lineitem` keys |
| `oahash.frequency` | counts repeated keys |
| `oahash.probe` | looks up every key from `orders` |
| `oahash.expand`, `oahash.explode` | write one row per match |

The size of the table is fixed in the plan from an estimate: 406,202 rows. Only 30,700 rows actually pass the filter. This is where my thesis comes in: choosing the join strategy at run time, using the real size.
