# Trabalho Prático de IBD — Sistema de Streaming de Vídeos

Documentação técnica e acadêmica completa do banco de dados relacional desenvolvido em **PostgreSQL** para a plataforma global de streaming de vídeos.

**Scripts SQL incluídos neste pacote:**
- `00_script_completo_unificado.sql` — Script único consolidado (DDL + DML + 10 Consultas Obrigatórias) para execução direta de uma só vez.
- `01_ddl_esquema.sql` — Esquema físico modular (11 tabelas), restrições de integridade, índice único parcial, *Triggers* `PL/pgSQL`, *Views* e índices secundários.
- `02_dml_dados_teste.sql` — Carga de dados de teste e demonstração de operações DML (`INSERT`, `UPDATE`, `DELETE`).
- `03_consultas_obrigatorias.sql` — As 10 consultas obrigatórias (incluindo variações 5A/5B) e 4 consultas analíticas complementares.
- `README.md` — Instruções de execução no `psql`, pgAdmin ou DBeaver.

---

## 1. Levantamento de Requisitos e Regras de Negócio

1. **Localização e Catálogo Regional**:
   - Cada cliente reside em um país pertencente a uma região de operação da plataforma (*América Latina*, *América do Norte*, *Europa*, *Ásia-Pacífico*).
   - Um filme pode estar disponível em várias regiões, e cada região mantém seu próprio catálogo de obras licenciadas.
2. **Planos e Histórico de Assinaturas**:
   - Os planos variam por preço mensal, limite máximo de dispositivos simultâneos (`1` a `4+`) e qualidade máxima de reprodução (`SD`, `HD`, `Full HD`, `4K`).
   - O cliente pode alterar de plano ao longo do tempo, preservando o histórico completo (`data_inicio` e `data_fim`, onde `NULL` representa a assinatura vigente). Cada cliente possui no máximo **uma** assinatura ativa por vez, e nenhuma assinatura pode iniciar antes da `data_cadastro` do cliente.
3. **Catálogo Audiovisual**:
   - Cada filme armazena título, ano de lançamento, duração em minutos, classificação indicativa (`L`, `10`, `12`, `14`, `16`, `18`), estúdio/produtora, idioma original, sinopse e um ou mais gêneros cinematográficos.
4. **Monitoramento de Consumo (Sessões de Visualização)**:
   - Cada reprodução registra data/hora de início, duração assistida em minutos, dispositivo utilizado e qualidade reproduzida. Um mesmo cliente pode assistir ao mesmo filme múltiplas vezes (total ou parcialmente), respeitando a disponibilidade regional do título e a duração máxima da obra.
5. **Preferências e Engajamento**:
   - **Favoritos**: associação `N:N` entre cliente e filme com `data_favoritado`, permitindo remoção (`DELETE`).
   - **Avaliações**: associação `N:N` entre cliente e filme com nota inteira de `1` a `5`, comentário opcional, `data_avaliacao` e `data_atualizacao`, permitindo alteração (`UPDATE`).

---

## 2. Modelo Conceitual (MER / DER)

### 2.1. Diagrama Entidade-Relacionamento

