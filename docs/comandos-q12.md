# q12 na interface do MonetDB: folha curta

Substitui os passos 1 a 9 do PDF "Comandos do MonetDB, sem scripts". Serve para o manuel2001 e para o B65.

## 1. Uma só vez por PC

No terminal **Ubuntu** (não no PowerShell). Se já tens a pasta `~/MonetDb`, troca a primeira linha por `git -C ~/MonetDb pull`.

```bash
git clone https://github.com/ManuelF2001/MonetDb ~/MonetDb
bash ~/MonetDb/scripts/preparar-q12.sh
```

Cria a base `q12`, com os dados do teste e as tabelas ×100, e guarda a query com o nome `q12`. Ocupa cerca de 2,3 GB. No fim tem de mostrar MAIL 64/86 e SHIP 61/96.

## 2. Sempre que quiseres abrir

```bash
source ~/usar-dev.sh
monetdbd start ~/farms/teste
mclient -d q12
```

Aparece `sql>`. Se disser que o `monetdbd` já está a correr, está tudo bem.

Para acabar: `\q`, e depois `monetdbd stop ~/farms/teste`.

## 3. Na reunião, por esta ordem

Tudo dentro do `sql>`.

**Os dados e o resultado**

```sql
select count(*) from lineitem;
select count(*) from orders;
select * from q12;
```

**O plano sem pipeline: um `algebra.join`**

```sql
set sys.pipeline = false;
\|grep -E "join|hash|pipelines"
explain physical select * from q12;
```

O `\|grep` mostra só as linhas que interessam, em vez das cerca de 80 do plano.

**O plano com pipeline: `fhash.build`, `language.pipelines` e `fhash.probe`**

```sql
set sys.pipeline = true;
explain physical select * from q12;
```

**Só se perguntarem pelo hash join a sério: aparece `oahash`**

```sql
set schema tx100sh;
explain physical select * from q12;
```

**Voltar ao normal**

```sql
\|
set schema sys;
```

Enquanto o `\|grep` está ligado, os resultados normais ficam escondidos. O `\|` sozinho desliga-o.

## 4. Comandos úteis: ver coisas dentro da interface

| Comando | O que mostra |
|---|---|
| `\d` | as tabelas e vistas |
| `\d lineitem` | colunas e chaves de uma tabela |
| `\d q12` | o texto da query guardada |
| `\w-1` | linhas inteiras, sem cortar (`\w0` volta ao normal) |
| `\f raw` | resultados sem moldura (`\f sql` volta à tabela) |
| `\>/tmp/plano.txt` | manda os resultados para um ficheiro (`\>` volta ao ecrã) |
| `\t performance` | tempo de cada query (`\t none` desliga) |
| `\help explain` | a sintaxe de um comando |
| `\?` | todos os comandos `\` |

Versão, threads, e motor ligado neste momento:

```sql
select name, value from sys.env()
where name in ('revision', 'gdk_nr_threads');
select value from sys.var() where name = 'pipeline';
```

## 5. Comandos úteis: perceber a query

**Os vários planos**

| Antes de `select * from q12;` | O que mostra |
|---|---|
| `explain` | o plano relacional: a árvore de joins e filtros |
| `explain show details` | o mesmo, com o número de linhas **estimado** |
| `explain before physical` | o MAL antes dos otimizadores |
| `explain physical` | o MAL que vai mesmo correr |
| `trace` | corre a query e mede cada instrução |

**As cinco instruções mais lentas**

```sql
trace select * from q12;
select ticks as usec, substring(stmt, 1, 90) as instrucao
from sys.tracelog() order by ticks desc limit 5;
```

A linha `function user.main` é o tempo total. Dentro de um pipeline, o tempo de cada instrução é a soma de todas as threads.

**Que algoritmo o clássico escolheu**

```sql
set sys.pipeline = false;
trace select * from q12;
select ticks as usec, splitpart(stmt, '#', 2) as algoritmo
from sys.tracelog() where stmt like '%algebra.join%';
```

Dá `mergejoin_void`. Depois de `set schema tx100sh;` dá `hashjoin`, uma linha por pedaço da mitosis.

**Quantos pedaços fez a mitosis** (clássico, tabelas ×100)

```sql
set schema tx100sh;
\|grep -c algebra.join
explain physical select * from q12;
\|
```

Deve dar um por thread: 12 no manuel2001, se o servidor usar as 12.

**A hash table que o clássico deixa guardada** (`hashes`, em bytes)

```sql
select * from q12;
select "column", count, hashes
from sys.storage('tx100sh', 'orders')
where "column" = 'o_orderkey';
```

Fica a 0 enquanto o clássico não fizer esse join; depois são cerca de 13 MB. É a que ele reutiliza na vez seguinte.

**Comparar os dois motores**

```sql
\t performance
set sys.pipeline = false;
select * from q12;
select * from q12;
set sys.pipeline = true;
select * from q12;
select * from q12;
\t none
set schema sys;
```

Ignora a primeira de cada par e olha para o `run`. Uma repetição serve para mostrar, não para concluir.

## 6. Se algo falhar

| Aparece | Fazer |
|---|---|
| `mclient: command not found` | `source ~/usar-dev.sh` |
| não liga à base | `monetdbd start ~/farms/teste` |
| a porta 50000 está ocupada (B65) | desligar o servidor antigo: `pkill -INT mserver5` |
| um `select` não mostra nada | falta desligar o filtro: `\|` |
