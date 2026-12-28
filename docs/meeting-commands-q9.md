# TPC-H q9 in MonetDB: classic vs pipeline

## 1. Start

I use two terminals: one for the server, one for the queries.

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

`--pipeline` makes the pipeline the default. I created this database directly with `mserver5`, so it needs no key.

## 2. The query

```sql
select * from q9;
```

Profit per country and year, only for "green" parts. 173 rows, five joins.

## 3. Classic

```sql
set sys.pipeline = false;
\|grep -E "join|likeselect"
explain physical select * from q9;
\|
```

Five `algebra.join`. "Green" is only filtered before the last one, so all 60,175 `lineitem` rows go through three joins.

The algorithm it picked for each join:

```sql
trace select * from q9;
select ticks, splitpart(stmt, '#', 2) as algorithm
from sys.tracelog() where stmt like '%algebra.join%';
```

Three `mergejoin_void`, which use the foreign key, and two `hashjoin`.

## 4. Pipeline

```sql
set sys.pipeline = true;
\|grep -E "likeselect|hash.(build|probe|combined_probe)"
explain physical select * from q9;
\|
```

"Green" is filtered first, so only 3,223 `lineitem` rows are left after the first probe.

- `fhash`, four joins: array lookup with the foreign key.
- `oahash`, one join: real hash join, `lineitem` with the filtered `partsupp`.

## 5. Same query, better plan for classic

`q9b` is q9 with two conditions written another way. The result is the same:

| q9 | q9b |
|---|---|
| `s_suppkey = l_suppkey` | `s_suppkey = ps_suppkey` |
| `p_partkey = l_partkey` | `p_partkey = ps_partkey` |

```sql
set sys.pipeline = false;
\|grep -E "join|likeselect"
explain physical select * from q9b;
\|
```

Now `likeselect` comes first, and `lineitem` goes through one hash join instead of two.

## 6. More data: 30 million rows

`tx500` has the same data 500 times, with foreign keys.

```sql
set schema tx500;
select count(*) from lineitem;
\t performance
set sys.pipeline = false;
select * from q9;
select * from q9b;
set sys.pipeline = true;
select * from q9;
\t none
```

I run each one a few times and compare `run`. On a cloud machine with 2 cores:

| | q9 | q9b |
|---|---|---|
| Classic | 1.6 s | 0.7 s |
| Pipeline | 1.0 s | 1.1 s |

The hash table sizes in the pipeline plan come from estimates:

```sql
\|grep oahash.new
explain physical select * from q9;
\|
set schema sys;
```

The join expects 50,000 rows and gets 214,000, so the table has to grow. The last line is the `GROUP BY`: it expects 3.3 million groups and there are 173.

## 7. gdb

I leave the client with `\q` and stop the server with `Ctrl+C`. In terminal 1 I start it again inside `gdb`, with one thread so it is easier to follow:

```bash
export PATH=~/monetdb-debug/bin:$PATH
DB=$HOME/farms/direta/tpch
gdb --args mserver5 --dbpath=$DB --pipeline --set gdk_nr_threads=1
```

```text
set debuginfod enabled off
set breakpoint pending on
break OAHASHbuild
run
```

In terminal 2 I run q9. It stops inside the hash join:

```bash
mclient -d tpch -s "select * from q9"
```

Back in terminal 1:

```text
bt 3
tbreak pp_hash.c:1745
continue
print cnt
print h->size
```

428 rows go into a table with 8,192 slots.

To finish the query:

```text
delete 1
continue
```

To close: `Ctrl+C`, then `signal SIGTERM`, then `quit`.

## 8. Close

`\q` in terminal 2, then `Ctrl+C` in terminal 1.
