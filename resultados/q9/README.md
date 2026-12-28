# Resultados da q9

Planos `explain physical` da q9 (TPC-H SF 0.01, com chaves estrangeiras), MonetDB `8e973f661d`, máquina na nuvem com 2 núcleos.

- `sf001-classic.explain.txt`: motor clássico, 5 `algebra.join`.
- `sf001-pipeline.explain.txt`: pipeline, 4 joins com `fhash` e 1 com `oahash`.

O teste oficial do MonetDB (`q9.test`) passa nesta base. 

## Tempos em SF 1

A quente, 9 execuções cada, campo `run` do `mclient -tperf`, 2 núcleos na nuvem. São só uma indicação: repetir no manuel2001.

| Query | Motor | Mediana | Intervalo |
|---|---|---|---|
| q9 | clássico | 280 ms | 255 a 342 ms |
| q9b | clássico | 139 ms | 123 a 159 ms |
| q9 | pipeline | 157 ms | 147 a 196 ms |
| q9b | pipeline | 161 ms | 150 a 194 ms |

A `q9b` (`sql/04-vista-q9b.sql`) é a q9 com `s_suppkey = ps_suppkey` e `p_partkey = ps_partkey` em vez de ligar a `lineitem`. O resultado é igual.