```mermaid
erDiagram
    REGIAO ||--o{ PAIS : "agrupa"
    PAIS ||--o{ CLIENTE : "residencia"
    CLIENTE ||--o{ ASSINATURA : "possui_historico"
    PLANO ||--o{ ASSINATURA : "modalidade"
    ESTUDIO ||--o{ FILME : "produz"
    FILME ||--o{ FILME_GENERO : "possui"
    GENERO ||--o{ FILME_GENERO : "classifica"
    FILME ||--o{ DISPONIBILIDADE_REGIONAL : "disponivel_em"
    REGIAO ||--o{ DISPONIBILIDADE_REGIONAL : "compoe_catalogo"
    CLIENTE ||--o{ SESSAO_VISUALIZACAO : "realiza"
    FILME ||--o{ SESSAO_VISUALIZACAO : "reproduzido_em"
    CLIENTE ||--o{ FAVORITO : "marca"
    FILME ||--o{ FAVORITO : "favoritado_por"
    CLIENTE ||--o{ AVALIACAO : "avalia"
    FILME ||--o{ AVALIACAO : "avaliado_em"

    REGIAO {
        int id_regiao PK
        varchar nome UK
        varchar sigla UK
    }
    PAIS {
        int id_pais PK
        varchar nome UK
        char codigo_iso UK
        int id_regiao FK
    }
    PLANO {
        int id_plano PK
        varchar nome UK
        numeric preco_mensal
        int max_dispositivos
        varchar qualidade_maxima
    }
    CLIENTE {
        int id_cliente PK
        varchar nome_completo
        varchar email UK
        date data_nascimento
        int id_pais FK
        date data_cadastro
    }
    ASSINATURA {
        int id_assinatura PK
        int id_cliente FK
        int id_plano FK
        date data_inicio
        date data_fim
    }
    ESTUDIO {
        int id_estudio PK
        varchar nome UK
        varchar pais_origem
    }
    GENERO {
        int id_genero PK
        varchar nome UK
    }
    FILME {
        int id_filme PK
        varchar titulo
        int ano_lancamento
        int duracao_minutos
        varchar classificacao_indicativa
        int id_estudio FK
        varchar idioma_original
        text sinopse
    }
    FILME_GENERO {
        int id_filme PK, FK
        int id_genero PK, FK
    }
    DISPONIBILIDADE_REGIONAL {
        int id_filme PK, FK
        int id_regiao PK, FK
        date data_inclusao
    }
    SESSAO_VISUALIZACAO {
        bigint id_sessao PK
        int id_cliente FK
        int id_filme FK
        timestamp data_hora_inicio
        int duracao_minutos
        varchar dispositivo
        varchar qualidade_reproducao
    }
    FAVORITO {
        int id_cliente PK, FK
        int id_filme PK, FK
        timestamp data_favoritado
    }
    AVALIACAO {
        int id_cliente PK, FK
        int id_filme PK, FK
        smallint nota
        text comentario
        timestamp data_avaliacao
        timestamp data_atualizacao
    }
```

### 2.2. Matriz de Cardinalidades `(min, max)`

| Relacionamento | Entidade A | Cardinalidade A -> B | Entidade B | Cardinalidade B -> A | Tipo |
| :--- | :--- | :---: | :--- | :---: | :---: |
| **Agrupa** | `REGIAO` | `(1, N)` | `PAIS` | `(1, 1)` | `1:N` |
| **Residência** | `PAIS` | `(0, N)` | `CLIENTE` | `(1, 1)` | `1:N` |
| **Contrata (Assinatura)** | `CLIENTE` | `(1, N)` | `ASSINATURA` | `(1, 1)` | `1:N` (Histórico) |
| **Modalidade** | `PLANO` | `(0, N)` | `ASSINATURA` | `(1, 1)` | `1:N` |
| **Produz** | `ESTUDIO` | `(1, N)` | `FILME` | `(1, 1)` | `1:N` |
| **Classificação de Gênero** | `FILME` | `(1, N)` | `GENERO` | `(0, N)` | `N:N` (`FILME_GENERO`) |
| **Catálogo Regional** | `FILME` | `(0, N)` | `REGIAO` | `(0, N)` | `N:N` (`DISPONIBILIDADE_REGIONAL`) |
| **Sessão de Visualização** | `CLIENTE` | `(0, N)` | `FILME` | `(0, N)` | Entidade Associativa (`SESSAO_VISUALIZACAO`) |
| **Favorita** | `CLIENTE` | `(0, N)` | `FILME` | `(0, N)` | `N:N` (`FAVORITO`) |
| **Avalia** | `CLIENTE` | `(0, N)` | `FILME` | `(0, N)` | `N:N` (`AVALIACAO`) |

---

## 3. Modelo Lógico Relacional, Normalização e Dicionário de Dados

### 3.1. Justificativa de Normalização (1FN, 2FN, 3FN e FNBC)

- **Primeira Forma Normal (1FN)**: Todos os atributos possuem domínios atômicos. Como um filme pode pertencer a múltiplos gêneros, o atributo multivalorado foi decomposto na relação `filme_genero`.
- **Segunda Forma Normal (2FN)**: Todas as relações com chave primária composta (`filme_genero`, `disponibilidade_regional`, `favorito`, `avaliacao`) possuem atributos não-chave (`data_inclusao`, `data_favoritado`, `nota`, `comentario`) que dependem funcionalmente de toda a chave composta, sem dependências parciais.
- **Terceira Forma Normal (3FN) e FNBC**:
  - Eliminou-se a dependência transitiva `cliente -> pais -> regiao`: o cliente referencia `id_pais`, e `pais` referencia `id_regiao`.
  - Dados de produtoras foram isolados na relação `estudio`, evitando redundância de nomes e países de origem em múltiplos filmes.
  - Em `assinatura` e `sessao_visualizacao`, como o mesmo par `(id_cliente, id_plano)` ou `(id_cliente, id_filme)` pode repetir-se ao longo do tempo, adotou-se chave substituta (`id_assinatura`, `id_sessao`), mantendo todas as dependências funcionais determinadas exclusivamente por superchaves.

