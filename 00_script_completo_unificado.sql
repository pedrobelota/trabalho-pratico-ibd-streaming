-- ============================================================================
-- TRABALHO PRÁTICO DE IBD (TERCEIRA NOTA PARCIAL) - SISTEMA DE STREAMING
-- SGBD: PostgreSQL
-- Arquivo: 00_script_completo_unificado.sql
-- Descrição: Script unificado contendo DDL + DML (Dados de Teste) + DQL
--            (10 Consultas Obrigatórias + 4 Consultas Complementares).
-- ============================================================================

-- ============================================================================
-- PARTE 1: DEFINIÇÃO DO ESQUEMA FÍSICO (DDL), TRIGGERS, VIEWS E ÍNDICES
-- ============================================================================

DROP SCHEMA IF EXISTS streaming CASCADE;
CREATE SCHEMA streaming;
SET search_path TO streaming, public;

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

CREATE TABLE plano (
    id_plano         SERIAL PRIMARY KEY,
    nome             VARCHAR(60)    NOT NULL UNIQUE,
    preco_mensal     NUMERIC(10, 2) NOT NULL CHECK (preco_mensal >= 0),
    max_dispositivos INTEGER        NOT NULL CHECK (max_dispositivos >= 1),
    qualidade_maxima VARCHAR(15)    NOT NULL
        CHECK (qualidade_maxima IN ('SD', 'HD', 'Full HD', '4K'))
);
COMMENT ON TABLE plano IS 'Modalidades de assinatura com preço mensal, telas simultâneas e resolução máxima.';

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
    data_fim      DATE    NULL,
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

CREATE UNIQUE INDEX uq_assinatura_ativa_por_cliente
    ON assinatura (id_cliente)
    WHERE data_fim IS NULL;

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

-- ============================================================================
-- PARTE 2: POPULAÇÃO DE DADOS E OPERAÇÕES DML (INSERT, UPDATE, DELETE)
-- ============================================================================

BEGIN;

INSERT INTO regiao (nome, sigla) VALUES
    ('América Latina',   'LATAM'),
    ('América do Norte', 'NA'),
    ('Europa',           'EUR'),
    ('Ásia-Pacífico',    'APAC');

INSERT INTO pais (nome, codigo_iso, id_regiao) VALUES
    ('Brasil',         'BR', 1),
    ('Argentina',      'AR', 1),
    ('México',         'MX', 1),
    ('Estados Unidos', 'US', 2),
    ('Canadá',         'CA', 2),
    ('Portugal',       'PT', 3),
    ('França',         'FR', 3),
    ('Japão',          'JP', 4);

INSERT INTO plano (nome, preco_mensal, max_dispositivos, qualidade_maxima) VALUES
    ('Essencial SD', 19.90, 1, 'SD'),
    ('Padrão HD',    32.90, 2, 'HD'),
    ('Plus Full HD', 44.90, 3, 'Full HD'),
    ('Premium 4K',   59.90, 4, '4K');

INSERT INTO estudio (nome, pais_origem) VALUES
    ('Aurora Pictures',     'Estados Unidos'),
    ('Horizonte Filmes',    'Brasil'),
    ('Nebula Studios',      'Canadá'),
    ('Lumière Cinéma',      'França'),
    ('Sakura Animation',    'Japão'),
    ('Pampa Producciones',  'Argentina');

INSERT INTO genero (nome) VALUES
    ('Ação'),
    ('Comédia'),
    ('Drama'),
    ('Ficção Científica'),
    ('Documentário'),
    ('Suspense'),
    ('Animação');

