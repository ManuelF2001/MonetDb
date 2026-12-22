#!/usr/bin/env bash
# Uso: scripts/explicar.sh q12 [esquema]
# Extrai a query do teste TPC-H e guarda EXPLAIN PHYSICAL e TRACE, sem e com pipeline.
set -euo pipefail
. "$(dirname "$0")/env.sh"
Q="${1:?indica a query, por exemplo q12}"; S="${2:-sys}"
OUT="$(cd "$(dirname "$0")/.." && pwd)/resultados/$Q"; mkdir -p "$OUT"
python3 - "$TPCH/Tests/$Q.test" "$OUT/$Q.sql" <<'PY'
import re, sys
t = open(sys.argv[1]).read()
m = re.search(r"^query .*?\n(.*?)\n----", t, re.S | re.M)
if not m: sys.exit("Este teste não tem uma query simples; abre o ficheiro e extrai-a à mão.")
open(sys.argv[2], "w").write(m.group(1).strip().rstrip(";") + ";\n")
PY
for par in false:classico true:pipeline; do
  p=${par%%:*}; n="$OUT/$S-${par##*:}"
  { echo "set schema $S; set sys.pipeline=$p; explain physical"; cat "$OUT/$Q.sql"; } | sql -f raw -w 0 > "$n.explain.txt"
  { echo "set schema $S; set sys.pipeline=$p; trace"; cat "$OUT/$Q.sql"; echo "select * from sys.tracelog();"; } | sql -f raw -w 0 > "$n.trace.txt"
  echo "== $par"; grep -oE "(algebra\.\w*join|[fo]a?hash\.\w+)\(" "$n.explain.txt" | sort | uniq -c
done
echo "Ficheiros em $OUT"
