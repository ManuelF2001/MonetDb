# Tese: junção no MonetDB

Material de trabalho da dissertação, partilhado entre os dois PCs.

- **Relatório:** [`relatorios/q12-join-explicado.pdf`](relatorios/q12-join-explicado.pdf)
- **Verificação do relatório (ler antes de o citar):** [`docs/verificacao-q12.md`](docs/verificacao-q12.md)
- **A tese explicada:** [`docs/contexto-tese.md`](docs/contexto-tese.md)
- **Meeting cheat sheet (English):** [`docs/meeting-commands.md`](docs/meeting-commands.md)
- **Criar a base da reunião:** `bash scripts/criar-base-mserver5.sh` (uma vez por PC)
- **30 milhões de linhas para testar:** `bash scripts/criar-schema-grande.sh` (schema `tx500`)
- **q9 explained (English):** [`relatorios/q9-join-explained.pdf`](relatorios/q9-join-explained.pdf), commands in [`docs/meeting-commands-q9.md`](docs/meeting-commands-q9.md)
- **Comandos para correr as queries na interface:** [`docs/comandos-q12.md`](docs/comandos-q12.md)
- **Instalar o MonetDB:** [`docs/instalar-monetdb.md`](docs/instalar-monetdb.md)
- **Estado da tese:** [`docs/estado-da-tese.md`](docs/estado-da-tese.md)

## No outro PC
1. No Ubuntu/WSL: `git clone https://github.com/ManuelF2001/MonetDb ~/MonetDb`.
2. Abrir a pasta no Claude Code e dizer: *"Lê o CLAUDE.md e instala o MonetDB."*

## Manter sincronizado
`git pull` antes de trabalhar; no fim `git add -A && git commit -m "..." && git push`. O GitHub não sincroniza sozinho.
