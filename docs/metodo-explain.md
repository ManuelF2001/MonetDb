# Método para analisar queries

Pedido na reunião com a MonetDB: olhar para o plano físico, não só para a query.

1. Escolher a query em `sql/benchmarks/tpch/Tests/qN.test`, no código do MonetDB. **É a fonte dos exemplos a partir de agora.**
2. No `mclient`: `set sys.pipeline = false;`, depois `explain physical <query>`.
3. Repetir com `set sys.pipeline = true;`.
4. Correr `trace <query>` e `select * from sys.tracelog();` para tempos e número de linhas.
5. Explicar cada instrução pelo código C (`monetdb5/modules/`), não de memória.

`scripts/explicar.sh qN` faz os passos 1 a 4.

## Armadilhas já encontradas
- `explain` sozinho mostra o plano lógico; o MAL só aparece com `explain physical`.
- "Pipeline" tem dois sentidos: o motor (`sys.pipeline`) e a lista de otimizadores (`default_pipe`).
- Tabelas com menos de 100 000 linhas dão **uma só fatia**, sem paralelismo real.
- Com chave estrangeira o join usa o índice de join (`fhash`, um array), não um hash join. Para `oahash.*` usar tabelas sem FK (`sql/01-escalar-x100.sql`).
- O clássico reutiliza hash tables já criadas. Medir sempre a quente **e** a frio.
- Com vários workers, o tempo por instrução no `trace` é somado entre threads e pode exceder o tempo real.
- O algoritmo real do `algebra.join` aparece no `trace`, depois do `#`.
