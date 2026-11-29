-- ============================================================================
-- TRABALHO PRÁTICO DE IBD (TERCEIRA NOTA PARCIAL) - SISTEMA DE STREAMING
-- SGBD: PostgreSQL
-- Arquivo: 02_dml_dados_teste.sql (Carga de Dados e Operações DML de Teste)
-- ============================================================================

SET search_path TO streaming, public;

BEGIN;

-- ----------------------------------------------------------------------------
-- 1. REGIÕES E PAÍSES
-- ----------------------------------------------------------------------------
INSERT INTO regiao (nome, sigla) VALUES
    ('América Latina',   'LATAM'), -- id 1
    ('América do Norte', 'NA'),    -- id 2
    ('Europa',           'EUR'),   -- id 3
    ('Ásia-Pacífico',    'APAC');  -- id 4

INSERT INTO pais (nome, codigo_iso, id_regiao) VALUES
    ('Brasil',         'BR', 1), -- id 1
    ('Argentina',      'AR', 1), -- id 2
    ('México',         'MX', 1), -- id 3
    ('Estados Unidos', 'US', 2), -- id 4
    ('Canadá',         'CA', 2), -- id 5
    ('Portugal',       'PT', 3), -- id 6
    ('França',         'FR', 3), -- id 7
    ('Japão',          'JP', 4); -- id 8

-- ----------------------------------------------------------------------------
-- 2. PLANOS DE ASSINATURA
-- ----------------------------------------------------------------------------
INSERT INTO plano (nome, preco_mensal, max_dispositivos, qualidade_maxima) VALUES
    ('Essencial SD', 19.90, 1, 'SD'),      -- id 1
    ('Padrão HD',    32.90, 2, 'HD'),      -- id 2
    ('Plus Full HD', 44.90, 3, 'Full HD'), -- id 3
    ('Premium 4K',   59.90, 4, '4K');      -- id 4

-- ----------------------------------------------------------------------------
-- 3. ESTÚDIOS E GÊNEROS
-- ----------------------------------------------------------------------------
INSERT INTO estudio (nome, pais_origem) VALUES
    ('Aurora Pictures',     'Estados Unidos'), -- id 1
    ('Horizonte Filmes',    'Brasil'),         -- id 2
    ('Nebula Studios',      'Canadá'),         -- id 3
    ('Lumière Cinéma',      'França'),         -- id 4
    ('Sakura Animation',    'Japão'),          -- id 5
    ('Pampa Producciones',  'Argentina');      -- id 6

INSERT INTO genero (nome) VALUES
    ('Ação'),              -- id 1
    ('Comédia'),           -- id 2
    ('Drama'),             -- id 3
    ('Ficção Científica'), -- id 4
    ('Documentário'),      -- id 5
    ('Suspense'),          -- id 6
    ('Animação');          -- id 7

-- ----------------------------------------------------------------------------
-- 4. CATÁLOGO DE FILMES
-- ----------------------------------------------------------------------------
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

-- Associação Filme <-> Gênero (N:N)
INSERT INTO filme_genero (id_filme, id_genero) VALUES
    (1, 4), (1, 1), -- Além do Horizonte Estelar: Ficção Científica, Ação
    (2, 3), (2, 5), -- Crônicas do Sertão Digital: Drama, Documentário
    (3, 1), (3, 6), -- Código Fantasma: Ação, Suspense
    (4, 2), (4, 3), -- O Último Café em Paris: Comédia, Drama
    (5, 7), (5, 3), -- Vento de Tóquio: Animação, Drama
    (6, 4), (6, 6), -- Órbita Silenciosa: Ficção Científica, Suspense
    (7, 2),         -- Risos em Família: Comédia
    (8, 5),         -- Segredos da Patagônia: Documentário
    (9, 4), (9, 1), -- Tempestade Solar: Ficção Científica, Ação
    (10, 6), (10, 3), -- Noite Sem Rastro: Suspense, Drama
    (11, 1),        -- Fronteira de Gelo: Ação
    (12, 5), (12, 3); -- Memórias Submersas: Documentário, Drama

