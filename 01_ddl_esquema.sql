-- ============================================================================
-- TRABALHO PRÁTICO DE IBD (TERCEIRA NOTA PARCIAL) - SISTEMA DE STREAMING
-- SGBD: PostgreSQL
-- Arquivo: 01_ddl_esquema.sql (Definição do Esquema Físico, Triggers e Views)
-- ============================================================================

-- Limpeza prévia caso o script seja reexecutado
DROP SCHEMA IF EXISTS streaming CASCADE;
CREATE SCHEMA streaming;
SET search_path TO streaming, public;

-- ----------------------------------------------------------------------------
-- 1. REGIÃO E PAÍS (Normalização 3FN de localização geográfica e catálogos)
-- ----------------------------------------------------------------------------
CREATE TABLE regiao (
    id_regiao SERIAL PRIMARY KEY,
    nome      VARCHAR(80) NOT NULL UNIQUE,
    sigla     VARCHAR(10) NOT NULL UNIQUE
);
COMMENT ON TABLE regiao IS 'Regiões geográficas de operação e licenciamento de catálogo da plataforma.';

CREATE TABLE pais (
    id_pais    SERIAL PRIMARY KEY,
    nome       VARCHAR(80) NOT NULL UNIQUE,
    codigo_iso CHAR(2)     NOT NULL UNIQUE,
    id_regiao  INTEGER     NOT NULL,
    CONSTRAINT fk_pais_regiao
        FOREIGN KEY (id_regiao) REFERENCES regiao (id_regiao)
        ON UPDATE CASCADE ON DELETE RESTRICT
);
COMMENT ON TABLE pais IS 'Países de residência dos clientes, vinculados às respectivas regiões (3FN).';

-- ----------------------------------------------------------------------------
-- 2. PLANOS DE ASSINATURA
-- ----------------------------------------------------------------------------
CREATE TABLE plano (
    id_plano         SERIAL PRIMARY KEY,
    nome             VARCHAR(60)    NOT NULL UNIQUE,
    preco_mensal     NUMERIC(10, 2) NOT NULL CHECK (preco_mensal >= 0),
    max_dispositivos INTEGER        NOT NULL CHECK (max_dispositivos >= 1),
    qualidade_maxima VARCHAR(15)    NOT NULL
        CHECK (qualidade_maxima IN ('SD', 'HD', 'Full HD', '4K'))
);
COMMENT ON TABLE plano IS 'Modalidades de assinatura com preço mensal, telas simultâneas e resolução máxima.';

-- ----------------------------------------------------------------------------
-- 3. CLIENTES E HISTÓRICO DE ASSINATURAS
-- ----------------------------------------------------------------------------
CREATE TABLE cliente (
    id_cliente      SERIAL PRIMARY KEY,
    nome_completo   VARCHAR(150) NOT NULL,
    email           VARCHAR(150) NOT NULL UNIQUE,
    data_nascimento DATE         NOT NULL CHECK (data_nascimento <= CURRENT_DATE),
    id_pais         INTEGER      NOT NULL,
    data_cadastro   DATE         NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT fk_cliente_pais
        FOREIGN KEY (id_pais) REFERENCES pais (id_pais)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_cliente_datas
        CHECK (data_cadastro >= data_nascimento)
);
COMMENT ON TABLE cliente IS 'Assinantes cadastrados na plataforma de streaming.';

CREATE TABLE assinatura (
    id_assinatura SERIAL PRIMARY KEY,
    id_cliente    INTEGER NOT NULL,
    id_plano      INTEGER NOT NULL,
    data_inicio   DATE    NOT NULL,
    data_fim      DATE    NULL, -- NULL indica a assinatura vigente (ativa)
    CONSTRAINT fk_assinatura_cliente
        FOREIGN KEY (id_cliente) REFERENCES cliente (id_cliente)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_assinatura_plano
        FOREIGN KEY (id_plano) REFERENCES plano (id_plano)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_assinatura_periodo
        CHECK (data_fim IS NULL OR data_fim >= data_inicio)
);
COMMENT ON TABLE assinatura IS 'Histórico temporal de planos de assinatura contratados por cada cliente.';

