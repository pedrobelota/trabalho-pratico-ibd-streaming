-- ============================================================================
-- TRABALHO PRÁTICO DE IBD (TERCEIRA NOTA PARCIAL) - SISTEMA DE STREAMING
-- SGBD: PostgreSQL
-- Arquivo: 03_consultas_obrigatorias.sql (10 Consultas Obrigatórias + Extras)
-- ============================================================================

SET search_path TO streaming, public;

-- ============================================================================
-- CONSULTA 1
-- Listar os títulos dos filmes disponíveis na região “Y”.
-- Parâmetro exemplificado: Y = 'América Latina'
-- ============================================================================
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


-- ============================================================================
-- CONSULTA 2
-- Listar os filmes “favoritos” do cliente “X” (nome ou e-mail), em ordem
-- decrescente da data em que foram favoritados.
-- Parâmetro exemplificado: X = 'ana.silva@email.com' / 'Ana Beatriz Silva'
-- ============================================================================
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


-- ============================================================================
-- CONSULTA 3
-- Listar os títulos dos filmes do gênero “G” que receberam média de
-- avaliação >= 4 entre todos os clientes.
-- Parâmetro exemplificado: G = 'Ficção Científica'
-- ============================================================================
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


-- ============================================================================
-- CONSULTA 4
-- Listar os filmes que não tiveram nenhuma sessão de visualização em um
-- período informado (ex.: de 01/08/2025 a 31/08/2025).
-- Obs.: Usa intervalo semiaberto [<início>, <fim + 1 dia>) para cobrir todo o
-- último dia independentemente do horário da sessão.
-- ============================================================================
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


-- ============================================================================
-- CONSULTA 5
-- Para cada filme disponível na região “Y”, listar o total de visualizações
-- (contagem de sessões) e o total de minutos assistidos no mês “M/AAAA”.
-- Parâmetros exemplificados: Y = 'América Latina', M/AAAA = '08/2025'
-- Obs.: Usa LEFT JOIN para preservar filmes do catálogo regional que tiveram
-- zero visualizações no mês informado (ex.: 'Fronteira de Gelo').
-- ============================================================================

-- 5A (Principal): Contabiliza as sessões originadas por clientes da região “Y”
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

-- 5B (Alternativa): Contabiliza todas as sessões no mês para os filmes disponíveis na região “Y”
SELECT
    f.id_filme,
    f.titulo,
    COUNT(sv.id_sessao)                  AS total_visualizacoes,
    COALESCE(SUM(sv.duracao_minutos), 0) AS total_minutos_assistidos
FROM regiao r
JOIN disponibilidade_regional dr ON dr.id_regiao = r.id_regiao
JOIN filme f                     ON f.id_filme = dr.id_filme
LEFT JOIN sessao_visualizacao sv
    ON sv.id_filme = f.id_filme
   AND sv.data_hora_inicio >= TO_TIMESTAMP('08/2025', 'MM/YYYY')
   AND sv.data_hora_inicio <  TO_TIMESTAMP('08/2025', 'MM/YYYY') + INTERVAL '1 month'
WHERE r.nome = 'América Latina'
GROUP BY f.id_filme, f.titulo
ORDER BY total_minutos_assistidos DESC, total_visualizacoes DESC, f.titulo;


-- ============================================================================
-- CONSULTA 6
-- Listar o total de horas assistidas pelo cliente “X” em um período,
-- agrupado por gênero do filme.
-- Parâmetros exemplificados: X = 'ana.silva@email.com', período = ago/2025
-- ============================================================================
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


-- ============================================================================
-- CONSULTA 7
-- Listar, para cada plano de assinatura, a quantidade de clientes ativos e a
-- média de dispositivos simultâneos máximos permitidos (com base na definição
-- do plano).
-- ============================================================================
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


-- ============================================================================
-- CONSULTA 8
-- Top 5 filmes mais assistidos na região “Y” no último mês, ordenados pelo
-- total de minutos assistidos (desempate por maior número de sessões).
-- Parâmetro exemplificado: Y = 'América Latina'
-- ============================================================================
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