-- Disponibilidade Regional (Catálogo específico por região)
INSERT INTO disponibilidade_regional (id_filme, id_regiao, data_inclusao) VALUES
    -- América Latina (id 1): filmes 1, 2, 3, 5, 6, 7, 8, 9, 11
    (1, 1, '2024-02-01'), (2, 1, '2024-01-10'), (3, 1, '2025-03-15'),
    (5, 1, '2024-07-01'), (6, 1, '2024-04-20'), (7, 1, '2024-01-01'),
    (8, 1, '2024-09-10'), (9, 1, '2024-05-05'), (11, 1, '2024-01-01'),
    -- América do Norte (id 2): filmes 1, 3, 4, 5, 6, 9, 10, 11
    (1, 2, '2024-02-01'), (3, 2, '2025-03-01'), (4, 2, '2024-03-12'),
    (5, 2, '2024-07-15'), (6, 2, '2024-04-01'), (9, 2, '2024-05-05'),
    (10, 2, '2025-06-01'), (11, 2, '2024-01-01'),
    -- Europa (id 3): filmes 1, 2, 4, 6, 8, 10, 12
    (1, 3, '2024-02-15'), (2, 3, '2024-06-01'), (4, 3, '2024-01-01'),
    (6, 3, '2024-05-10'), (8, 3, '2024-10-01'), (10, 3, '2025-05-20'),
    (12, 3, '2024-08-15'),
    -- Ásia-Pacífico (id 4): filmes 1, 3, 5, 6, 9
    (1, 4, '2024-03-01'), (3, 4, '2025-04-01'), (5, 4, '2024-01-01'),
    (6, 4, '2024-06-01'), (9, 4, '2024-05-20');

-- ----------------------------------------------------------------------------
-- 5. CLIENTES E HISTÓRICO DE ASSINATURAS
-- ----------------------------------------------------------------------------
INSERT INTO cliente (nome_completo, email, data_nascimento, id_pais, data_cadastro) VALUES
    ('Ana Beatriz Silva',    'ana.silva@email.com',       '1996-04-12', 1, '2024-01-15'), -- id 1 (BR/LATAM)
    ('Carlos Eduardo Souza', 'carlos.souza@email.com',    '1989-11-23', 1, '2024-03-10'), -- id 2 (BR/LATAM)
    ('Mariana Gómez',        'mariana.gomez@email.com',   '1998-07-05', 2, '2024-06-20'), -- id 3 (AR/LATAM)
    ('Diego Hernández',      'diego.hernandez@email.com', '1992-02-18', 3, '2025-01-08'), -- id 4 (MX/LATAM)
    ('Emily Johnson',        'emily.johnson@email.com',   '1995-09-30', 4, '2024-05-12'), -- id 5 (US/NA)
    ('Liam Tremblay',        'liam.tremblay@email.com',   '1987-12-03', 5, '2024-08-01'), -- id 6 (CA/NA)
    ('Inês Costa',           'ines.costa@email.com',      '2000-01-25', 6, '2025-02-14'), -- id 7 (PT/EUR)
    ('Claire Moreau',        'claire.moreau@email.com',   '1991-06-17', 7, '2024-09-22'), -- id 8 (FR/EUR)
    ('Kenji Takahashi',      'kenji.takahashi@email.com', '1994-03-09', 8, '2024-11-05'), -- id 9 (JP/APAC)
    ('Rafael Oliveira',      'rafael.oliveira@email.com', '2001-08-19', 1, '2025-04-01'); -- id 10 (BR/LATAM)