-- Garante que cada cliente possua no máximo UMA assinatura ativa simultaneamente
CREATE UNIQUE INDEX uq_assinatura_ativa_por_cliente
    ON assinatura (id_cliente)
    WHERE data_fim IS NULL;

-- ----------------------------------------------------------------------------
-- 4. CATÁLOGO DE FILMES, ESTÚDIOS, GÊNEROS E DISPONIBILIDADE REGIONAL
-- ----------------------------------------------------------------------------
CREATE TABLE estudio (
    id_estudio  SERIAL PRIMARY KEY,
    nome        VARCHAR(120) NOT NULL UNIQUE,
    pais_origem VARCHAR(80)  NULL
);
COMMENT ON TABLE estudio IS 'Estúdios e produtoras responsáveis pelas obras audiovisuais.';

CREATE TABLE genero (
    id_genero SERIAL PRIMARY KEY,
    nome      VARCHAR(60) NOT NULL UNIQUE
);
COMMENT ON TABLE genero IS 'Gêneros/categorias cinematográficas (Ação, Comédia, Drama, etc.).';

CREATE TABLE filme (
    id_filme                 SERIAL PRIMARY KEY,
    titulo                   VARCHAR(200) NOT NULL,
    ano_lancamento           INTEGER      NOT NULL CHECK (ano_lancamento >= 1888),
    duracao_minutos          INTEGER      NOT NULL CHECK (duracao_minutos > 0),
    classificacao_indicativa VARCHAR(10)  NOT NULL
        CHECK (classificacao_indicativa IN ('L', '10', '12', '14', '16', '18')),
    id_estudio               INTEGER      NOT NULL,
    idioma_original          VARCHAR(50)  NOT NULL,
    sinopse                  TEXT         NOT NULL,
    CONSTRAINT fk_filme_estudio
        FOREIGN KEY (id_estudio) REFERENCES estudio (id_estudio)
        ON UPDATE CASCADE ON DELETE RESTRICT
);
COMMENT ON TABLE filme IS 'Catálogo global de produções audiovisuais cadastradas na plataforma.';

CREATE TABLE filme_genero (
    id_filme  INTEGER NOT NULL,
    id_genero INTEGER NOT NULL,
    PRIMARY KEY (id_filme, id_genero),
    CONSTRAINT fk_fg_filme
        FOREIGN KEY (id_filme) REFERENCES filme (id_filme)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_fg_genero
        FOREIGN KEY (id_genero) REFERENCES genero (id_genero)
        ON UPDATE CASCADE ON DELETE RESTRICT
);
COMMENT ON TABLE filme_genero IS 'Associação N:N entre filmes e gêneros cinematográficos.';

CREATE TABLE disponibilidade_regional (
    id_filme      INTEGER NOT NULL,
    id_regiao     INTEGER NOT NULL,
    data_inclusao DATE    NOT NULL DEFAULT CURRENT_DATE,
    PRIMARY KEY (id_filme, id_regiao),
    CONSTRAINT fk_disp_filme
        FOREIGN KEY (id_filme) REFERENCES filme (id_filme)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_disp_regiao
        FOREIGN KEY (id_regiao) REFERENCES regiao (id_regiao)
        ON UPDATE CASCADE ON DELETE CASCADE
);
COMMENT ON TABLE disponibilidade_regional IS 'Controle de licenciamento e disponibilidade de filmes por região.';

