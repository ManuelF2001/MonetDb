# Definições comuns; é incluído pelos outros scripts.
BASE="${MONETDB_BASE:-$HOME/monetdb}"
PORT="${MONETDB_PORT:-50000}"
TPCH="$BASE/src/sql/benchmarks/tpch"
export PATH="$BASE/install/bin:$PATH"
export DOTMONETDBFILE="$BASE/cliente.conf"
mkdir -p "$BASE/dados"
# Credenciais por omissão do MonetDB, só para o servidor local de testes.
[ -f "$DOTMONETDBFILE" ] || printf 'user=monetdb\npassword=monetdb\n' > "$DOTMONETDBFILE"
sql() { mclient -p "$PORT" -d tpch "$@"; }
