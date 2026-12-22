# Definições comuns; é incluído pelos outros scripts.
# Não usar ~/monetdb: no PC manuel2001 essa pasta já é o código-fonte.
BASE="${MONETDB_BASE:-$HOME/tese-monetdb}"
PORT="${MONETDB_PORT:-50000}"
# Para usar um MonetDB já compilado: MONETDB_SRC (código-fonte) e MONETDB_BIN (pasta bin).
TPCH="${MONETDB_SRC:-$BASE/src}/sql/benchmarks/tpch"
export PATH="${MONETDB_BIN:-$BASE/install/bin}:$PATH"
export DOTMONETDBFILE="$BASE/cliente.conf"
mkdir -p "$BASE/dados"
# Credenciais por omissão do MonetDB, só para o servidor local de testes.
[ -f "$DOTMONETDBFILE" ] || printf 'user=monetdb\npassword=monetdb\n' > "$DOTMONETDBFILE"
sql() { mclient -p "$PORT" -d tpch "$@"; }
