#!/usr/bin/env bash
# Compila o MonetDB (ramo default, commit fixo) em Ubuntu ou WSL2. Correr como utilizador normal.
set -euo pipefail
COMMIT="${MONETDB_COMMIT:-5811859995fee1efecf9c6fcdcc1958a6e8ceee2}"
BASE="${MONETDB_BASE:-$HOME/tese-monetdb}"
if [ "$(id -u)" = 0 ]; then echo "Corre como utilizador normal: o mserver5 recusa-se a correr como root." >&2; exit 1; fi
sudo apt-get update
sudo apt-get install -y git build-essential cmake bison pkg-config python3 libpcre2-dev libreadline-dev \
  libssl-dev liblz4-dev liblzma-dev zlib1g-dev libxxhash-dev
mkdir -p "$BASE/src" && cd "$BASE/src"
[ -d .git ] || { git init -q; git remote add origin https://github.com/MonetDB/MonetDB.git; }
git fetch --depth 1 origin "$COMMIT"
git checkout -q FETCH_HEAD
cmake -S . -B "$BASE/build" -DCMAKE_INSTALL_PREFIX="$BASE/install" -DCMAKE_BUILD_TYPE=Release \
  -DASSERT=OFF -DSTRICT=OFF -DTESTING=OFF -DPY3INTEGRATION=OFF -DRINTEGRATION=OFF
cmake --build "$BASE/build" -j"$(nproc)" --target install
"$BASE/install/bin/mserver5" --version | sed -n 1p
echo "Pronto. A seguir: scripts/arrancar.sh"
