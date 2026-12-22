# Instruções para o Claude

Repositório da tese do Manuel Fernandes sobre hash join no MonetDB. Responde em português de Portugal.

## Começar
0. No PC **manuel2001**, faz primeiro `docs/primeira-vez-manuel2001.md`: o material original ainda não está aqui.
1. Lê `docs/estado-da-tese.md` e `docs/metodo-explain.md`.
2. Se o MonetDB não estiver instalado, segue `docs/instalar-monetdb.md`. Pergunta antes de instalar o WSL ou usar `sudo`.
3. Confirma com `scripts/arrancar.sh` e `scripts/explicar.sh q12`.

## Como trabalhar
- Exemplos vêm dos `qN.test` do TPC-H no código do MonetDB (`~/monetdb/src/sql/benchmarks/tpch/Tests`).
- Mostra sempre `EXPLAIN PHYSICAL` sem e com `sys.pipeline`, e explica as instruções.
- Confirma o que cada instrução faz no código C e cita o ficheiro. Se não confirmaste, di-lo.
- Separa o que foi medido do que é hipótese. Regista versão, núcleos, threads e se foi a quente ou a frio.
- Muitos conceitos são novos para o Manuel: define os termos na primeira utilização e usa exemplos pequenos.
- Commit do MonetDB usado: `5811859`. Se o mudares, regista-o, porque os planos podem mudar.

## Git
- Commits **só em nome do Manuel**, sem linha de co-autor do Claude.
- `git pull` antes de começar; no fim, commit e push, para os dois PCs ficarem iguais.
- O repositório está público por agora: não enviar papers, documentos assinados nem notas de reuniões (`material/privado/` é ignorado pelo git).
- Não guardar aqui a base de dados, binários nem palavras-passe.
- Atualiza `docs/estado-da-tese.md` quando algo ficar feito ou decidido.

## Mapa
- `relatorios/` PDFs · `resultados/` planos e medições · `scripts/` instalar, arrancar, explicar · `sql/` dados derivados · `material/` papers e plano