### 3.2. Dicionário de Dados Físico

| Tabela | Coluna | Tipo PostgreSQL | Restrições | Descrição |
| :--- | :--- | :--- | :--- | :--- |
| **`regiao`** | `id_regiao` | `SERIAL` | `PK` | Identificador único da região |
| | `nome` | `VARCHAR(80)` | `NOT NULL, UNIQUE` | Nome da região (ex.: América Latina) |
| | `sigla` | `VARCHAR(10)` | `NOT NULL, UNIQUE` | Sigla regional (ex.: LATAM, NA, EUR, APAC) |
| **`pais`** | `id_pais` | `SERIAL` | `PK` | Identificador único do país |
| | `nome` | `VARCHAR(80)` | `NOT NULL, UNIQUE` | Nome oficial do país |
| | `codigo_iso` | `CHAR(2)` | `NOT NULL, UNIQUE` | Código ISO-3166 alfa-2 (BR, AR, US, etc.) |
| | `id_regiao` | `INTEGER` | `FK -> regiao` | Região geográfica à qual o país pertence |
| **`plano`** | `id_plano` | `SERIAL` | `PK` | Identificador do plano de assinatura |
| | `nome` | `VARCHAR(60)` | `NOT NULL, UNIQUE` | Nome comercial do plano |
| | `preco_mensal` | `NUMERIC(10,2)` | `CHECK (>= 0)` | Valor mensal da assinatura |
| | `max_dispositivos` | `INTEGER` | `CHECK (>= 1)` | Limite de telas simultâneas |
| | `qualidade_maxima` | `VARCHAR(15)` | `CHECK (IN ...)` | Resolução máxima (`SD`, `HD`, `Full HD`, `4K`) |
| **`cliente`** | `id_cliente` | `SERIAL` | `PK` | Identificador único do cliente |
| | `nome_completo` | `VARCHAR(150)` | `NOT NULL` | Nome completo do assinante |
| | `email` | `VARCHAR(150)` | `NOT NULL, UNIQUE` | Endereço de e-mail único |
| | `data_nascimento` | `DATE` | `CHECK (<= HOJE)` | Data de nascimento do cliente |
| | `id_pais` | `INTEGER` | `FK -> pais` | País de residência |
| | `data_cadastro` | `DATE` | `CHECK (>= nasc.)` | Data de criação da conta na plataforma |
| **`assinatura`** | `id_assinatura` | `SERIAL` | `PK` | Identificador do registro de assinatura |
| | `id_cliente` | `INTEGER` | `FK -> cliente` | Cliente titular da assinatura |
| | `id_plano` | `INTEGER` | `FK -> plano` | Plano contratado no período |
| | `data_inicio` | `DATE` | `NOT NULL` | Data de início da vigência |
| | `data_fim` | `DATE` | `NULL, CHECK` | Data de término (`NULL` = assinatura ativa) |
| **`estudio`** | `id_estudio` | `SERIAL` | `PK` | Identificador do estúdio/produtora |
| | `nome` | `VARCHAR(120)` | `NOT NULL, UNIQUE` | Nome do estúdio |
| | `pais_origem` | `VARCHAR(80)` | `NULL` | País sede da produtora |
| **`genero`** | `id_genero` | `SERIAL` | `PK` | Identificador do gênero |
| | `nome` | `VARCHAR(60)` | `NOT NULL, UNIQUE` | Nome do gênero (Ação, Drama, etc.) |
| **`filme`** | `id_filme` | `SERIAL` | `PK` | Identificador único do filme |
| | `titulo` | `VARCHAR(200)` | `NOT NULL` | Título da produção audiovisual |
| | `ano_lancamento` | `INTEGER` | `CHECK (>= 1888)` | Ano de lançamento |
| | `duracao_minutos` | `INTEGER` | `CHECK (> 0)` | Duração total da obra em minutos |
| | `classificacao_indicativa`| `VARCHAR(10)` | `CHECK (IN ...)` | Faixa etária (`L`, `10`, `12`, `14`, `16`, `18`) |
| | `id_estudio` | `INTEGER` | `FK -> estudio` | Estúdio responsável pela obra |
| | `idioma_original` | `VARCHAR(50)` | `NOT NULL` | Idioma original do áudio |
| | `sinopse` | `TEXT` | `NOT NULL` | Breve sinopse do filme |
| **`filme_genero`**| `id_filme, id_genero` | `INTEGER` | `PK, FK` | Associação `N:N` entre filme e gênero |
| **`disponibilidade_regional`** | `id_filme, id_regiao` | `INTEGER` | `PK, FK` | Catálogo de filmes disponíveis por região |
| | `data_inclusao` | `DATE` | `NOT NULL` | Data de entrada no catálogo regional |
| **`sessao_visualizacao`** | `id_sessao` | `BIGSERIAL` | `PK` | Identificador único da sessão |
| | `id_cliente` | `INTEGER` | `FK -> cliente` | Cliente que realizou a visualização |
| | `id_filme` | `INTEGER` | `FK -> filme` | Filme reproduzido |
| | `data_hora_inicio` | `TIMESTAMP` | `NOT NULL` | Data e hora de início da sessão |
| | `duracao_minutos` | `INTEGER` | `CHECK (> 0)` | Tempo assistido na sessão (em minutos) |
| | `dispositivo` | `VARCHAR(50)` | `CHECK (IN ...)` | `Smart TV`, `Smartphone`, `Tablet`, `Notebook`, `Desktop`, `Console` |
| | `qualidade_reproducao` | `VARCHAR(15)` | `CHECK (IN ...)` | Qualidade da sessão (`SD`, `HD`, `Full HD`, `4K`) |
| **`favorito`** | `id_cliente, id_filme`| `INTEGER` | `PK, FK` | Filme marcado como favorito pelo cliente |
| | `data_favoritado` | `TIMESTAMP` | `NOT NULL` | Data/hora em que foi favoritado |
| **`avaliacao`** | `id_cliente, id_filme`| `INTEGER` | `PK, FK` | Chave composta (1 avaliação por cliente/filme) |
| | `nota` | `SMALLINT` | `CHECK (1..5)` | Nota inteira atribuída de 1 a 5 |
| | `comentario` | `TEXT` | `NULL` | Comentário opcional sobre o filme |
| | `data_avaliacao` | `TIMESTAMP` | `NOT NULL` | Data/hora da avaliação original |
| | `data_atualizacao` | `TIMESTAMP` | `NULL` | Data/hora da última alteração da nota |

