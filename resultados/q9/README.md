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

## Tempos com 30 milhões de linhas (`tx500`)

Mesmas condições. O schema cria-se com `scripts/criar-schema-grande.sh`.

| Query | Motor | Mediana | Intervalo |
|---|---|---|---|
| q9 | clássico | 1,59 s | 1,39 a 2,21 s |
| q9b | clássico | 0,71 s | 0,67 a 0,75 s |
| q9 | pipeline | 1,05 s | 0,98 a 1,10 s |
| q9b | pipeline | 1,06 s | 0,98 a 1,30 s |

Só com a condição do `supplier` mudada: 0,75 a 0,81 s. Só com a do `part`: 0,68 a 0,71 s. Trocar só a ordem das condições no texto não muda nada (3 execuções cada, clássico).

Estimativas no plano do pipeline: join 50 000 linhas (reais 214 000; três tabelas crescem a partir de 131 072 posições); `GROUP BY` 3 341 562 grupos (reais 173).
