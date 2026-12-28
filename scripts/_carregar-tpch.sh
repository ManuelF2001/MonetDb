# Funções partilhadas: carregam os dados do TPC-H e criam as vistas.
# Não se corre sozinho. Quem o chama define antes: REPO, SRC e a função q (o mclient).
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
q "$REPO/sql/04-vista-q9b.sql" > /dev/null
