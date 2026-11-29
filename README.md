# Trabalho Prático de IBD — Sistema de Streaming de Vídeos

Projeto completo de Banco de Dados Relacional desenvolvido para **PostgreSQL** referente à Terceira Nota Parcial de Introdução a Bancos de Dados (IBD).

## Estrutura do Projeto

- `01_ddl_esquema.sql`: Criação do schema `streaming`, 11 tabelas normalizadas em 3FN/FNBC, chaves primárias/estrangeiras, restrições `CHECK`/`UNIQUE`, índice único parcial para assinatura ativa, **2 Triggers `PL/pgSQL`** de validação semântica, **2 Views analíticas** (`vw_clientes_perfil` e `vw_filmes_avaliacoes`), comentários de catálogo (`COMMENT ON TABLE`) e índices secundários de desempenho.
- `02_dml_dados_teste.sql`: População inicial com 4 regiões, 8 países, 4 planos, 6 estúdios, 7 gêneros, 12 filmes, disponibilidades regionais, 10 clientes, histórico de assinaturas, 31 sessões de visualização, favoritos (incluindo demonstração de remoção via `DELETE`) e avaliações (incluindo demonstração de alteração via `UPDATE`).
- `03_consultas_obrigatorias.sql`: As 10 consultas obrigatórias especificadas no enunciado (incluindo as abordagens regional 5A e global 5B para a Consulta 5) + 4 consultas analíticas complementares cobrindo todos os indicadores gerenciais descritos no problema.

## Como Executar no PostgreSQL

### Via terminal (`psql`)
```bash
psql -U postgres -d postgres -f 01_ddl_esquema.sql
psql -U postgres -d postgres -f 02_dml_dados_teste.sql
psql -U postgres -d postgres -f 03_consultas_obrigatorias.sql
```

### Via pgAdmin / DBeaver / DataGrip
1. Abra a Query Tool conectada ao banco desejado.
2. Execute os scripts na ordem:
   1. `01_ddl_esquema.sql`
   2. `02_dml_dados_teste.sql`
   3. `03_consultas_obrigatorias.sql`