---

## 4. Consultas Obrigatórias e Resultados Esperados

### Consulta 1 — Filmes disponíveis na região `'América Latina'`
| id_filme | titulo | ano_lancamento | duracao_minutos | classificacao_indicativa |
| :---: | :--- | :---: | :---: | :---: |
| 1 | Além do Horizonte Estelar | 2024 | 142 | 12 |
| 3 | Código Fantasma | 2025 | 128 | 16 |
| 2 | Crônicas do Sertão Digital | 2023 | 118 | 14 |
| 11 | Fronteira de Gelo | 2020 | 121 | 14 |
| 6 | Órbita Silenciosa | 2023 | 134 | 14 |
| 7 | Risos em Família | 2021 | 92 | L |
| 8 | Segredos da Patagônia | 2024 | 88 | 10 |
| 9 | Tempestade Solar | 2022 | 115 | 14 |
| 5 | Vento de Tóquio | 2024 | 96 | L |

### Consulta 2 — Filmes favoritos do cliente `'Ana Beatriz Silva'` (`ana.silva@email.com`)
| id_filme | titulo | data_favoritado |
| :---: | :--- | :---: |
| 5 | Vento de Tóquio | `2025-08-25 14:00:00` |
| 6 | Órbita Silenciosa | `2025-08-19 23:10:00` |
| 1 | Além do Horizonte Estelar | `2025-08-02 22:50:00` |

### Consulta 3 — Filmes do gênero `'Ficção Científica'` com média de avaliação >= 4
| id_filme | titulo | media_avaliacao | total_avaliacoes |
| :---: | :--- | :---: | :---: |
| 1 | Além do Horizonte Estelar | 4.75 | 4 |
| 6 | Órbita Silenciosa | 4.50 | 2 |