INSERT INTO filme (titulo, ano_lancamento, duracao_minutos, classificacao_indicativa, id_estudio, idioma_original, sinopse) VALUES
    ('Além do Horizonte Estelar',   2024, 142, '12', 1, 'Inglês',    'Uma tripulação internacional atravessa um buraco de minhoca em busca de um planeta habitável.'),
    ('Crônicas do Sertão Digital',  2023, 118, '14', 2, 'Português', 'A transformação social de comunidades do semiárido conectadas por redes comunitárias de fibra.'),
    ('Código Fantasma',             2025, 128, '16', 3, 'Inglês',    'Um analista de segurança descobre uma conspiração global oculta em satélites comerciais.'),
    ('O Último Café em Paris',      2022, 105, '12', 4, 'Francês',   'Dois desconhecidos se reencontram anualmente no mesmo bistrô parisiense ao longo de uma década.'),
    ('Vento de Tóquio',             2024,  96, 'L',  5, 'Japonês',   'Jovem aprendiz de luteria encontra um violino antigo capaz de despertar memórias da cidade.'),
    ('Órbita Silenciosa',           2023, 134, '14', 3, 'Inglês',    'Engenheira isolada em estação lunar precisa restaurar o suporte de vida após falha misteriosa.'),
    ('Risos em Família',            2021,  92, 'L',  2, 'Português', 'Três gerações dividem a mesma casa de praia durante um feriado chuvoso e caótico.'),
    ('Segredos da Patagônia',       2024,  88, '10', 6, 'Espanhol',  'Expedição científica documenta geleiras milenares e espécies raras no extremo sul do continente.'),
    ('Tempestade Solar',            2022, 115, '14', 1, 'Inglês',    'Cientistas correm contra o tempo antes que uma ejeção coronal desligue a rede elétrica mundial.'),
    ('Noite Sem Rastro',            2025, 110, '18', 4, 'Francês',   'Investigadora forense reconstrói um desaparecimento ocorrido durante um apagão em Marselha.'),
    ('Fronteira de Gelo',           2020, 121, '14', 3, 'Inglês',    'Comboio de resgate enfrenta nevasca histórica no norte do Canadá.'),
    ('Memórias Submersas',          2023,  99, '12', 6, 'Espanhol',  'Arqueólogos marinhos exploram ruínas portuárias submersas no Atlântico Sul.');

INSERT INTO filme_genero (id_filme, id_genero) VALUES
    (1, 4), (1, 1),
    (2, 3), (2, 5),
    (3, 1), (3, 6),
    (4, 2), (4, 3),
    (5, 7), (5, 3),
    (6, 4), (6, 6),
    (7, 2),
    (8, 5),
    (9, 4), (9, 1),
    (10, 6), (10, 3),
    (11, 1),
    (12, 5), (12, 3);

INSERT INTO disponibilidade_regional (id_filme, id_regiao, data_inclusao) VALUES
    (1, 1, '2024-02-01'), (2, 1, '2024-01-10'), (3, 1, '2025-03-15'),
    (5, 1, '2024-07-01'), (6, 1, '2024-04-20'), (7, 1, '2024-01-01'),
    (8, 1, '2024-09-10'), (9, 1, '2024-05-05'), (11, 1, '2024-01-01'),
    (1, 2, '2024-02-01'), (3, 2, '2025-03-01'), (4, 2, '2024-03-12'),
    (5, 2, '2024-07-15'), (6, 2, '2024-04-01'), (9, 2, '2024-05-05'),
    (10, 2, '2025-06-01'), (11, 2, '2024-01-01'),
    (1, 3, '2024-02-15'), (2, 3, '2024-06-01'), (4, 3, '2024-01-01'),
    (6, 3, '2024-05-10'), (8, 3, '2024-10-01'), (10, 3, '2025-05-20'),
    (12, 3, '2024-08-15'),
    (1, 4, '2024-03-01'), (3, 4, '2025-04-01'), (5, 4, '2024-01-01'),
    (6, 4, '2024-06-01'), (9, 4, '2024-05-20');

INSERT INTO cliente (nome_completo, email, data_nascimento, id_pais, data_cadastro) VALUES
    ('Ana Beatriz Silva',    'ana.silva@email.com',       '1996-04-12', 1, '2024-01-15'),
    ('Carlos Eduardo Souza', 'carlos.souza@email.com',    '1989-11-23', 1, '2024-03-10'),
    ('Mariana Gómez',        'mariana.gomez@email.com',   '1998-07-05', 2, '2024-06-20'),
    ('Diego Hernández',      'diego.hernandez@email.com', '1992-02-18', 3, '2025-01-08'),
    ('Emily Johnson',        'emily.johnson@email.com',   '1995-09-30', 4, '2024-05-12'),
    ('Liam Tremblay',        'liam.tremblay@email.com',   '1987-12-03', 5, '2024-08-01'),
    ('Inês Costa',           'ines.costa@email.com',      '2000-01-25', 6, '2025-02-14'),
    ('Claire Moreau',        'claire.moreau@email.com',   '1991-06-17', 7, '2024-09-22'),
    ('Kenji Takahashi',      'kenji.takahashi@email.com', '1994-03-09', 8, '2024-11-05'),
    ('Rafael Oliveira',      'rafael.oliveira@email.com', '2001-08-19', 1, '2025-04-01');

