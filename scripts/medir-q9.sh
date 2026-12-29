#!/usr/bin/env bash
# Mede a q9 e a q9b nos dois motores e mostra a mediana de 9 execuções a quente.
# O mserver5 tem de estar aberto noutro terminal. Uso: bash scripts/medir-q9.sh [schema]
set -u
S="${1:-tx500}"
[ -f ~/usar-dev.sh ] && . ~/usar-dev.sh
mclient -d tpch -s "select 1 from $S.q9b limit 1" > /dev/null || { echo "Abre primeiro o mserver5 e confirma que o schema $S existe." >&2; exit 1; }
echo "Schema $S, $(nproc) threads, $(lscpu | sed -n 's/^Model name: *//p' | head -1)"
for q in q9 q9b; do for p in false true; do
  { echo "set schema $S; set sys.pipeline = $p;"; for i in $(seq 11); do echo "select * from $q;"; done; } |
    mclient -d tpch -f raw -t performance 2>&1 | grep -oE 'run:[0-9.]+' | cut -d: -f2 | tail -9 | sort -n |
    awk -v q=$q -v m="$([ $p = true ] && echo pipeline || echo classic)" '{v[NR]=$1} END {if (NR==9) printf "%-4s %-9s %8.2f s   (%.2f a %.2f)\n", q, m, v[5]/1000, v[1]/1000, v[9]/1000; else print q, m, "falhou"}'
done; done