-- Histórico de assinaturas (inclui trocas no último trimestre usando CURRENT_DATE)
INSERT INTO assinatura (id_cliente, id_plano, data_inicio, data_fim) VALUES
    -- Ana (id 1): trocou de Padrão HD -> Premium 4K há 45 dias (último trimestre)
    (1, 2, '2024-01-15', (CURRENT_DATE - INTERVAL '45 days')::DATE),
    (1, 4, (CURRENT_DATE - INTERVAL '45 days')::DATE, NULL),

    -- Carlos (id 2): duas trocas históricas; a última (Padrão HD -> Plus Full HD) há 20 dias
    (2, 1, '2024-03-10', '2024-11-10'),
    (2, 2, '2024-11-10', (CURRENT_DATE - INTERVAL '20 days')::DATE),
    (2, 3, (CURRENT_DATE - INTERVAL '20 days')::DATE, NULL),

    -- Mariana (id 3): mantém Premium 4K desde o cadastro
    (3, 4, '2024-06-20', NULL),

    -- Diego (id 4): downgrade Plus Full HD -> Padrão HD há 70 dias (último trimestre)
    (4, 3, '2025-01-08', (CURRENT_DATE - INTERVAL '70 days')::DATE),
    (4, 2, (CURRENT_DATE - INTERVAL '70 days')::DATE, NULL),

    -- Emily (id 5): mantém Premium 4K ativa
    (5, 4, '2024-05-12', NULL),

    -- Liam (id 6): assinatura encerrada (cliente inativo no momento)
    (6, 2, '2024-08-01', '2025-02-01'),

    -- Inês (id 7): mantém Plus Full HD ativa
    (7, 3, '2025-02-14', NULL),

    -- Claire (id 8): trocou de plano em jan/2025 (fora do último trimestre)
    (8, 1, '2024-09-22', '2025-01-22'),
    (8, 3, '2025-01-22', NULL),

    -- Kenji (id 9): mantém Premium 4K ativa
    (9, 4, '2024-11-05', NULL),

    -- Rafael (id 10): mantém Essencial SD ativa
    (10, 1, '2025-04-01', NULL);

-- ----------------------------------------------------------------------------
-- 6. SESSÕES DE VISUALIZAÇÃO
-- Inclui:
-- (A) Sessões em julho e agosto de 2025 (para Consultas 4, 5, 6 e 9 com datas fixas)
-- (B) Sessões no último mês relativo a CURRENT_DATE (para Consulta 8 - Top 5 recente)
-- Obs.: Filmes 10, 11 e 12 NÃO têm sessões em agosto/2025 (testa Consulta 4 e LEFT JOIN da 5).
-- ----------------------------------------------------------------------------
INSERT INTO sessao_visualizacao (id_cliente, id_filme, data_hora_inicio, duracao_minutos, dispositivo, qualidade_reproducao) VALUES
    -- Sessão anterior a ago/2025 (Filme 11 teve sessão em jul/2025, mas nenhuma em ago/2025)
    (1, 11, '2025-07-18 21:00:00', 121, 'Smart TV',   'HD'),

    -- Sessões em Agosto/2025 (América Latina e demais regiões)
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

    -- Sessões no ÚLTIMO MÊS (relativas a CURRENT_DATE para Consulta 8 - Top 5 Região América Latina)
    -- Filme 1 (Além do Horizonte Estelar): 284 min (2 sessões) -> 1º lugar
    (1,  1, (CURRENT_DATE - INTERVAL '12 days') + TIME '20:00:00', 142, 'Smart TV',   '4K'),
    (3,  1, (CURRENT_DATE - INTERVAL '9 days')  + TIME '21:30:00', 142, 'Smart TV',   '4K'),

    -- Filme 3 (Código Fantasma): 240 min em 3 sessões -> 2º lugar (vence empate por nº de sessões!)
    (1,  3, (CURRENT_DATE - INTERVAL '15 days') + TIME '19:00:00',  80, 'Notebook',   'Full HD'),
    (2,  3, (CURRENT_DATE - INTERVAL '11 days') + TIME '22:00:00',  80, 'Console',    'Full HD'),
    (4,  3, (CURRENT_DATE - INTERVAL '6 days')  + TIME '20:30:00',  80, 'Smart TV',   'HD'),

    -- Filme 6 (Órbita Silenciosa): 240 min em 2 sessões -> 3º lugar (empata em minutos com Filme 3, menos sessões)
    (1,  6, (CURRENT_DATE - INTERVAL '14 days') + TIME '21:00:00', 120, 'Smart TV',   '4K'),
    (3,  6, (CURRENT_DATE - INTERVAL '5 days')  + TIME '22:15:00', 120, 'Smart TV',   '4K'),

    -- Filme 2 (Crônicas do Sertão Digital): 236 min em 2 sessões -> 4º lugar
    (2,  2, (CURRENT_DATE - INTERVAL '10 days') + TIME '20:00:00', 118, 'Smart TV',   'Full HD'),
    (10, 2, (CURRENT_DATE - INTERVAL '4 days')  + TIME '19:30:00', 118, 'Smartphone', 'SD'),

    -- Filme 5 (Vento de Tóquio): 192 min em 2 sessões -> 5º lugar
    (1,  5, (CURRENT_DATE - INTERVAL '8 days')  + TIME '18:30:00',  96, 'Tablet',     'HD'),
    (3,  5, (CURRENT_DATE - INTERVAL '3 days')  + TIME '20:00:00',  96, 'Notebook',   'Full HD'),

    -- Filme 8 (Segredos da Patagônia): 88 min em 1 sessão -> 6º lugar (fica fora do Top 5)
    (4,  8, (CURRENT_DATE - INTERVAL '2 days')  + TIME '17:00:00',  88, 'Smart TV',   'HD'),

    -- Sessão recente na Europa (Filme 10)
    (8, 10, (CURRENT_DATE - INTERVAL '7 days')  + TIME '22:00:00', 110, 'Smart TV',   'Full HD');

