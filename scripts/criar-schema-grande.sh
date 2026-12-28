#!/usr/bin/env bash
# Cria o schema tx500 na base ~/farms/direta/tpch: os dados do teste 500 vezes maiores
# (30 milhões de linhas em lineitem), com chaves estrangeiras e as vistas q9, q9b e q12.
# Outro tamanho: bash scripts/criar-schema-grande.sh 1000   (schema tx1000, 60 milhões)
# Para apagar: drop schema tx500 cascade;
set -eu
N="${1:-500}"
case "$N" in *[!0-9]*|"") echo "Uso: bash scripts/criar-schema-grande.sh [vezes]" >&2; exit 1;; esac
REPO="$(cd "$(dirname "$0")/.." && pwd)"

if [ -x "$HOME/monetdb-dev/bin/mserver5" ]; then            # manuel2001
  BIN="$HOME/monetdb-dev/bin"; SRC="$HOME/monetdb"
elif [ -x "$HOME/tese-monetdb/install/bin/mserver5" ]; then # B65
  BIN="$HOME/tese-monetdb/install/bin"; SRC="$HOME/tese-monetdb/src"
else
  echo "Não encontrei o MonetDB. Ver docs/instalar-monetdb.md." >&2; exit 1
fi
export PATH="$BIN:$PATH"
[ -f ~/usar-dev.sh ] || echo "export PATH=$BIN:\$PATH" > ~/usar-dev.sh
[ -f ~/.monetdb ]    || printf 'user=monetdb\npassword=monetdb\n' > ~/.monetdb
unset DOTMONETDBFILE

DB="$HOME/farms/direta/tpch"
PORTA=50011   # só para a instalação, para não chocar com outro servidor
LOG="$HOME/farms/direta/criar-grande.log"
[ -d "$DB" ] || { echo "Falta a base. Corre primeiro: bash scripts/criar-base-mserver5.sh" >&2; exit 1; }
LIVRE=$(df -Pk "$DB" | awk 'NR==2 {print int($4 / 1048576)}')
PRECISO=$(( N / 50 + 2 ))
[ "$LIVRE" -ge "$PRECISO" ] || { echo "Só há $LIVRE GB livres; são precisos cerca de $PRECISO GB." >&2; exit 1; }
mserver5 --dbpath="$DB" --set mapi_port=$PORTA > "$LOG" 2>&1 &
PID=$!
trap 'kill $PID 2>/dev/null || true; wait $PID 2>/dev/null || true' EXIT
q() { mclient -p "$PORTA" -d tpch "$@"; }

for i in $(seq 60); do
  q -s "select 1" > /dev/null 2>&1 && break
  if ! kill -0 $PID 2>/dev/null; then
    echo "O mserver5 não arrancou. Se tens esta base aberta noutro terminal, fecha-a com Ctrl+C e repete." >&2
    tail -3 "$LOG" >&2; exit 1
  fi
  sleep 1
done

conta() { q -f csv -s "$1"; }
if [ "$(conta "select count(*) from sys.schemas where name = 'tx$N'")" = 1 ]; then
  if [ "$(conta "select count(*) from sys.tables t, sys.schemas s where t.schema_id = s.id and s.name = 'tx$N' and t.name = 'q12'")" = 1 ]; then
    echo "O schema tx$N já existe."; exit 0
  fi
  echo "O schema tx$N ficou a meio. Apago-o e volto a criar."
  q -s "drop schema tx$N cascade" > /dev/null
fi
echo "A criar o schema tx$N (demora alguns minutos)..."
V="$(mktemp)"
sed "s/@N@/$N/g" "$REPO/sql/05-schema-grande.sql" > "$V"
q -e "$V" > "$V.out" 2>&1 || { tail -5 "$V.out" >&2; exit 1; }
{ echo "set schema tx$N;"
  echo "create view q9 as"; awk '/^query/ {on=1; next} /^----/ {exit} on' "$SRC/sql/benchmarks/tpch/Tests/q9.test"; echo ";"
  sed "s/^set schema sys;/set schema tx$N;/" "$REPO/sql/04-vista-q9b.sql"
  sed -n '/^set schema sys;/,/^set schema tx100fk;/p' "$REPO/sql/03-vistas-q12.sql" | sed "1s/sys/tx$N/; \$d"
} > "$V"
q "$V" > /dev/null

CERTO="$(conta "select (select count(*) from sys.q9 a join tx$N.q9 b on a.nation = b.nation and a.o_year = b.o_year and a.sum_profit * $N = b.sum_profit) = 173")"
conta "select count(*) || ' linhas em lineitem' from tx$N.lineitem"
[ "$CERTO" = true ] || { echo "Atenção: os totais da q9 não batem certo com $N vezes a base pequena." >&2; exit 1; }
echo "Pronto: os 173 totais da q9 são exatamente $N vezes os da base pequena."
echo "Para usar, no mclient: set schema tx$N;"
