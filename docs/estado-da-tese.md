# Estado da tese

- **Título:** Otimização da operação de junção no sistema MonetDB (Mestrado em Engenharia Informática, UMinho).
- **Objetivo:** hash join paralelo, dinâmico e consciente da cache. "Dinâmico" = escolher em runtime a estratégia (particionar ou não, parâmetros, paralelismo) conforme o tamanho da hash table.
- **Orientação:** Prof. José Orlando Pereira; coorientador Niels Nes (MonetDB Solutions). Lucas Pereira, da MonetDB Solutions, também acompanha.
- **Meta:** julho de 2027. O resultado será open source.

## Feito
- Papers indicados pelos orientadores lidos; faltam as referências desses papers.
- q12 analisada sem e com pipeline: `relatorios/q12-join-explicado.pdf`.

## Pistas da q12
1. A hash table é dimensionada pela estimativa (406 202 linhas para 30 700 reais): cerca de 12 MB em vez de 1,5 MB.
2. No pipeline a estratégia de join fica fixa no plano; no clássico é escolhida em runtime.
3. Neste plano não há particionamento: todos os workers escrevem numa tabela partilhada.
4. Com chaves repetidas, `oahash.explode` faz uma segunda pesquisa por linha de saída.

## A seguir (sugestões)
- [ ] Repetir com outras queries de join: q3 (três tabelas), q14, q5.
- [ ] Gerar TPC-H SF1 ou SF10 verdadeiro com `dbgen` e medir numa máquina com mais núcleos.
- [ ] Ler `oahash.build` e `_OAHASHprobe1` em `pp_hash.c`.
- [ ] Ver os ramos `pp_hashjoin` e `ppbench` do MonetDB.