-- ----------------------------------------------------------------------------
-- 7. FAVORITOS E AVALIAÇÕES (INCLUINDO REMOÇÃO DE FAVORITO E ALTERAÇÃO DE NOTA)
-- ----------------------------------------------------------------------------
INSERT INTO favorito (id_cliente, id_filme, data_favoritado) VALUES
    (1, 1, '2025-08-02 22:50:00'),
    (1, 6, '2025-08-19 23:10:00'),
    (1, 5, '2025-08-25 14:00:00'),
    (1, 7, '2025-08-26 10:00:00'), -- será removido abaixo para demonstrar a operação de remoção
    (2, 1, '2025-08-04 09:15:00'),
    (3, 1, '2025-08-06 23:00:00'),
    (3, 6, '2025-08-22 00:10:00'),
    (5, 4, '2025-08-15 22:00:00'),
    (9, 5, '2025-08-20 22:00:00');

-- Demonstração do requisito: "O cliente também pode remover um filme de seus favoritos"
DELETE FROM favorito
WHERE id_cliente = 1 AND id_filme = 7;

INSERT INTO avaliacao (id_cliente, id_filme, nota, comentario, data_avaliacao) VALUES
    -- Além do Horizonte Estelar (Ficção Científica): notas 5, 5, 4, 5 -> média 4.75 (>= 4)
    (1, 1, 4, 'Excelente fotografia e trilha sonora.', '2025-08-02 23:00:00'),
    (2, 1, 5, 'Ficção científica de altíssimo nível!', '2025-08-03 23:30:00'),
    (3, 1, 4, 'Muito envolvente do início ao fim.',    '2025-08-06 22:40:00'),
    (5, 1, 5, 'Um marco do gênero.',                   '2025-08-04 22:30:00'),

    -- Órbita Silenciosa (Ficção Científica): notas 4, 5 -> média 4.50 (>= 4)
    (1, 6, 4, 'Tensão constante no espaço.',           '2025-08-19 23:15:00'),
    (3, 6, 5, 'Atuação impecável.',                    '2025-08-22 00:15:00'),

    -- Tempestade Solar (Ficção Científica): notas 3, 2 -> média 2.50 (< 4, filtrado na Consulta 3)
    (4, 9, 3, 'Bons efeitos, mas roteiro previsível.', '2025-08-25 23:20:00'),
    (5, 9, 2, 'Esperava mais desenvolvimento.',        '2025-08-26 21:00:00'),

    -- Outros gêneros
    (1, 2, 5, 'Documentário emocionante e necessário.', '2025-08-05 21:40:00'),
    (4, 2, 4, 'Retrato autêntico e inspirador.',        '2025-08-08 22:45:00'),
    (1, 5, 5, 'Animação delicada e inesquecível.',      '2025-08-14 20:00:00'),
    (9, 5, 5, 'Obra-prima da animação japonesa.',       '2025-08-20 22:10:00'),
    (2, 3, 4, 'Ótimas cenas de ação.',                  '2025-08-12 00:45:00'),
    (7, 4, 4, 'Charmoso e divertido.',                 '2025-08-16 23:00:00');

-- Demonstração do requisito: "ou alterar uma avaliação"
UPDATE avaliacao
SET nota             = 5,
    comentario       = 'Reassisti em 4K: obra-prima absoluta!',
    data_atualizacao = CURRENT_TIMESTAMP
WHERE id_cliente = 1 AND id_filme = 1;

COMMIT;

