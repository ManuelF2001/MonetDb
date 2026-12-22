# Resultados da q12 (22 dez 2026)

Medido num servidor na nuvem, não nos PCs do Manuel. MonetDB 58.0.0, ramo `default`, commit `5811859`; 4 threads, 2 núcleos Xeon a 2,1 GHz.
`*.explain.txt` é a saída de `EXPLAIN PHYSICAL`; `*.trace.txt` traz os resultados da query e `sys.tracelog()`.

| Dados | Clássico (ms) | Pipeline (ms) | Join clássico |
|---|---|---|---|
| original, com FK | 2,32 | 2,54 | `mergejoin_void` |
| ×100, com FK | 52,54 | 55,10 | sobre OIDs |
| ×100, sem FK | 54,27 | 65,36 | `mergejoin_int` |
| ×100, sem FK, baralhado | 54,13 | 68,79 | `hashjoin using existing hash` |
| idem, 1.ª execução | 128 / 136 / 143 | 73 / 72 / 88 | hash ainda por criar |

Medianas de 30 execuções a quente, exceto a última linha (3 medições a frio, em tabelas recém-criadas).
Os dados ×100 são réplicas do SF 0.01 com chaves deslocadas, não um TPC-H SF1.
