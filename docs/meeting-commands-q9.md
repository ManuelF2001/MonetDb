# TPC-H q9 in MonetDB: classic vs pipeline

q9 has five joins instead of one. This time I start the server myself with `mserver5`, and I follow the plan down to the C code.

I use two terminals: one for the server, one for the queries.

## 1. Start the server myself

Terminal 1:

```bash
source ~/usar-dev.sh
monetdbd stop ~/farms/teste
DB=~/farms/teste/tpch
mserver5 --dbpath=$DB --set monet_vault_key=$DB/.vaultkey --pipeline
```

It is ready when it says `Listening for connection requests`. If `monetdbd` was not running, the second line gives an error that I can ignore.

| Option | What it does |
|---|---|
| `--dbpath` | opens this database directly, without `monetdbd` |
| `--set monet_vault_key` | needed because `monetdb create` made this database. Without it, the login fails |
| `--pipeline` | makes the pipeline engine the default |

Terminal 2:

```bash
source ~/usar-dev.sh
mclient -d tpch
```

`mserver5` replaces `monetdbd start`, not `mclient -d`: I still need the client to type queries.

## 2. The query and its result

```sql
select * from q9;
```

q9 gives the profit per country and year, only for parts with "green" in the name. It returns 173 rows.

## 3. Classic engine

```sql
set sys.pipeline = false;
\|grep -E "join|likeselect"
explain physical select * from q9;
\|
```

Five `algebra.join`. The filter on "green" only comes before the last one, so all 60,175 `lineitem` rows go through three joins first.

To see the algorithm chosen for each join:

```sql
trace select * from q9;
select ticks, splitpart(stmt, '#', 2) as algorithm
from sys.tracelog() where stmt like '%algebra.join%';
```

Three are `mergejoin_void` (the foreign key already gives the position) and two are `hashjoin`. `ticks` is the time in microseconds.

## 4. Pipeline engine

```sql
set sys.pipeline = true;
\|grep -E "likeselect|hash.(build|probe|combined_probe)"
explain physical select * from q9;
\|
```

The order is different: "green" is filtered first, and only 3,223 of the 60,175 `lineitem` rows survive the first probe.

| In the plan | Join |
|---|---|
| `fhash` (four times) | `part`, `nation`, `supplier`, `orders`: array lookup by position |
| `oahash` (once) | `lineitem` with the filtered `partsupp`: a real hash join on three columns |

## 5. From a plan line to the C code

The plan says `oahash.build`. This gives the C function behind it:

```sql
select distinct "module", "function", address
from sys.malfunctions()
where "module" in ('fhash', 'oahash')
  and "function" in ('new', 'build', 'probe', 'combined_probe');
```

Then, in a terminal, the file and line:

```bash
cd ~/monetdb/monetdb5/modules
grep -nE "^(FHASH|OAHASH)(new|build|probe)" pp_hash.c
```

`OAHASHbuild` is at line 1563 of `monetdb5/modules/pp_hash.c`.

For the classic engine I turn the log on for one query. Each log line has the file, the line and the function:

```sql
set sys.pipeline = false;
call logging.setcomplevel('ALGO', 'DEBUG');
select * from q9;
call logging.resetcomplevel('ALGO');
```

```bash
grep gdk_join.c ~/farms/teste/tpch/mdbtrace.log | cut -c1-200
```

It shows `gdk/gdk_join.c:1020 mergejoin_void` and `gdk/gdk_join.c:3250 hashjoin`. The same can be set when the server starts, with `--logging=ALGO=DEBUG`, but then it logs everything and the file grows fast.

## 6. Raw output and timers

```bash
mclient -d tpch -fraw -tperf -s "select * from q9"
mclient -d tpch -fraw -tclock -s "select * from q9"
```

`-fraw` prints the rows without the table box, which is easier to save and compare. The timers come from `-t`:

| Timer | Time spent |
|---|---|
| `sql` | reading the SQL and making the plan |
| `opt` | optimising the plan |
| `run` | running it: the one I compare |
| `clk` | total seen by the client (the only one with `-tclock`) |

To save the plan to a file:

```bash
mclient -d tpch -fraw -s "explain physical select * from q9" > q9-plan.txt
```

I run a query a few times before comparing: the first run is slower.

## 7. gdb with one thread

Only once, to get `gdb` and a build with debug information in `~/monetdb-debug`. My normal install stays as it is:

```bash
sudo apt install gdb
bash ~/MonetDb/scripts/compilar-debug.sh
```

Terminal 1: `Ctrl+C` stops the server from section 1. Then:

```bash
export PATH=~/monetdb-debug/bin:$PATH
DB=~/farms/teste/tpch
KEY="monet_vault_key=$DB/.vaultkey"
gdb --args mserver5 --dbpath=$DB --set $KEY --pipeline --set gdk_nr_threads=1
```

Inside `gdb`:

```text
set debuginfod enabled off
set breakpoint pending on
break OAHASHbuild
run
```

Terminal 2: open `mclient -d tpch` again and run `select * from q9;`. It hangs, because `gdb` stopped the server inside the hash join. Back in terminal 1:

```text
bt 3
tbreak pp_hash.c:1745
continue
print cnt
print h->size
```

`cnt` is 428, the rows that go into the table, and `h->size` is 8192, its number of slots. `bt` shows who called the function: `runMALsequence`, which runs the plan line by line.

To finish the query:

```text
delete 1
continue
```

To close: `Ctrl+C`, then `signal SIGTERM`, then `quit`.

`gdk_nr_threads=1` leaves one worker, so nothing else moves while I step through the code. I only use it for debugging, never to measure times.

## 8. Back to normal

`Ctrl+C` in terminal 1 stops the server. Then, as before:

```bash
source ~/usar-dev.sh
monetdbd start ~/farms/teste
mclient -d tpch
```