INSERT INTO assinatura (id_cliente, id_plano, data_inicio, data_fim) VALUES
    (1, 2, '2024-01-15', (CURRENT_DATE - INTERVAL '45 days')::DATE),
    (1, 4, (CURRENT_DATE - INTERVAL '45 days')::DATE, NULL),
    (2, 1, '2024-03-10', '2024-11-10'),
    (2, 2, '2024-11-10', (CURRENT_DATE - INTERVAL '20 days')::DATE),
    (2, 3, (CURRENT_DATE - INTERVAL '20 days')::DATE, NULL),
    (3, 4, '2024-06-20', NULL),
    (4, 3, '2025-01-08', (CURRENT_DATE - INTERVAL '70 days')::DATE),
    (4, 2, (CURRENT_DATE - INTERVAL '70 days')::DATE, NULL),
    (5, 4, '2024-05-12', NULL),
    (6, 2, '2024-08-01', '2025-02-01'),
    (7, 3, '2025-02-14', NULL),
    (8, 1, '2024-09-22', '2025-01-22'),
    (8, 3, '2025-01-22', NULL),
    (9, 4, '2024-11-05', NULL),
    (10, 1, '2025-04-01', NULL);

INSERT INTO sessao_visualizacao (id_cliente, id_filme, data_hora_inicio, duracao_minutos, dispositivo, qualidade_reproducao) VALUES
    (1, 11, '2025-07-18 21:00:00', 121, 'Smart TV',   'HD'),
    (1,  1, '2025-08-02 20:15:00', 142, 'Smart TV',   '4K'),
    (1,  2, '2025-08-05 19:30:00', 118, 'Notebook',   'Full HD'),
    (1,  3, '2025-08-09 22:00:00',  65, 'Smartphone', 'HD'),
    (1,  3, '2025-08-10 21:10:00',  63, 'Smart TV',   '4K'),
    (1,  5, '2025-08-14 18:00:00',  96, 'Tablet',     'HD'),
    (1,  6, '2025-08-19 20:45:00', 134, 'Smart TV',   '4K'),
    (1,  7, '2025-08-24 16:20:00',  45, 'Smartphone', 'SD'),
    (1,  8, '2025-08-28 21:00:00',  88, 'Smart TV',   '4K'),
    (2,  1, '2025-08-03 21:00:00', 140, 'Smart TV',   'HD'),
    (2,  3, '2025-08-11 22:30:00', 128, 'Console',    'Full HD'),
    (2,  7, '2025-08-17 15:00:00',  92, 'Smart TV',   'HD'),
    (3,  1, '2025-08-06 20:00:00', 142, 'Smart TV',   '4K'),
    (3,  5, '2025-08-12 19:00:00',  96, 'Notebook',   'Full HD'),
    (3,  6, '2025-08-21 23:00:00', 134, 'Smart TV',   '4K'),
    (4,  2, '2025-08-08 20:30:00', 118, 'Notebook',   'Full HD'),
    (4,  9, '2025-08-25 21:15:00', 115, 'Smart TV',   'HD'),
    (5,  1, '2025-08-04 20:00:00', 142, 'Smart TV',   '4K'),
    (5,  4, '2025-08-15 19:45:00', 105, 'Tablet',     'Full HD'),
    (7,  4, '2025-08-16 21:00:00', 105, 'Smart TV',   'Full HD'),
    (9,  5, '2025-08-20 20:00:00',  96, 'Smart TV',   '4K'),
    (1,  1, (CURRENT_DATE - INTERVAL '12 days') + TIME '20:00:00', 142, 'Smart TV',   '4K'),
    (3,  1, (CURRENT_DATE - INTERVAL '9 days')  + TIME '21:30:00', 142, 'Smart TV',   '4K'),
    (1,  3, (CURRENT_DATE - INTERVAL '15 days') + TIME '19:00:00',  80, 'Notebook',   'Full HD'),
    (2,  3, (CURRENT_DATE - INTERVAL '11 days') + TIME '22:00:00',  80, 'Console',    'Full HD'),
    (4,  3, (CURRENT_DATE - INTERVAL '6 days')  + TIME '20:30:00',  80, 'Smart TV',   'HD'),
    (1,  6, (CURRENT_DATE - INTERVAL '14 days') + TIME '21:00:00', 120, 'Smart TV',   '4K'),
    (3,  6, (CURRENT_DATE - INTERVAL '5 days')  + TIME '22:15:00', 120, 'Smart TV',   '4K'),
    (2,  2, (CURRENT_DATE - INTERVAL '10 days') + TIME '20:00:00', 118, 'Smart TV',   'Full HD'),
    (10, 2, (CURRENT_DATE - INTERVAL '4 days')  + TIME '19:30:00', 118, 'Smartphone', 'SD'),
    (1,  5, (CURRENT_DATE - INTERVAL '8 days')  + TIME '18:30:00',  96, 'Tablet',     'HD'),
    (3,  5, (CURRENT_DATE - INTERVAL '3 days')  + TIME '20:00:00',  96, 'Notebook',   'Full HD'),
    (4,  8, (CURRENT_DATE - INTERVAL '2 days')  + TIME '17:00:00',  88, 'Smart TV',   'HD'),
    (8, 10, (CURRENT_DATE - INTERVAL '7 days')  + TIME '22:00:00', 110, 'Smart TV',   'Full HD');

