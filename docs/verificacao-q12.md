# Verificação do relatório da q12 (22 dez 2026)

Verifica `relatorios/q12-join-explicado.pdf` contra o código C (commit `5811859`), os traces guardados e novas execuções num servidor na nuvem (Xeon 2,8 GHz, 2 núcleos, 4 threads, a quente). **Nada foi executado no manuel2001 nem no B65.**

**Conclusão:** a explicação das instruções está certa. A explicação de *porque é que o clássico ganha a quente* está errada, e o ponto sobre o tamanho da tabela precisa de mais detalhe.

## 1. O `q12.test` é o mesmo?
Sim, tanto quanto se pode ver sem correr um comando no WSL:

| Verificação | Resultado |
|---|---|
| `q12.test` no commit do manuel2001 (`8e973f661d`) e no do PDF (`5811859`) | o mesmo ficheiro no git |
| Ficheiro em `~/monetdb/sql/benchmarks/tpch/Tests` no manuel2001 | 616 bytes, igual ao de referência; data do clone (16/12) |
| Query do PDF e resultado esperado (MAIL 64/86, SHIP 61/96) | iguais aos do ficheiro |
| q12 nas duas versões, sem e com pipeline | resultado correto nas quatro execuções |
| Oito planos `EXPLAIN PHYSICAL` guardados, repetidos com `8e973f661d` | todos iguais, tirando o número das variáveis |

Falta comparar o conteúdo do ficheiro no próprio WSL:
```bash
sha256sum ~/monetdb/sql/benchmarks/tpch/Tests/q12.test
# 5a818c31be352c65c128061088a1d49acea68fa91e1bb752cd8a4c77e4139438
```
O `12.sql` de `~/tpc/tpch-scripts/03_run` é outro ficheiro: não foi comparado. E o teste usa SF 0.01, por isso o resultado não é o da base `SF-1`.

Com 12 threads, o plano **clássico** das tabelas ×100 deve ter mais fatias do que as 4 guardadas.

## 2. Confirmado no código
| Afirmação do PDF | Onde |
|---|---|
| O clássico escolhe o algoritmo ao executar; com o lado direito denso usa `mergejoin_void`, sem hash | `gdk/gdk_join.c`, `BATjoin` (4902) |
| `fhash` é um array indexado pelo OID, que guarda slot+1; 0 é vazio | `pp_hash.c`, `FHASHbuild` (1812), `FHASHprobe` (2353) |
| `oahash` usa *linear probing* e insere com *compare-and-swap* | `pp_hash.c`, `OAHASHbuild` (1561) |
| Os workers reservam números de grupo em blocos de 256 | `pp_hash.h`, `HT_PRE_CLAIM` |
| `frequency` usa um lock e devolve a ordem de cada repetição | `pp_hash.c`, `OAHASHadd_freq` (1899) |
| `expand` repete; `explode` faz outra pesquisa por linha de saída | `pp_hash.c` (3505, 3850) |
| Estimativa × 2,52, arredondada para potência de 2 | `pp_hash.c`, `OAHASHnew` (493), `_ht_create` |
| Fatias de 100 000 linhas | `sql/storage/sql_storage.h`, `DEFAULT_PARTSIZE` |
| 30 700 linhas filtradas, 28 500 chaves distintas | medido de novo |

## 3. Errado: porque é que o clássico ganha a quente
**O PDF diz** que o clássico ganha porque reutiliza a hash table e o pipeline reconstrói a sua.

**Não é isso**, por duas razões:
- Com dados ordenados o clássico usou `mergejoin_int`: não há hash table nenhuma, e ganhou na mesma.
- Reconstruir é barato. No `trace`, as duas `oahash.build` somam 5 a 8 ms de CPU, contra 33 a 40 ms do `oahash.probe` (107 ms nas novas execuções).

**A causa principal é o lado do probe:**

| | Faz build com | Faz probe com |
|---|---|---|
| Clássico, baralhado | `orders` (hash já guardada) | 30 700 linhas filtradas da `lineitem` |
| Pipeline | 30 700 linhas filtradas | **1 500 000** linhas de `orders` |