### Consulta 4 — Filmes sem sessão de visualização em `'01/08/2025'` a `'31/08/2025'`
| id_filme | titulo | ano_lancamento |
| :---: | :--- | :---: |
| 11 | Fronteira de Gelo | 2020 |
| 12 | Memórias Submersas | 2023 |
| 10 | Noite Sem Rastro | 2025 |

### Consulta 5 — Visualizações e minutos assistidos em `'08/2025'` para cada filme disponível na região `'América Latina'`
| id_filme | titulo | total_visualizacoes (5A: regional) | total_minutos_assistidos (5A) |
| :---: | :--- | :---: | :---: |
| 1 | Além do Horizonte Estelar | 3 | 424 |
| 6 | Órbita Silenciosa | 2 | 268 |
| 3 | Código Fantasma | 3 | 256 |
| 2 | Crônicas do Sertão Digital | 2 | 236 |
| 5 | Vento de Tóquio | 2 | 192 |
| 7 | Risos em Família | 2 | 137 |
| 9 | Tempestade Solar | 1 | 115 |
| 8 | Segredos da Patagônia | 1 | 88 |
| 11 | Fronteira de Gelo | 0 | 0 |

### Consulta 6 — Total de horas assistidas pela cliente `'Ana Beatriz Silva'` em agosto/2025 por gênero
| genero | total_sessoes | total_minutos | total_horas_assistidas |
| :--- | :---: | :---: | :---: |
| Ficção Científica | 2 | 276 | 4.60 |
| Ação | 3 | 270 | 4.50 |
| Suspense | 3 | 262 | 4.37 |
| Drama | 2 | 214 | 3.57 |
| Documentário | 2 | 206 | 3.43 |
| Animação | 1 | 96 | 1.60 |
| Comédia | 1 | 45 | 0.75 |

### Consulta 7 — Clientes ativos e média de dispositivos simultâneos máximos por plano
| id_plano | plano_assinatura | preco_mensal | quantidade_clientes_ativos | media_dispositivos_simultaneos_max |
| :---: | :--- | :---: | :---: | :---: |
| 4 | Premium 4K | 59.90 | 4 | 4.00 |
| 3 | Plus Full HD | 44.90 | 3 | 3.00 |
| 1 | Essencial SD | 19.90 | 1 | 1.00 |
| 2 | Padrão HD | 32.90 | 1 | 2.00 |

### Consulta 8 — Top 5 filmes mais assistidos na região `'América Latina'` no último mês
| id_filme | titulo | total_minutos_assistidos | total_sessoes |
| :---: | :--- | :---: | :---: |
| 1 | Além do Horizonte Estelar | 284 | 2 |
| 3 | Código Fantasma | 240 | 3 |
| 6 | Órbita Silenciosa | 240 | 2 |
| 2 | Crônicas do Sertão Digital | 236 | 2 |
| 5 | Vento de Tóquio | 192 | 2 |

### Consulta 9 — Distribuição percentual de qualidade de reprodução nas sessões de `'Ana Beatriz Silva'` (ago/2025)
| qualidade_reproducao | quantidade_sessoes | percentual_sessoes |
| :---: | :---: | :---: |
| 4K | 4 | 50.00 |
| HD | 2 | 25.00 |
| Full HD | 1 | 12.50 |
| SD | 1 | 12.50 |

### Consulta 10 — Clientes que alteraram de plano no último trimestre (histórico anterior e novo)
| id_cliente | cliente | plano_anterior | inicio_assinatura_anterior | fim_assinatura_anterior | novo_plano | inicio_nova_assinatura | fim_nova_assinatura |
| :---: | :--- | :--- | :---: | :---: | :--- | :---: | :---: |
| 2 | Carlos Eduardo Souza | Padrão HD | `2024-11-10` | `CURRENT_DATE - 20d` | Plus Full HD | `CURRENT_DATE - 20d` | `NULL` |
| 1 | Ana Beatriz Silva | Padrão HD | `2024-01-15` | `CURRENT_DATE - 45d` | Premium 4K | `CURRENT_DATE - 45d` | `NULL` |
| 4 | Diego Hernández | Plus Full HD | `2025-01-08` | `CURRENT_DATE - 70d` | Padrão HD | `CURRENT_DATE - 70d` | `NULL` |