INSERT INTO favorito (id_cliente, id_filme, data_favoritado) VALUES
    (1, 1, '2025-08-02 22:50:00'),
    (1, 6, '2025-08-19 23:10:00'),
    (1, 5, '2025-08-25 14:00:00'),
    (1, 7, '2025-08-26 10:00:00'),
    (2, 1, '2025-08-04 09:15:00'),
    (3, 1, '2025-08-06 23:00:00'),
    (3, 6, '2025-08-22 00:10:00'),
    (5, 4, '2025-08-15 22:00:00'),
    (9, 5, '2025-08-20 22:00:00');

DELETE FROM favorito
WHERE id_cliente = 1 AND id_filme = 7;

INSERT INTO avaliacao (id_cliente, id_filme, nota, comentario, data_avaliacao) VALUES
    (1, 1, 4, 'Excelente fotografia e trilha sonora.', '2025-08-02 23:00:00'),
    (2, 1, 5, 'Ficção científica de altíssimo nível!', '2025-08-03 23:30:00'),
    (3, 1, 4, 'Muito envolvente do início ao fim.',    '2025-08-06 22:40:00'),
    (5, 1, 5, 'Um marco do gênero.',                   '2025-08-04 22:30:00'),
    (1, 6, 4, 'Tensão constante no espaço.',           '2025-08-19 23:15:00'),
    (3, 6, 5, 'Atuação impecável.',                    '2025-08-22 00:15:00'),
    (4, 9, 3, 'Bons efeitos, mas roteiro previsível.', '2025-08-25 23:20:00'),
    (5, 9, 2, 'Esperava mais desenvolvimento.',        '2025-08-26 21:00:00'),
    (1, 2, 5, 'Documentário emocionante e necessário.', '2025-08-05 21:40:00'),
    (4, 2, 4, 'Retrato autêntico e inspirador.',        '2025-08-08 22:45:00'),
    (1, 5, 5, 'Animação delicada e inesquecível.',      '2025-08-14 20:00:00'),
    (9, 5, 5, 'Obra-prima da animação japonesa.',       '2025-08-20 22:10:00'),
    (2, 3, 4, 'Ótimas cenas de ação.',                  '2025-08-12 00:45:00'),
    (7, 4, 4, 'Charmoso e divertido.',                  '2025-08-16 23:00:00');

UPDATE avaliacao
SET nota             = 5,
    comentario       = 'Reassisti em 4K: obra-prima absoluta!',
    data_atualizacao = CURRENT_TIMESTAMP
WHERE id_cliente = 1 AND id_filme = 1;

COMMIT;

-- ============================================================================
-- PARTE 3: AS 10 CONSULTAS OBRIGATÓRIAS + 4 CONSULTAS ANALÍTICAS EXTRAS
-- ============================================================================

-- CONSULTA 1: Títulos dos filmes disponíveis na região “Y”
SELECT
    f.id_filme,
    f.titulo,
    f.ano_lancamento,
    f.duracao_minutos,
    f.classificacao_indicativa
