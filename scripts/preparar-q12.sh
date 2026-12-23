#!/usr/bin/env bash
# Corre UMA vez por PC: cria a base "tpch" com os dados dos testes, as tabelas x100
# e as vistas q1 a q22 (uma por query do TPC-H). Pode voltar a correr-se: não toca no que já existir.
# Depois, em cada terminal: source ~/usar-dev.sh; monetdbd start ~/farms/teste; mclient -d tpch
set -eu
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

FARM="$HOME/farms/teste"
if [ ! -d "$FARM" ]; then
  mkdir -p "$HOME/farms"
  monetdbd create "$FARM"
  monetdbd set port=50000 "$FARM"
fi
monetdbd get status "$FARM" | grep -qE "^status +monetdbd" || { monetdbd start "$FARM"; sleep 1; }
PORTA="$(monetdbd get port "$FARM" | awk '/^port/ {print $2}')"

existe() { monetdb -p "$PORTA" status "$1" >/dev/null 2>&1; }
if ! existe tpch; then
  monetdb -p "$PORTA" create tpch
  monetdb -p "$PORTA" release tpch
fi
q() { mclient -p "$PORTA" -d tpch "$@"; }
tem() { [ "$(q -f csv -s "select count(*) from sys.tables t, sys.schemas s where t.schema_id = s.id and s.name = '$1' and t.name = '$2'")" = 1 ]; }

if ! tem sys lineitem; then
  echo "A carregar os dados do teste..."
  T="$(mktemp -d)"
  cd "$SRC/sql/benchmarks/tpch/Tests"
  for f in create load; do
    { sed '/^query/,$d; /^statement ok$/d; s/^$/;/' "$f.test"; echo ';'; } > "$T/$f.sql"
    q "$T/$f.sql" > /dev/null
  done
  q -s "analyze sys" > /dev/null
fi
if ! tem tx100sh lineitem; then
  echo "A criar as tabelas x100 (pode demorar um minuto)..."
  q "$REPO/sql/01-escalar-x100.sql" > /dev/null
  q "$REPO/sql/02-baralhar.sql" > /dev/null
fi

# Uma vista por query: "select * from q3;" em vez de colar o texto.
# O MonetDB não aceita LIMIT numa vista: na q2, q3, q10, q18 e q21 acrescenta-se ao usar.
V="$(mktemp)"
corpo() { awk '/^query/ {on=1; next} /^----/ {exit} on' "$SRC/sql/benchmarks/tpch/Tests/$1.test" | sed -E 's/^ *limit +[0-9]+ *$//I'; }
echo "set schema sys;" > "$V"
tem sys revenue0 || echo "create view revenue0 (supplier_no, total_revenue) as
  select l_suppkey, sum(l_extendedprice * (1 - l_discount)) from lineitem
  where l_shipdate >= date '1996-01-01' and l_shipdate < date '1996-01-01' + interval '3' month
  group by l_suppkey;" >> "$V"                              # a q15 precisa desta
for n in $(seq 22); do
  { echo "create or replace view q$n as"; corpo "q$n"; echo ";"; } >> "$V"
done
q "$V" > /dev/null
q "$REPO/sql/03-vistas-q12.sql" > /dev/null
q -s "select * from q12"
echo "Pronto (deve dar MAIL 64/86 e SHIP 61/96). Para abrir: mclient -d tpch"
if existe q12; then
  echo "A base antiga \"q12\" já não é precisa. Para a apagar: monetdb stop q12; monetdb destroy q12"
fi
