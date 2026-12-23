#!/usr/bin/env bash
# Corre UMA vez por PC: cria a base "q12" com os dados do q12.test, as tabelas x100
# e a vista q12. Pode voltar a correr-se: não toca no que já existir.
# Depois, em cada terminal: source ~/usar-dev.sh; monetdbd start ~/farms/teste; mclient -d q12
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

if ! monetdb -p "$PORTA" status q12 >/dev/null 2>&1; then
  monetdb -p "$PORTA" create q12
  monetdb -p "$PORTA" release q12
fi
q() { mclient -p "$PORTA" -d q12 "$@"; }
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
q "$REPO/sql/03-vistas-q12.sql" > /dev/null
q -s "select * from q12"
echo "Pronto (deve dar MAIL 64/86 e SHIP 61/96). Para abrir: mclient -d q12"
