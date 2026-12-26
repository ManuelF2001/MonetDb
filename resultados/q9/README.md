# Resultados da q9

Planos `explain physical` da q9 (TPC-H SF 0.01, com chaves estrangeiras), MonetDB `8e973f661d`, máquina na nuvem com 2 núcleos.

- `sf001-classic.explain.txt`: motor clássico, 5 `algebra.join`.
- `sf001-pipeline.explain.txt`: pipeline, 4 joins com `fhash` e 1 com `oahash`.

O teste oficial do MonetDB (`q9.test`) passa nesta base. Tempos a quente em SF 1 (9 execuções por motor): clássico 221 a 289 ms, pipeline 145 a 200 ms. São só uma indicação: repetir no manuel2001.
