#!/usr/bin/env bash
# Corre UMA vez por PC: cria a base ~/farms/direta/tpch diretamente com o mserver5, sem monetdbd.
# Assim o comando de arranque não precisa da monet_vault_key. Traz os dados do teste, as tabelas x100
# e as vistas q1 a q22. Não toca na base antiga (~/farms/teste). Pode voltar a correr-se.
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

DB="$HOME/farms/direta/tpch"
PORTA=50011   # só para a instalação, para não chocar com outro servidor
LOG="$HOME/farms/direta/criar.log"
mkdir -p "$HOME/farms/direta"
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

. "$REPO/scripts/_carregar-tpch.sh"
q -s "select * from q12"
q -s "select count(*) as linhas_q9 from q9"
echo "Pronto (deve dar MAIL 64/86, SHIP 61/96 e 173 linhas na q9)."
echo "Para abrir: mserver5 --dbpath=\$HOME/farms/direta/tpch --pipeline"