FROM filme f
JOIN disponibilidade_regional dr ON dr.id_filme = f.id_filme
JOIN regiao r                    ON r.id_regiao = dr.id_regiao
WHERE r.nome = 'América Latina'
ORDER BY f.titulo;

-- CONSULTA 2: Filmes “favoritos” do cliente “X” (nome ou e-mail) em ordem decrescente
SELECT
    f.id_filme,
    f.titulo,
    fav.data_favoritado
FROM favorito fav
JOIN cliente c ON c.id_cliente = fav.id_cliente
JOIN filme f   ON f.id_filme = fav.id_filme
WHERE c.email = 'ana.silva@email.com'
   OR c.nome_completo = 'Ana Beatriz Silva'
ORDER BY fav.data_favoritado DESC;

-- CONSULTA 3: Filmes do gênero “G” que receberam média de avaliação >= 4
SELECT
    f.id_filme,
    f.titulo,
    ROUND(AVG(av.nota), 2) AS media_avaliacao,
    COUNT(av.nota)         AS total_avaliacoes
FROM filme f
JOIN filme_genero fg ON fg.id_filme = f.id_filme
JOIN genero g        ON g.id_genero = fg.id_genero
JOIN avaliacao av    ON av.id_filme = f.id_filme
WHERE g.nome = 'Ficção Científica'
GROUP BY f.id_filme, f.titulo
HAVING AVG(av.nota) >= 4.0
ORDER BY media_avaliacao DESC, f.titulo;

-- CONSULTA 4: Filmes sem nenhuma sessão de visualização em um período informado
SELECT
    f.id_filme,
    f.titulo,
    f.ano_lancamento
FROM filme f
WHERE NOT EXISTS (
    SELECT 1
    FROM sessao_visualizacao sv
    WHERE sv.id_filme = f.id_filme
      AND sv.data_hora_inicio >= TIMESTAMP '2025-08-01 00:00:00'
      AND sv.data_hora_inicio <  TIMESTAMP '2025-09-01 00:00:00'
)
ORDER BY f.titulo;

-- CONSULTA 5: Total de visualizações e minutos assistidos no mês “M/AAAA” por filme disponível na região “Y”
WITH sessoes_mes_regiao AS (
    SELECT
        sv.id_sessao,
        sv.id_filme,
        p.id_regiao,
        sv.duracao_minutos
    FROM sessao_visualizacao sv
    JOIN cliente c ON c.id_cliente = sv.id_cliente
    JOIN pais p    ON p.id_pais = c.id_pais
    WHERE sv.data_hora_inicio >= TO_TIMESTAMP('08/2025', 'MM/YYYY')
      AND sv.data_hora_inicio <  TO_TIMESTAMP('08/2025', 'MM/YYYY') + INTERVAL '1 month'
)
SELECT
    f.id_filme,
    f.titulo,
    COUNT(smr.id_sessao)                  AS total_visualizacoes,
    COALESCE(SUM(smr.duracao_minutos), 0) AS total_minutos_assistidos
FROM regiao r
JOIN disponibilidade_regional dr ON dr.id_regiao = r.id_regiao
JOIN filme f                     ON f.id_filme = dr.id_filme
LEFT JOIN sessoes_mes_regiao smr ON smr.id_filme = f.id_filme
                                AND smr.id_regiao = r.id_regiao
WHERE r.nome = 'América Latina'
GROUP BY f.id_filme, f.titulo
ORDER BY total_minutos_assistidos DESC, total_visualizacoes DESC, f.titulo;

-- CONSULTA 6: Total de horas assistidas pelo cliente “X” em um período, agrupado por gênero
SELECT
    g.nome                                    AS genero,
    COUNT(sv.id_sessao)                       AS total_sessoes,
    SUM(sv.duracao_minutos)                   AS total_minutos,
    ROUND(SUM(sv.duracao_minutos) / 60.0, 2)  AS total_horas_assistidas
FROM sessao_visualizacao sv
JOIN cliente c       ON c.id_cliente = sv.id_cliente
JOIN filme f         ON f.id_filme = sv.id_filme
JOIN filme_genero fg ON fg.id_filme = f.id_filme
JOIN genero g        ON g.id_genero = fg.id_genero
WHERE (c.email = 'ana.silva@email.com' OR c.nome_completo = 'Ana Beatriz Silva')
  AND sv.data_hora_inicio >= TIMESTAMP '2025-08-01 00:00:00'
  AND sv.data_hora_inicio <  TIMESTAMP '2025-09-01 00:00:00'
