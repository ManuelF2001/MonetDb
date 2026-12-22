# Primeira tarefa no PC manuel2001

É neste PC que está o material original da tese: a pasta `Desktop\Tese` e ficheiros dentro do WSL. Ainda não está no repositório.

1. No WSL, clonar para `~/MonetDb` (não em `/mnt/c`): `git clone https://github.com/ManuelF2001/MonetDb ~/MonetDb`.
2. Procurar o que existe **antes** de copiar e mostrar a lista ao Manuel:
   - Windows, visto do WSL: `/mnt/c/Users/<utilizador>/Desktop/Tese`
   - WSL: notas, scripts, SQL e código do MonetDB em `~`
3. Depois de ele confirmar, copiar (não mover):
   - papers e plano de trabalho para `material/privado/` (ver o ponto 6)
   - scripts e SQL para `scripts/` e `sql/`, sem substituir os que já cá estão
   - notas para `docs/`
4. Deixar de fora: a base de dados (`dbfarm`, `dados`), binários, o código-fonte e a compilação do MonetDB, palavras-passe, e documentos com assinaturas ou números de identificação, salvo se o Manuel os pedir.
5. **Já há um MonetDB compilado e aceita `sys.pipeline`: não compilar de novo.** Segundo o `SETUP_MONETDB.md` da pasta `Tese`:
   - `~/monetdb`: código-fonte, commit `8e973f661d`. É aqui que está o `q12.test`.
   - `~/monetdb-dev`: o programa instalado. Não tem testes.
   - `~/farms/tpc` (porta 50001): bases `SF-1` (TPC-H) e `tpcds`. `~/farms/teste`: porta 50000.
   - Confirmar o `q12.test`: `sha256sum ~/monetdb/sql/benchmarks/tpch/Tests/q12.test` deve dar `5a818c31be352c65c128061088a1d49acea68fa91e1bb752cd8a4c77e4139438`.
6. **O repositório está público por agora** (decisão do Manuel, 22 dez 2026). Enquanto estiver, não enviar papers (direitos de autor), o plano de trabalho assinado nem notas de reuniões: ficam só no PC, em `material/privado/`, que o git ignora. Quando passar a privado, perguntar ao Manuel se os quer enviar.
7. Repetir a análise neste PC, com o MonetDB que já existe e numa porta livre:
   ```bash
   export MONETDB_SRC=~/monetdb MONETDB_BIN=~/monetdb-dev/bin MONETDB_PORT=50010
   scripts/arrancar.sh && scripts/explicar.sh q12
   ```
   Os resultados guardados foram obtidos num servidor na nuvem com 2 núcleos; comparar os planos e medir os tempos de novo aqui.
8. Commit só em nome do Manuel e `git push`.
9. Apagar este ficheiro e a referência no `CLAUDE.md` quando estiver feito.
