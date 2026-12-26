#!/usr/bin/env bash
# Compila o MonetDB em modo Debug numa pasta à parte, para usar com o gdb.
# Não toca na instalação normal. Uso: bash scripts/compilar-debug.sh
set -euo pipefail
SRC="${MONETDB_SRC:-$HOME/monetdb}"
OUT="${MONETDB_DEBUG:-$HOME/monetdb-debug}"
[ -f "$SRC/CMakeLists.txt" ] || { echo "Não encontro o código do MonetDB em $SRC (define MONETDB_SRC)."; exit 1; }
cmake -S "$SRC" -B "$OUT/build" -DCMAKE_INSTALL_PREFIX="$OUT" -DCMAKE_BUILD_TYPE=Debug \
  -DSTRICT=OFF -DTESTING=OFF -DPY3INTEGRATION=OFF -DRINTEGRATION=OFF
cmake --build "$OUT/build" -j"$(nproc)" --target install > "$OUT/build.log" 2>&1 \
  || { tail -20 "$OUT/build.log"; exit 1; }
"$OUT/bin/mserver5" --version | sed -n 1p
echo "Pronto: $OUT/bin/mserver5"