-- ----------------------------------------------------------------------------
-- 5. SESSÕES DE VISUALIZAÇÃO (MONITORAMENTO DE CONSUMO E TRÁFEGO)
-- ----------------------------------------------------------------------------
CREATE TABLE sessao_visualizacao (
    id_sessao            BIGSERIAL PRIMARY KEY,
    id_cliente           INTEGER     NOT NULL,
    id_filme             INTEGER     NOT NULL,
    data_hora_inicio     TIMESTAMP   NOT NULL,
    duracao_minutos      INTEGER     NOT NULL CHECK (duracao_minutos > 0),
    dispositivo          VARCHAR(50) NOT NULL
        CHECK (dispositivo IN ('Smart TV', 'Smartphone', 'Tablet', 'Notebook', 'Desktop', 'Console')),
    qualidade_reproducao VARCHAR(15) NOT NULL
        CHECK (qualidade_reproducao IN ('SD', 'HD', 'Full HD', '4K')),
    CONSTRAINT fk_sessao_cliente
        FOREIGN KEY (id_cliente) REFERENCES cliente (id_cliente)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_sessao_filme
        FOREIGN KEY (id_filme) REFERENCES filme (id_filme)
        ON UPDATE CASCADE ON DELETE RESTRICT
);
COMMENT ON TABLE sessao_visualizacao IS 'Registro de cada reprodução realizada pelos clientes (total ou parcial).';

-- ----------------------------------------------------------------------------
-- 6. PREFERÊNCIAS DOS CLIENTES: FAVORITOS E AVALIAÇÕES
-- ----------------------------------------------------------------------------
CREATE TABLE favorito (
    id_cliente      INTEGER   NOT NULL,
    id_filme        INTEGER   NOT NULL,
    data_favoritado TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id_cliente, id_filme),
    CONSTRAINT fk_fav_cliente
        FOREIGN KEY (id_cliente) REFERENCES cliente (id_cliente)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_fav_filme
        FOREIGN KEY (id_filme) REFERENCES filme (id_filme)
        ON UPDATE CASCADE ON DELETE CASCADE
);
COMMENT ON TABLE favorito IS 'Filmes marcados como favoritos pelos clientes.';

CREATE TABLE avaliacao (
    id_cliente       INTEGER   NOT NULL,
    id_filme         INTEGER   NOT NULL,
    nota             SMALLINT  NOT NULL CHECK (nota BETWEEN 1 AND 5),
    comentario       TEXT      NULL,
    data_avaliacao   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_atualizacao TIMESTAMP NULL,
    PRIMARY KEY (id_cliente, id_filme),
    CONSTRAINT fk_aval_cliente
        FOREIGN KEY (id_cliente) REFERENCES cliente (id_cliente)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_aval_filme
        FOREIGN KEY (id_filme) REFERENCES filme (id_filme)
        ON UPDATE CASCADE ON DELETE CASCADE
);
COMMENT ON TABLE avaliacao IS 'Avaliações (nota de 1 a 5 e comentário) atribuídas pelos clientes aos filmes.';

-- ----------------------------------------------------------------------------
-- 7. TRIGGERS DE REGRAS DE NEGÓCIO E INTEGRIDADE SEMÂNTICA (PL/pgSQL)
-- ----------------------------------------------------------------------------

-- 7.1. Valida que a assinatura não inicia antes da data de cadastro do cliente
CREATE OR REPLACE FUNCTION fn_validar_assinatura_cliente()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_data_cadastro DATE;
BEGIN
    SELECT data_cadastro INTO v_data_cadastro
    FROM cliente
    WHERE id_cliente = NEW.id_cliente;

    IF NEW.data_inicio < v_data_cadastro THEN
        RAISE EXCEPTION 'Data de início da assinatura (%) não pode ser anterior à data de cadastro do cliente (%).',
            NEW.data_inicio, v_data_cadastro;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validar_assinatura_cliente
BEFORE INSERT OR UPDATE ON assinatura
FOR EACH ROW
EXECUTE FUNCTION fn_validar_assinatura_cliente();

-- 7.2. Valida que:
-- (a) O filme assistido está disponível na região de residência do cliente;
-- (b) A duração da sessão não excede a duração total do filme.
CREATE OR REPLACE FUNCTION fn_validar_sessao_visualizacao()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_id_regiao       INTEGER;
    v_duracao_filme   INTEGER;
    v_disponivel      BOOLEAN;
