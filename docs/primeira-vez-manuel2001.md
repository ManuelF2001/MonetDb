# Primeira tarefa no PC manuel2001

É neste PC que está o material original da tese: a pasta `Desktop\Tese` e ficheiros dentro do WSL. Ainda não está no repositório.

1. No WSL, clonar para `~/MonetDb` (não em `/mnt/c`): `git clone https://github.com/ManuelF2001/MonetDb ~/MonetDb`.
2. Procurar o que existe **antes** de copiar e mostrar a lista ao Manuel:
   - Windows, visto do WSL: `/mnt/c/Users/<utilizador>/Desktop/Tese`
   - WSL: notas, scripts, SQL e código do MonetDB em `~`
3. Depois de ele confirmar, copiar (não mover):
   - papers e plano de trabalho para `material/`
   - scripts e SQL para `scripts/` e `sql/`, sem substituir os que já cá estão
   - notas para `docs/`
4. Deixar de fora: a base de dados (`dbfarm`, `dados`), binários, o código-fonte e a compilação do MonetDB, palavras-passe, e documentos com assinaturas ou números de identificação, salvo se o Manuel os pedir.
5. Se já houver um MonetDB compilado no WSL, ver a versão (`mserver5 --version`) e se aceita `set sys.pipeline = true;`. Se aceitar, usar esse e registar o commit em `docs/instalar-monetdb.md`. Só compilar de novo se não aceitar.
6. Confirmar que o repositório está privado, fazer commit só em nome do Manuel e `git push`.
7. Apagar este ficheiro e a referência no `CLAUDE.md` quando estiver feito.
