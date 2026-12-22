# Instalar o MonetDB no PC novo (B65)

No manuel2001 já está compilado: ver o ponto 5 de `primeira-vez-manuel2001.md`. Estes scripts instalam em `~/tese-monetdb`.

O motor de pipelines (`sys.pipeline`) **não existe na versão estável** testada (Dec2025, 11.55). Só está no ramo `default`, por isso é preciso compilar. O instalador normal do Windows não serve para esta parte.

## Windows
1. No PowerShell como administrador: `wsl --install -d Ubuntu-24.04`. Reiniciar se pedir e criar o utilizador Ubuntu.
2. Abrir o Ubuntu e clonar este repositório **dentro** do Linux (`~/`), não em `/mnt/c`, que é muito mais lento.

## Ubuntu ou WSL
```bash
scripts/instalar-monetdb.sh      # dependências e compilação
scripts/arrancar.sh              # servidor e TPC-H SF 0.01
scripts/explicar.sh q12          # confirma que tudo funciona
```
No fim, o modo clássico deve mostrar `algebra.join` e o pipeline `fhash.build` e `fhash.probe`.

## Usar à mão
```bash
source scripts/env.sh
mclient -p 50000 -d tpch
```

## Problemas conhecidos
- `running as root is not allowed`: usar um utilizador normal.
- `libxxhash not found`: falta `libxxhash-dev`; o script já o instala.
- Desligar: `pkill -INT mserver5`, só se não houver outro MonetDB a correr.
- Outra porta: `MONETDB_PORT=50001 scripts/arrancar.sh`.
