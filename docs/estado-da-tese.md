# Estado da tese

- **Título:** Otimização da operação de junção no sistema MonetDB (Mestrado em Engenharia Informática, UMinho).
- **Objetivo:** hash join paralelo, dinâmico e consciente da cache. "Dinâmico" = escolher em runtime a estratégia (particionar ou não, parâmetros, paralelismo) conforme o tamanho da hash table.
- **Orientação:** Prof. José Orlando Pereira; coorientador Niels Nes (MonetDB Solutions). Lucas Pereira, da MonetDB Solutions, também acompanha.
- **Meta:** julho de 2027. O resultado será open source.

## Feito
- Papers indicados pelos orientadores lidos; faltam as referências desses papers.
- q12 analisada sem e com pipeline: `relatorios/q12-join-explicado.pdf`, com verificação e correções em `docs/verificacao-q12.md`.
- No PC manuel2001: MonetDB compilado (commit `8e973f661d`), TPC-H e TPC-DS SF 1 corridos nos dois motores.
- q9 analisada nos dois motores: `relatorios/q9-join-explained.pdf`, comandos em `docs/meeting-commands-q9.md`, planos em `resultados/q9/`.
- `mserver5` direto, log `ALGO`, `gdb` e um só thread testados na nuvem com a versão `8e973f661d`; falta correr no manuel2001.
- O Lucas cria as bases diretamente com o `mserver5`, por isso não usa a `monet_vault_key`. Base igual com `scripts/criar-base-mserver5.sh` (`~/farms/direta/tpch`).

## Pistas da q9
1. A ordem dos joins muda: o clássico leva as 60 175 linhas por três joins e só filtra no fim; o pipeline filtra primeiro e fica com 3 223.
2. Com duas condições escritas de outra forma (`q9b`), o clássico passa `lineitem` por um hash join em vez de dois: com 30 milhões de linhas (`tx500`) vai de 1,59 para 0,71 s, contra 1,05 s do pipeline (2 núcleos, nuvem). Neste teste, o ganho do pipeline na q9 vem do plano, não do hash join.
3. A estimativa sai baixa (SF 1: 10 000 linhas para 42 656 reais) e três das quatro tabelas crescem de 32 768 para 131 072 posições. Na q12 saía alta.
4. O join com `partsupp` usa `oahash` com três condições, embora a chave estrangeira já dê a linha. O `fhash` só é usado com uma condição (`rel_pphash.c:363`). Hipótese por testar: podia ser `fhash`.

## Pistas da q12
1. A hash table é dimensionada pela estimativa (406 202 linhas para 30 700 reais): cerca de 12 MB em vez de 1,5 MB. Num ensaio na nuvem, com o tamanho certo o `oahash.probe` gastou 34 a 55 % menos CPU.
2. No pipeline a estratégia de join fica fixa no plano; no clássico é escolhida em runtime.
3. Não há particionamento no join do pipeline (só no `GROUP BY`): todos os workers escrevem numa tabela partilhada.
4. O que atrasa o pipeline na q12 sem FK é o probe de 1,5 milhões de encomendas, não o build. O clássico procura só as 30 700 linhas filtradas.
5. Com chaves repetidas, `oahash.explode` faz uma segunda pesquisa por linha de saída.

## A seguir (sugestões)
- [x] Repetir com a q9.
- [ ] Repetir com outras queries de join: q3 (três tabelas), q14, q5.
- [ ] Gerar TPC-H SF1 ou SF10 verdadeiro com `dbgen` e medir numa máquina com mais núcleos.
- [x] Folha curta de comandos (`docs/comandos-q12.md`), testada na nuvem com os commits dos dois PCs.
- [x] Ler `oahash.build` e `_OAHASHprobe1` em `pp_hash.c` (resumo em `docs/verificacao-q12.md`).
- [ ] Repetir o ensaio do tamanho da tabela no manuel2001 (L2 de 512 KB, L3 de 16 MB).
- [ ] Ver os ramos `pp_hashjoin` e `ppbench` do MonetDB.
