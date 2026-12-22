#!/usr/bin/env bash
# Arranca o servidor e, na primeira vez, carrega o TPC-H SF 0.01 que vem no código-fonte.
set -euo pipefail
. "$(dirname "$0")/env.sh"
if ! sql -s "select 1" >/dev/null 2>&1; then
  nohup mserver5 --dbpath="$BASE/dados/tpch" --set mapi_port="$PORT" \
    --set gdk_nr_threads="${THREADS:-$(nproc)}" > "$BASE/servidor.log" 2>&1 &
  for _ in $(seq 60); do sql -s "select 1" >/dev/null 2>&1 && break; sleep 1; done
fi
sql -s "select 1" >/dev/null || { tail "$BASE/servidor.log"; exit 1; }
if ! sql -s "select count(*) from sys.lineitem" >/dev/null 2>&1; then
  tmp=$(mktemp -d)
  python3 - "$TPCH/Tests" "$tmp" <<'PY'
import re, sys
for n in ("create", "load"):
    blocos = re.split(r"\n\s*\n", open(f"{sys.argv[1]}/{n}.test").read())
    sql = [b.strip().split("\n", 1)[1] + ";" for b in blocos if b.strip().startswith("statement ok")]
    open(f"{sys.argv[2]}/{n}.sql", "w").write("\n".join(sql) + "\n")
PY
  # o load usa caminhos relativos à pasta Tests
  ( cd "$TPCH/Tests" && sql "$tmp/create.sql" && sql "$tmp/load.sql" )
  sql -s "analyze sys"
fi
sql -s "select count(*) as lineitem from sys.lineitem"
