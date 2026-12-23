# MonetDB meeting cheat sheet: TPC-H q12

Keep this open during the meeting. Everything after step 1 is typed at the `sql>` prompt.

## 1. Open and close

```bash
source ~/usar-dev.sh
monetdbd start ~/farms/teste
mclient -d tpch
```

If it says `monetdbd` is already running, just carry on. To leave: `\q`, then `monetdbd stop ~/farms/teste`.

| Schema | Data | Use it to show |
|---|---|---|
| `sys` | original test data, `lineitem` has 60,175 rows | the plain q12 plan |
| `tx100sh` | 100 times bigger, shuffled, no foreign key | mitosis and the real hash join |

## 2. Data and result

```sql
set schema sys;
select count(*) from lineitem;
select count(*) from orders;
select * from q12;
```

Expected: MAIL 64 / 86, SHIP 61 / 96.

## 3. Plan without pipeline (classic engine)

```sql
set sys.pipeline = false;
\|grep -E "join|hash|pipelines"
explain physical select * from q12;
\|
```

**Look for:** one `algebra.join`. The algorithm is chosen when it runs, not in the plan.

`\|grep` hides normal results while it is on. `\|` alone turns it off.

## 4. Plan with pipeline

```sql
set sys.pipeline = true;
\|grep -E "join|hash|pipelines"
explain physical select * from q12;
\|
```

**Look for:** `fhash.build` and `fhash.probe` inside `language.pipelines` blocks. The foreign key already stores the matching row position, so `fhash` is an array lookup, not hashing by value.

## 5. Mitosis (classic engine, big tables)

```sql
set schema tx100sh;
set sys.pipeline = false;
\|grep -c algebra.join
explain physical select * from q12;
\|
```

**Look for:** the number of `algebra.join` copies, normally one per thread. The small tables show only 1, because mitosis does not split below about 100,000 rows. The pipeline engine does not use mitosis: its workers take slices while the query runs.

## 6. The real hash join (pipeline, big tables)

```sql
set schema tx100sh;
set sys.pipeline = true;
\|grep oahash
explain physical select * from q12;
\|
```

| Instruction | What it does |
|---|---|
| `oahash.new` | creates the shared hash table, sized from an **estimate** (406,202) |
| `oahash.build` | inserts the filtered `lineitem` keys |
| `oahash.frequency` | counts repeated keys |
| `oahash.probe` | looks up every `orders` key |
| `oahash.expand`, `oahash.explode` | produce one output row per match |

The `oahash.new(nil:str, 5)` line belongs to the `GROUP BY`, not to the join.

## 7. Interesting commands

### Which algorithm did the classic engine pick?

```sql
set schema sys;
set sys.pipeline = false;
trace select * from q12;
select ticks as usec, splitpart(stmt, '#', 2) as algorithm
from sys.tracelog() where stmt like '%algebra.join%';
```

Small tables: `mergejoin_void`. Now the big ones:

```sql
set schema tx100sh;
trace select * from q12;
select ticks as usec, splitpart(stmt, '#', 2) as algorithm
from sys.tracelog() where stmt like '%algebra.join%';
```

Expected: `hashjoin`, one row per mitosis piece. After the first run it says `using existing hash`.

### Estimated versus real size of the hash table

```sql
select count(*) as real_rows, count(distinct l_orderkey) as real_keys
from tx100sh.lineitem
where l_shipmode in ('MAIL', 'SHIP')
and l_commitdate < l_receiptdate and l_shipdate < l_commitdate
and l_receiptdate >= date '1994-01-01'
and l_receiptdate < date '1995-01-01';
```

Real: 30,700 rows and 28,500 keys. Estimate: 406,202. This gap is a good reason to decide at run time.

### The hash table the classic engine keeps

```sql
set schema tx100sh;
set sys.pipeline = false;
select * from q12;
select "column", count, hashes
from sys.storage('tx100sh', 'orders')
where "column" = 'o_orderkey';
```

`hashes` is in bytes, about 13 MB. The next query can reuse it.

### Slowest instructions

```sql
set schema tx100sh;
set sys.pipeline = true;
trace select * from q12;
select ticks as usec, substring(stmt, 1, 90) as instruction
from sys.tracelog() order by ticks desc limit 8;
```

`function user.main` is the total time. Inside a pipeline, each time is the sum over all workers.

### Compare the two engines

```sql
set schema tx100sh;
\t performance
set sys.pipeline = false;
select * from q12;
select * from q12;
set sys.pipeline = true;
select * from q12;
select * from q12;
\t none
```

Ignore the first run of each pair and read `run`. This is a demo, not a benchmark.

### Turn mitosis off

```sql
set schema tx100sh;
set sys.pipeline = false;
set optimizer = 'no_mitosis_pipe';
\|grep -c algebra.join
explain physical select * from q12;
\|
set optimizer = 'default_pipe';
```

Expected: 1.

### Other plan views

```sql
set schema sys;
explain select * from q12;
explain show details select * from q12;
explain before physical select * from q12;
```

In order: the relational plan, the same plan with estimated row counts, and the MAL program before the MAL optimizers.

### Other queries

`q1` to `q22` are all saved in `sys`. Good ones for joins:

```sql
set schema sys;
select * from q5;
select * from q9;
select * from q3 limit 10;
```

Add the limit yourself for `q2` (100), `q3` (10), `q10` (20), `q18` (100) and `q21` (100).

### Engine, version and threads

```sql
select value from sys.var() where name = 'pipeline';
select name, value from sys.env()
where name in ('revision', 'gdk_nr_threads');
select current_schema;
```

### Client shortcuts

| Command | Effect |
|---|---|
| `\d` | list tables and views |
| `\d lineitem` | columns and keys of a table |
| `\d q12` | text of the saved query |
| `\w-1` | do not cut long lines (`\w0` goes back) |
| `\>/tmp/plan.txt` | send output to a file (`\>` goes back to the screen) |
| `\help explain` | syntax of a command |

## 8. If something looks wrong

| Problem | Fix |
|---|---|
| a query prints nothing | the filter is still on: type `\|` |
| the counts are 100 times too big | you are in `tx100sh`: `set schema sys;` |
| `no such table` for `q3`, `q5`... | same fix: `set schema sys;` |
| `mclient: command not found` | `source ~/usar-dev.sh` |
| cannot connect | `monetdbd start ~/farms/teste` |
