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
. "$REPO/scripts/_carregar-tpch.sh"
q -s "select * from q12"
echo "Pronto (deve dar MAIL 64/86 e SHIP 61/96). Para abrir: mclient -d tpch"
if existe q12; then
  echo "A base antiga \"q12\" já não é precisa. Para a apagar: monetdb stop q12; monetdb destroy q12"
fi