GROUP BY g.id_genero, g.nome
ORDER BY total_horas_assistidas DESC, g.nome;

-- CONSULTA 7: Quantidade de clientes ativos e média de dispositivos máximos por plano
SELECT
    p.id_plano,
    p.nome                             AS plano_assinatura,
    p.preco_mensal,
    COUNT(a.id_cliente)                AS quantidade_clientes_ativos,
    ROUND(AVG(p.max_dispositivos), 2)  AS media_dispositivos_simultaneos_max
FROM plano p
LEFT JOIN assinatura a
    ON a.id_plano = p.id_plano
   AND a.data_fim IS NULL
GROUP BY p.id_plano, p.nome, p.preco_mensal
ORDER BY quantidade_clientes_ativos DESC, p.preco_mensal;

-- CONSULTA 8: Top 5 filmes mais assistidos na região “Y” no último mês (desempate por nº de sessões)
SELECT
    f.id_filme,
    f.titulo,
    SUM(sv.duracao_minutos) AS total_minutos_assistidos,
    COUNT(sv.id_sessao)     AS total_sessoes
FROM sessao_visualizacao sv
JOIN filme f                     ON f.id_filme = sv.id_filme
JOIN cliente c                   ON c.id_cliente = sv.id_cliente
JOIN pais p                      ON p.id_pais = c.id_pais
JOIN regiao r                    ON r.id_regiao = p.id_regiao
JOIN disponibilidade_regional dr ON dr.id_filme = f.id_filme
                                AND dr.id_regiao = r.id_regiao
WHERE r.nome = 'América Latina'
  AND sv.data_hora_inicio >= CURRENT_DATE - INTERVAL '1 month'
GROUP BY f.id_filme, f.titulo
ORDER BY total_minutos_assistidos DESC, total_sessoes DESC, f.titulo
LIMIT 5;

-- CONSULTA 9: Distribuição percentual de qualidade de reprodução nas sessões do cliente “X”
SELECT
    sv.qualidade_reproducao,
    COUNT(*)                                           AS quantidade_sessoes,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percentual_sessoes
FROM sessao_visualizacao sv
JOIN cliente c ON c.id_cliente = sv.id_cliente
WHERE (c.email = 'ana.silva@email.com' OR c.nome_completo = 'Ana Beatriz Silva')
  AND sv.data_hora_inicio >= TIMESTAMP '2025-08-01 00:00:00'
  AND sv.data_hora_inicio <  TIMESTAMP '2025-09-01 00:00:00'
GROUP BY sv.qualidade_reproducao
ORDER BY percentual_sessoes DESC, sv.qualidade_reproducao;

-- CONSULTA 10: Clientes que alteraram de plano no último trimestre (anterior, novo e datas)
WITH historico_assinaturas AS (
    SELECT
        a.id_cliente,
        LAG(a.id_plano)    OVER w AS id_plano_anterior,
        LAG(a.data_inicio) OVER w AS inicio_assinatura_anterior,
        LAG(a.data_fim)    OVER w AS fim_assinatura_anterior,
        a.id_plano                AS id_novo_plano,
        a.data_inicio             AS inicio_nova_assinatura,
        a.data_fim                AS fim_nova_assinatura
    FROM assinatura a
    WINDOW w AS (PARTITION BY a.id_cliente ORDER BY a.data_inicio, a.id_assinatura)
)
SELECT
    c.id_cliente,
    c.nome_completo               AS cliente,
    c.email,
    p_ant.nome                    AS plano_anterior,
    ha.inicio_assinatura_anterior,
    ha.fim_assinatura_anterior,
    p_novo.nome                   AS novo_plano,
    ha.inicio_nova_assinatura,
    ha.fim_nova_assinatura
FROM historico_assinaturas ha
JOIN cliente c    ON c.id_cliente = ha.id_cliente
JOIN plano p_ant  ON p_ant.id_plano = ha.id_plano_anterior
JOIN plano p_novo ON p_novo.id_plano = ha.id_novo_plano
WHERE ha.id_plano_anterior IS NOT NULL
  AND ha.id_plano_anterior <> ha.id_novo_plano
  AND ha.inicio_nova_assinatura >= CURRENT_DATE - INTERVAL '3 months'
ORDER BY ha.inicio_nova_assinatura DESC, c.nome_completo;