-- ============================================================================
-- CONSULTA 9
-- Listar a distribuição de qualidade de reprodução (SD/HD/4K, etc.) nas
-- sessões do cliente “X” no período informado (percentual por qualidade).
-- Parâmetros exemplificados: X = 'ana.silva@email.com', período = ago/2025
-- ============================================================================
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


-- ============================================================================
-- CONSULTA 10
-- Listar os clientes que alteraram de plano no último trimestre, exibindo
-- plano anterior, novo plano, data de início e término de cada assinatura
-- (histórico).
-- ============================================================================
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


-- ============================================================================
-- CONSULTAS ANALÍTICAS COMPLEMENTARES (REQUISITOS DO ENUNCIADO GERAL)
-- ============================================================================

-- COMPLEMENTAR A: Total consolidado de horas assistidas por um cliente em um período
SELECT
    c.id_cliente,
    c.nome_completo                          AS cliente,
    COUNT(sv.id_sessao)                      AS total_sessoes,
    SUM(sv.duracao_minutos)                  AS total_minutos,
    ROUND(SUM(sv.duracao_minutos) / 60.0, 2) AS total_horas_assistidas
FROM cliente c
JOIN sessao_visualizacao sv ON sv.id_cliente = c.id_cliente
WHERE (c.email = 'ana.silva@email.com' OR c.nome_completo = 'Ana Beatriz Silva')
  AND sv.data_hora_inicio >= TIMESTAMP '2025-08-01 00:00:00'
  AND sv.data_hora_inicio <  TIMESTAMP '2025-09-01 00:00:00'
GROUP BY c.id_cliente, c.nome_completo;

-- COMPLEMENTAR B: Clientes com maior tempo de visualização em uma categoria (gênero)
SELECT
    g.nome                                   AS genero,
    c.nome_completo                          AS cliente,
    SUM(sv.duracao_minutos)                  AS total_minutos,
    ROUND(SUM(sv.duracao_minutos) / 60.0, 2) AS total_horas
FROM sessao_visualizacao sv
JOIN cliente c       ON c.id_cliente = sv.id_cliente
JOIN filme f         ON f.id_filme = sv.id_filme
JOIN filme_genero fg ON fg.id_filme = f.id_filme
JOIN genero g        ON g.id_genero = fg.id_genero
WHERE g.nome = 'Ficção Científica'
GROUP BY g.nome, c.id_cliente, c.nome_completo
ORDER BY total_minutos DESC
LIMIT 5;

-- COMPLEMENTAR C: Plano mais utilizado (assinaturas ativas) em determinada região
SELECT
    r.nome              AS regiao,
    pl.nome             AS plano,
    COUNT(a.id_cliente) AS total_assinantes_ativos
FROM regiao r
JOIN pais pa      ON pa.id_regiao = r.id_regiao
JOIN cliente c    ON c.id_pais = pa.id_pais
JOIN assinatura a ON a.id_cliente = c.id_cliente AND a.data_fim IS NULL
JOIN plano pl     ON pl.id_plano = a.id_plano
WHERE r.nome = 'América Latina'
GROUP BY r.nome, pl.id_plano, pl.nome
ORDER BY total_assinantes_ativos DESC, pl.preco_mensal DESC;

-- COMPLEMENTAR D: Média de avaliações por filme e por gênero cinematográfico
SELECT
    g.nome                 AS genero,
    COUNT(av.nota)         AS qtd_avaliacoes,
    ROUND(AVG(av.nota), 2) AS media_avaliacao_genero
FROM genero g
JOIN filme_genero fg ON fg.id_genero = g.id_genero
JOIN avaliacao av    ON av.id_filme = fg.id_filme
GROUP BY g.id_genero, g.nome
ORDER BY media_avaliacao_genero DESC, qtd_avaliacoes DESC;

