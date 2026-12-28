# TPC-H q9 in MonetDB: classic vs pipeline

## 1. Start

I use two terminals: one for the server, one for the queries.

Terminal 1, the server:

```bash
source ~/usar-dev.sh
monetdbd stop ~/farms/teste
DB=~/farms/teste/tpch
KEY="monet_vault_key=$DB/.vaultkey"
mserver5 --dbpath=$DB --set $KEY --pipeline
```

It is ready when it says `Listening for connection requests`.

Terminal 2, the queries:

```bash
source ~/usar-dev.sh
mclient -d tpch
```

`--pipeline` makes the pipeline the default. The key is needed because I made this database with `monetdb create`.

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

## 5. gdb, only if they ask

Before the meeting, only once:

```bash
sudo apt install gdb
bash ~/MonetDb/scripts/compilar-debug.sh
```

I leave the client with `\q` and stop the server with `Ctrl+C`. In terminal 1 I start it again inside `gdb`, with one thread so it is easier to follow:

```bash
export PATH=~/monetdb-debug/bin:$PATH
gdb --args mserver5 --dbpath=$DB --set $KEY --pipeline --set gdk_nr_threads=1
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

## 6. Close

`\q` in terminal 2, then `Ctrl+C` in terminal 1.