O pipeline faz cerca de 49 vezes mais procuras. A mesma query **sem o join** demora o mesmo nos dois motores:

| Mediana de 15 execuções, 2 rondas (ms) | Clássico | Pipeline |
|---|---|---|
| Só filtros, ordenado | 50,1 / 50,7 | 51,4 / 47,3 |
| Só filtros, baralhado | 45,9 / 49,6 | 51,5 / 50,9 |
| Com join, ordenado | 116,1 / 54,5 | 76,7 / 85,1 |
| Com join, baralhado | 52,0 / 64,0 | 84,6 / 95,3 |

O 116,1 foi a primeira medição depois de criar as tabelas; é provável que inclua aquecimento.

A hash guardada continua a contar: é ela que permite ao clássico procurar só 30 700 linhas. Sem ela teria de a construir sobre 1,5 milhões, o que ajuda a explicar a 1.ª execução lenta.

**Frase corrigida:** *a quente, o clássico ganha porque só procura as linhas filtradas; o pipeline procura todas as encomendas.*

## 4. Incompleto: o tamanho da hash table
Os 12 MB do PDF são o espaço **reservado** pela primeira tabela, não o que se percorre:
- `gids` (8 bytes × 2^20 = **8 MB**) é acedido em posições espalhadas pela função de hash (`xxHash`). É o que pesa no probe.
- `vals` (4 bytes × 2^20 = 4 MB) é indexado pelo número do grupo e só o início é usado.

E há uma **segunda tabela** que o PDF não conta (`X_11`, para chaves repetidas): 24 bytes × 2^20 = **25 MB** reservados.

Com a estimativa certa (28 500), `gids` teria 2^17 posições: 1 MB.

**O tamanho pesa mesmo?** O PDF só o supunha. Alterei temporariamente o `OAHASHnew` no servidor para usar 28 500 em vez de 406 202:

| CPU do `oahash.probe` (ms, mediana de 5) | Estimativa atual | Tamanho certo | Diferença |
|---|---|---|---|
| Ordenado, ronda 1 / 2 | 91,3 / 92,6 | 54,8 / 61,4 | −40 % / −34 % |
| Baralhado, ronda 1 / 2 | 119,5 / 106,7 | 53,9 / 49,1 | −55 % / −54 % |

A query completa também melhorou nas quatro comparações, mas entre 1 % e 23 %, com muito ruído. É um indício, **não um resultado para a tese**: repetir no manuel2001, onde 8 MB não cabem na L2 (512 KB) mas cabem na L3 (16 MB).

## 5. O que o PDF não diz e interessa à tese
- **A tabela cresce, mas nunca encolhe.** Acima de cerca de 70 % de ocupação passa para 4 vezes o tamanho (`ht_rehash`, linha 352), com todos os workers parados. Uma estimativa baixa corrige-se; uma alta não.
- **Estimativas de 160 milhões de linhas ou mais são trocadas por 8500** (`_estimate` em `rel_pphash.c`), e a tabela cresce por *rehash*.
- **O join do pipeline nunca particiona neste commit**, e não só "neste plano": o particionamento por valor só é criado para o `GROUP BY` (`rel_physical.c:716`).
- **O tamanho mínimo é 8192 posições**: o `oahash.new(nil, 5)` do `GROUP BY` não cria 5.
- **Na q12 o join não é o mais caro**: a comparação de datas (`batcalc.between`) gasta mais. Para estudar o join, q3, q5 ou q9 podem ser melhores.

## 6. Por confirmar
- Os tempos, em qualquer dos PCs do Manuel.
- O efeito de mais núcleos na tabela partilhada.
- Quanto custa a frio cada parte (hash, leitura, outros).

## 7. Repetir o ensaio do tamanho
Em `OAHASHnew`, depois de ler `size`, acrescentar e recompilar:
```c
if (size == 406202 && getenv("EXP_EST")) size = atoll(getenv("EXP_EST"));
```
Arrancar o servidor com `EXP_EST=28500` ou `EXP_EST=406202`, usando os dados de `sql/01-escalar-x100.sql` e `sql/02-baralhar.sql`. Fazê-lo num ramo à parte e não o deixar no código.
