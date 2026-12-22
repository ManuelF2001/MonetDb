# A tese, para o Claude que chega de novo (PC B65)

Lê isto antes de ajudar o Manuel. Resume o que está no PC manuel2001, que não vês daqui. O repositório é público: não há aqui notas de reuniões nem texto de papers.

## O problema
Um **join** junta linhas de duas tabelas com a mesma chave. Um **hash join** faz isso em duas fases:
- **build**: põe as chaves de uma tabela (de preferência a menor) numa *hash table*;
- **probe**: para cada linha da outra tabela, procura a chave nessa hash table.

Cada procura salta para uma posição imprevisível da memória. Se a hash table cabe na cache, custa poucos nanossegundos. Se não cabe, cada procura espera pela RAM.

Há duas famílias de solução:

| | Tabela única (*no-partitioning*) | Particionado (*radix join*) |
|---|---|---|
| Ideia | todos os threads partilham uma hash table | cortar as duas tabelas em pedaços que cabem na cache |
| Ganha quando | a hash table cabe na cache | a hash table é muito maior do que a cache |
| Custo | esperas pela RAM quando é grande | copiar as duas tabelas antes de juntar |

**Objetivo da tese:** um hash join paralelo no MonetDB que escolha a estratégia **em runtime**, conforme o tamanho real da hash table. É isto que "dinâmico" quer dizer.

## O MonetDB em cinco ideias
1. É **colunar**: cada coluna é um array (BAT). As linhas identificam-se pela posição (OID).
2. O SQL vira um programa **MAL**, que se vê com `EXPLAIN PHYSICAL`.
3. Há **dois motores** no mesmo servidor, escolhidos com `SET sys.pipeline = false|true`:

| | Clássico | Pipeline (novo) |
|---|---|---|
| Processa | a coluna inteira, instrução a instrução | fatias de 100 000 linhas, cada uma por todas as operações |
| Hash join | `algebra.join` → `BATjoin` (`gdk/gdk_join.c`) | `oahash.*` (`monetdb5/modules/pp_hash.c`) |
| Escolhe o algoritmo | ao executar | ao gerar o plano |
| Hash table | encadeada (*chaining*); fica guardada e é reutilizada | *open addressing* com *linear probing*; criada em cada query |
| Particiona o join | não | não |

4. Com chave estrangeira há um **índice de join** já feito: não há hash join por valor.
5. O pipeline só existe no ramo de desenvolvimento, não na versão estável.

## Onde a tese pode entrar
Pontos vistos no código (commit `5811859`; detalhes em `verificacao-q12.md`):
- `rel_pphash.c:369`: o tamanho da hash table vem da estimativa. O próprio código tem lá o comentário `TODO: change into dynamic where possible`.
- `rel_physical.c:975`: o lado do build decide-se por regras fixas e contagens estimadas, também com um `TODO`.
- `joincost` em `gdk_join.c:3952`: o modelo de custo do clássico conta procuras e comprimento das cadeias, mas não olha para L1, L2, L3 nem TLB.
- Não há caminho particionado para o join em nenhum dos motores.

## O que já foi medido no manuel2001
AMD Ryzen 5 7535HS: 6 núcleos, 12 threads, L2 de 512 KB por núcleo, **L3 de 16 MB**.
- **Programa de teste em C, fora do MonetDB** (12 threads, 33,5 M linhas no probe): até cerca de 1 M linhas no build (cabe na L3) ganha a tabela única; a partir de 4 a 16 M ganha o radix.
- **MonetDB 11.55.9, clássico** (32 M linhas no probe, a quente): cerca de 11 ns por linha com a hash table em cache, e 25 a 34 ns quando passa para a RAM.
- **TPC-H SF 1, commit `8e973f661d`** (22 queries, 5 repetições): somas a quente de 1871 ms no clássico e 1723 ms no pipeline. A q12 foi mais lenta no pipeline: 56 contra 43,5 ms.
- O código do MonetDB ainda **não** foi alterado.

São medições em WSL2 ou Windows, com poucas repetições: servem de orientação, não de resultado final.

## Como ajudar o Manuel
- Conceitos novos: explicar do zero, com exemplos de poucas linhas.
- Exemplos vêm dos `qN.test` do TPC-H, sempre com `EXPLAIN PHYSICAL` sem e com pipeline.
- Dizer o que foi medido, o que foi lido no código e o que é hipótese.
- Este PC (B65) tem outro processador: ver `lscpu` e **não misturar tempos** dos dois PCs.

## Por onde começar no B65
1. `docs/verificacao-q12.md`: o PDF da q12 tem uma conclusão errada, explicada lá.
2. Instalar com `docs/instalar-monetdb.md` e correr `scripts/explicar.sh q12`.
3. Comparar o plano com `resultados/q12/`. Deve ser igual; os tempos não.