BEGIN
    SELECT p.id_regiao INTO v_id_regiao
    FROM cliente c
    JOIN pais p ON p.id_pais = c.id_pais
    WHERE c.id_cliente = NEW.id_cliente;

    SELECT EXISTS (
        SELECT 1
        FROM disponibilidade_regional dr
        WHERE dr.id_filme = NEW.id_filme
          AND dr.id_regiao = v_id_regiao
    ) INTO v_disponivel;

    IF NOT v_disponivel THEN
        RAISE EXCEPTION 'O filme (ID %) não está disponível na região do cliente (ID %).',
            NEW.id_filme, NEW.id_cliente;
    END IF;

    SELECT duracao_minutos INTO v_duracao_filme
    FROM filme
    WHERE id_filme = NEW.id_filme;

    IF NEW.duracao_minutos > v_duracao_filme THEN
        RAISE EXCEPTION 'A duração da sessão (% min) não pode exceder a duração total do filme (% min).',
            NEW.duracao_minutos, v_duracao_filme;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validar_sessao_visualizacao
BEFORE INSERT OR UPDATE ON sessao_visualizacao
FOR EACH ROW
EXECUTE FUNCTION fn_validar_sessao_visualizacao();

-- ----------------------------------------------------------------------------
-- 8. VIEWS ANALÍTICAS AUXILIARES
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_clientes_perfil AS
SELECT
    c.id_cliente,
    c.nome_completo,
    c.email,
    c.data_nascimento,
    c.data_cadastro,
    p.nome             AS pais_residencia,
    r.nome             AS regiao_residencia,
    pl.nome            AS plano_atual,
    pl.qualidade_maxima,
    pl.max_dispositivos
FROM cliente c
JOIN pais p            ON p.id_pais = c.id_pais
JOIN regiao r          ON r.id_regiao = p.id_regiao
LEFT JOIN assinatura a ON a.id_cliente = c.id_cliente AND a.data_fim IS NULL
LEFT JOIN plano pl     ON pl.id_plano = a.id_plano;

CREATE OR REPLACE VIEW vw_filmes_avaliacoes AS
SELECT
    f.id_filme,
    f.titulo,
    f.ano_lancamento,
    f.duracao_minutos,
    f.classificacao_indicativa,
    e.nome                         AS estudio,
    f.idioma_original,
    COUNT(av.nota)                 AS total_avaliacoes,
    ROUND(AVG(av.nota), 2)         AS media_avaliacao
FROM filme f
JOIN estudio e        ON e.id_estudio = f.id_estudio
LEFT JOIN avaliacao av ON av.id_filme = f.id_filme
GROUP BY f.id_filme, f.titulo, f.ano_lancamento, f.duracao_minutos,
         f.classificacao_indicativa, e.nome, f.idioma_original;

-- ----------------------------------------------------------------------------
-- 9. ÍNDICES SECUNDÁRIOS PARA OTIMIZAÇÃO DAS CONSULTAS ANALÍTICAS
-- ----------------------------------------------------------------------------
CREATE INDEX idx_pais_regiao            ON pais (id_regiao);
CREATE INDEX idx_cliente_pais           ON cliente (id_pais);
CREATE INDEX idx_cliente_nome           ON cliente (nome_completo);
CREATE INDEX idx_assinatura_cliente     ON assinatura (id_cliente, data_inicio);
CREATE INDEX idx_assinatura_plano       ON assinatura (id_plano);
CREATE INDEX idx_disp_regiao            ON disponibilidade_regional (id_regiao);
CREATE INDEX idx_fg_genero              ON filme_genero (id_genero);
CREATE INDEX idx_sessao_data            ON sessao_visualizacao (data_hora_inicio);
CREATE INDEX idx_sessao_cliente_data    ON sessao_visualizacao (id_cliente, data_hora_inicio);
CREATE INDEX idx_sessao_filme_data      ON sessao_visualizacao (id_filme, data_hora_inicio);
CREATE INDEX idx_favorito_cliente_data  ON favorito (id_cliente, data_favoritado DESC);
CREATE INDEX idx_avaliacao_filme        ON avaliacao (id_filme);

