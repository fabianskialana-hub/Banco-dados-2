-- ============================================================
-- DESAFIO FINAL DO SEMESTRE - BANCO DE DADOS II
-- SPORTZONE - RELATORIO GERENCIAL EXECUTIVO
-- Arquivo: DesafioFinal1Bim.sql
-- Compatibilidade: MySQL 8+
--
-- Instrução: execute primeiro o arquivo DDL_desafio_final.sql
-- fornecido pelo professor. Depois execute este arquivo.
--
-- Observação financeira:
-- O faturamento é calculado a partir dos itens efetivamente vendidos:
-- quantidade * preco_unitario.
-- ============================================================

USE sportzone;



-- ============================================================
-- PARTE 1 - ANALISE DE CLIENTES
-- ============================================================
WITH resumo_vendas AS (
    SELECT
        v.id_venda,
        v.id_cliente,
        v.data_venda,
        SUM(iv.quantidade) AS quantidade_produtos,
        SUM(iv.quantidade * iv.preco_unitario) AS valor_venda
    FROM vendas AS v
    INNER JOIN itens_venda AS iv
        ON v.id_venda = iv.id_venda
    GROUP BY
        v.id_venda,
        v.id_cliente,
        v.data_venda
)
SELECT
    c.nome,
    c.cidade,
    c.renda,
    COUNT(rv.id_venda) AS quantidade_compras,
    COALESCE(SUM(rv.quantidade_produtos), 0) AS quantidade_produtos,
    ROUND(COALESCE(SUM(rv.valor_venda), 0), 2) AS valor_total_gasto,
    ROUND(COALESCE(AVG(rv.valor_venda), 0), 2) AS ticket_medio,
    COALESCE(
        DATE_FORMAT(MAX(rv.data_venda), '%d/%m/%Y'),
        'Sem compras'
    ) AS data_ultima_compra,
    CASE
        WHEN COUNT(rv.id_venda) = 0 THEN 'Sem compras'
        ELSE 'Cliente ativo'
    END AS situacao
FROM clientes AS c
LEFT JOIN resumo_vendas AS rv
    ON c.id_cliente = rv.id_cliente
GROUP BY
    c.id_cliente,
    c.nome,
    c.cidade,
    c.renda
ORDER BY
    valor_total_gasto DESC,
    c.nome ASC;

-- ============================================================
-- PARTE 2 - ANALISE DE PRODUTOS
-- Criterio didatico para 'baixo volume': ate 3 unidades vendidas.
-- ============================================================
SELECT
    p.nome,
    p.preco AS preco_atual,
    p.estoque,
    COALESCE(SUM(iv.quantidade), 0) AS quantidade_total_vendida,
    ROUND(
        COALESCE(SUM(iv.quantidade * iv.preco_unitario), 0),
        2
    ) AS faturamento_gerado,
    COUNT(DISTINCT v.id_cliente) AS clientes_diferentes,
    CASE
        WHEN COALESCE(SUM(iv.quantidade), 0) = 0 THEN 'Sem vendas'
        WHEN COALESCE(SUM(iv.quantidade), 0) <= 3 THEN 'Baixo volume'
        ELSE 'Com vendas'
    END AS situacao_comercial
FROM produtos AS p
LEFT JOIN itens_venda AS iv
    ON p.id_produto = iv.id_produto
LEFT JOIN vendas AS v
    ON iv.id_venda = v.id_venda
GROUP BY
    p.id_produto,
    p.nome,
    p.preco,
    p.estoque
ORDER BY
    faturamento_gerado DESC,
    p.nome ASC;

-- ============================================================
-- PARTE 3 - ANALISE DE VENDEDORES
-- ============================================================
WITH resumo_vendas AS (
    SELECT
        v.id_venda,
        v.id_vendedor,
        v.id_cliente,
        SUM(iv.quantidade) AS quantidade_produtos,
        SUM(iv.quantidade * iv.preco_unitario) AS valor_venda
    FROM vendas AS v
    INNER JOIN itens_venda AS iv
        ON v.id_venda = iv.id_venda
    GROUP BY
        v.id_venda,
        v.id_vendedor,
        v.id_cliente
)
SELECT
    vd.nome,
    COUNT(rv.id_venda) AS quantidade_vendas,
    COUNT(DISTINCT rv.id_cliente) AS clientes_diferentes,
    COALESCE(SUM(rv.quantidade_produtos), 0) AS quantidade_produtos,
    ROUND(COALESCE(SUM(rv.valor_venda), 0), 2) AS faturamento_total,
    ROUND(COALESCE(AVG(rv.valor_venda), 0), 2) AS ticket_medio,
    CASE
        WHEN COUNT(rv.id_venda) = 0 THEN 'Sem vendas'
        ELSE 'Ativo'
    END AS situacao
FROM vendedores AS vd
LEFT JOIN resumo_vendas AS rv
    ON vd.id_vendedor = rv.id_vendedor
GROUP BY
    vd.id_vendedor,
    vd.nome
ORDER BY
    faturamento_total DESC,
    vd.nome ASC;

-- ============================================================
-- PARTE 4 - KPIs GERENCIAIS OBRIGATORIOS
-- ============================================================


-- ------------------------------------------------------------
-- KPI 01 - Qual cliente mais gastou na SportZone?
-- ------------------------------------------------------------
WITH gasto_clientes AS (
    SELECT
        c.id_cliente,
        c.nome,
        SUM(iv.quantidade * iv.preco_unitario) AS total_gasto
    FROM clientes AS c
    INNER JOIN vendas AS v
        ON c.id_cliente = v.id_cliente
    INNER JOIN itens_venda AS iv
        ON v.id_venda = iv.id_venda
    GROUP BY
        c.id_cliente,
        c.nome
)
SELECT
    gc.nome,
    ROUND(gc.total_gasto, 2) AS total_gasto
FROM gasto_clientes AS gc
ORDER BY
    gc.total_gasto DESC
LIMIT 1;


-- ------------------------------------------------------------
-- KPI 02 - Qual cliente realizou a maior quantidade de compras?
-- ------------------------------------------------------------
WITH compras_clientes AS (
    SELECT
        c.id_cliente,
        c.nome,
        COUNT(v.id_venda) AS quantidade_compras
    FROM clientes AS c
    INNER JOIN vendas AS v
        ON c.id_cliente = v.id_cliente
    GROUP BY
        c.id_cliente,
        c.nome
),
maior_quantidade AS (
    SELECT MAX(cc.quantidade_compras) AS maior_quantidade
    FROM compras_clientes AS cc
)
SELECT
    cc.nome,
    cc.quantidade_compras
FROM compras_clientes AS cc
CROSS JOIN maior_quantidade AS mq
WHERE cc.quantidade_compras = mq.maior_quantidade
ORDER BY
    cc.nome ASC;


-- ------------------------------------------------------------
-- KPI 03 - Qual produto teve a maior quantidade de unidades vendidas?
-- ------------------------------------------------------------
SELECT
    p.nome,
    SUM(iv.quantidade) AS unidades_vendidas
FROM produtos AS p
INNER JOIN itens_venda AS iv
    ON p.id_produto = iv.id_produto
GROUP BY
    p.id_produto,
    p.nome
ORDER BY
    unidades_vendidas DESC,
    p.nome ASC
LIMIT 1;


-- ------------------------------------------------------------
-- KPI 04 - Qual produto gerou o maior faturamento?
-- ------------------------------------------------------------
SELECT
    p.nome,
    ROUND(SUM(iv.quantidade * iv.preco_unitario), 2) AS faturamento
FROM produtos AS p
INNER JOIN itens_venda AS iv
    ON p.id_produto = iv.id_produto
GROUP BY
    p.id_produto,
    p.nome
ORDER BY
    faturamento DESC,
    p.nome ASC
LIMIT 1;


-- ------------------------------------------------------------
-- KPI 05 - Quais produtos nunca foram vendidos?
-- ------------------------------------------------------------
SELECT
    p.id_produto,
    p.nome,
    p.categoria,
    p.estoque
FROM produtos AS p
WHERE NOT EXISTS (
    SELECT 1
    FROM itens_venda AS iv
    WHERE iv.id_produto = p.id_produto
)
ORDER BY
    p.nome ASC;


-- ------------------------------------------------------------
-- KPI 06 - Qual vendedor realizou a maior quantidade de vendas?
-- ------------------------------------------------------------
SELECT
    vd.nome,
    COUNT(v.id_venda) AS quantidade_vendas
FROM vendedores AS vd
INNER JOIN vendas AS v
    ON vd.id_vendedor = v.id_vendedor
GROUP BY
    vd.id_vendedor,
    vd.nome
ORDER BY
    quantidade_vendas DESC,
    vd.nome ASC
LIMIT 1;


-- ------------------------------------------------------------
-- KPI 07 - Qual vendedor gerou o maior faturamento?
-- ------------------------------------------------------------
SELECT
    vd.nome,
    ROUND(SUM(iv.quantidade * iv.preco_unitario), 2) AS faturamento
FROM vendedores AS vd
INNER JOIN vendas AS v
    ON vd.id_vendedor = v.id_vendedor
INNER JOIN itens_venda AS iv
    ON v.id_venda = iv.id_venda
GROUP BY
    vd.id_vendedor,
    vd.nome
ORDER BY
    faturamento DESC,
    vd.nome ASC
LIMIT 1;


-- ------------------------------------------------------------
-- KPI 08 - Quantos clientes nunca realizaram uma compra?
-- ------------------------------------------------------------
SELECT
    COUNT(*) AS clientes_sem_compra
FROM clientes AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM vendas AS v
    WHERE v.id_cliente = c.id_cliente
);


-- ------------------------------------------------------------
-- KPI 09 - Qual foi o faturamento total da empresa?
-- ------------------------------------------------------------
SELECT
    ROUND(SUM(iv.quantidade * iv.preco_unitario), 2) AS faturamento_total
FROM itens_venda AS iv;


-- ------------------------------------------------------------
-- KPI 10 - Qual é o ticket médio geral das vendas?
-- ------------------------------------------------------------
WITH totais_vendas AS (
    SELECT
        v.id_venda,
        SUM(iv.quantidade * iv.preco_unitario) AS valor_venda
    FROM vendas AS v
    INNER JOIN itens_venda AS iv
        ON v.id_venda = iv.id_venda
    GROUP BY
        v.id_venda
)
SELECT
    ROUND(AVG(tv.valor_venda), 2) AS ticket_medio_geral
FROM totais_vendas AS tv;


-- ============================================================
-- PARTE 5 - KPIs CRIADOS PELA DUPLA
-- ============================================================


-- ------------------------------------------------------------
-- KPI 11 - Faturamento por cidade
-- Pergunta: Quais cidades concentram maior faturamento?
-- Area interessada: Comercial / Marketing / Logistica
-- ------------------------------------------------------------
SELECT
    c.cidade,
    COUNT(DISTINCT c.id_cliente) AS clientes_com_compra,
    COUNT(DISTINCT v.id_venda) AS quantidade_vendas,
    ROUND(SUM(iv.quantidade * iv.preco_unitario), 2) AS faturamento
FROM clientes AS c
INNER JOIN vendas AS v
    ON c.id_cliente = v.id_cliente
INNER JOIN itens_venda AS iv
    ON v.id_venda = iv.id_venda
GROUP BY
    c.cidade
ORDER BY
    faturamento DESC,
    c.cidade ASC;


-- ------------------------------------------------------------
-- KPI 12 - Taxa de recorrencia dos clientes ativos
-- Pergunta: Entre os clientes que ja compraram, qual percentual realizou duas ou mais compras?
-- Area interessada: Marketing / Comercial
-- ------------------------------------------------------------
WITH clientes_ativos AS (
    SELECT
        c.id_cliente,
        COUNT(v.id_venda) AS quantidade_compras
    FROM clientes AS c
    INNER JOIN vendas AS v
        ON c.id_cliente = v.id_cliente
    GROUP BY
        c.id_cliente
    HAVING COUNT(v.id_venda) >= 1
),
clientes_recorrentes AS (
    SELECT
        ca.id_cliente
    FROM clientes_ativos AS ca
    WHERE ca.quantidade_compras >= 2
),
resumo_ativos AS (
    SELECT COUNT(*) AS clientes_ativos
    FROM clientes_ativos
),
resumo_recorrentes AS (
    SELECT COUNT(*) AS clientes_recorrentes
    FROM clientes_recorrentes
)
SELECT
    ra.clientes_ativos,
    rr.clientes_recorrentes,
    ROUND(
        100.0 * rr.clientes_recorrentes
        / NULLIF(ra.clientes_ativos, 0),
        2
    ) AS taxa_recorrencia_percentual
FROM resumo_ativos AS ra
CROSS JOIN resumo_recorrentes AS rr;


-- ------------------------------------------------------------
-- KPI 13 - Valor de estoque de produtos nunca vendidos
-- Pergunta: Quanto capital esta imobilizado em estoque de produtos que nunca venderam?
-- Area interessada: Estoque / Financeiro / Produtos
-- ------------------------------------------------------------
WITH produtos_sem_venda AS (
    SELECT
        p.id_produto,
        p.nome,
        p.preco,
        p.estoque
    FROM produtos AS p
    WHERE NOT EXISTS (
        SELECT 1
        FROM itens_venda AS iv
        WHERE iv.id_produto = p.id_produto
    )
)
SELECT
    ROUND(COALESCE(SUM(psv.preco * psv.estoque), 0), 2)
        AS valor_estoque_sem_venda
FROM produtos_sem_venda AS psv;


-- ------------------------------------------------------------
-- KPI 14 - Media de unidades por venda
-- Pergunta: Quantas unidades sao compradas, em media, por transacao e qual a amplitude observada?
-- Area interessada: Comercial / Marketing
-- ------------------------------------------------------------
WITH unidades_por_venda AS (
    SELECT
        v.id_venda,
        SUM(iv.quantidade) AS unidades
    FROM vendas AS v
    INNER JOIN itens_venda AS iv
        ON v.id_venda = iv.id_venda
    GROUP BY
        v.id_venda
)
SELECT
    ROUND(AVG(upv.unidades), 2) AS media_unidades_por_venda,
    MIN(upv.unidades) AS menor_quantidade_em_uma_venda,
    MAX(upv.unidades) AS maior_quantidade_em_uma_venda
FROM unidades_por_venda AS upv;


-- ------------------------------------------------------------
-- KPI 15 - Concentracao do faturamento nos 5 maiores clientes
-- Pergunta: Quanto do faturamento total esta concentrado nos cinco clientes de maior gasto?
-- Area interessada: Diretoria / Financeiro / Marketing
-- ------------------------------------------------------------
WITH gasto_clientes AS (
    SELECT
        c.id_cliente,
        c.nome,
        SUM(iv.quantidade * iv.preco_unitario) AS total_gasto
    FROM clientes AS c
    INNER JOIN vendas AS v
        ON c.id_cliente = v.id_cliente
    INNER JOIN itens_venda AS iv
        ON v.id_venda = iv.id_venda
    GROUP BY
        c.id_cliente,
        c.nome
),
top_5_clientes AS (
    SELECT
        gc.id_cliente,
        gc.nome,
        gc.total_gasto
    FROM gasto_clientes AS gc
    ORDER BY
        gc.total_gasto DESC
    LIMIT 5
),
faturamento_geral AS (
    SELECT
        SUM(iv.quantidade * iv.preco_unitario) AS faturamento_total
    FROM itens_venda AS iv
)
SELECT
    ROUND(SUM(t5.total_gasto), 2) AS faturamento_top_5,
    ROUND(fg.faturamento_total, 2) AS faturamento_total,
    ROUND(
        100.0 * SUM(t5.total_gasto)
        / NULLIF(fg.faturamento_total, 0),
        2
    ) AS percentual_concentracao
FROM top_5_clientes AS t5
CROSS JOIN faturamento_geral AS fg
GROUP BY
    fg.faturamento_total;


-- ============================================================
-- APENDICE TECNICO - COBERTURA DOS RECURSOS DO SEMESTRE
-- Estas consultas sao complementares e nao substituem os 18
-- relatorios/KPIs exigidos. Demonstram recursos adicionais de forma
-- aplicada ao contexto SportZone.
-- ============================================================


-- ------------------------------------------------------------
-- APENDICE A - Segmentacao de marketing
-- ------------------------------------------------------------
-- Segmentação de clientes com BETWEEN, IN, LIKE e EXISTS
SELECT
    c.nome,
    c.cidade,
    c.renda
FROM clientes AS c
WHERE c.renda BETWEEN 5000 AND 9000
  AND c.cidade IN ('Curitiba', 'Colombo', 'Pinhais')
  AND c.nome LIKE '%a%'
  AND EXISTS (
      SELECT 1
      FROM vendas AS v
      WHERE v.id_cliente = c.id_cliente
  )
ORDER BY
    c.renda DESC,
    c.nome ASC;


-- ------------------------------------------------------------
-- APENDICE B - Comparacao de intervalos
-- ------------------------------------------------------------
-- Mesma faixa de renda escrita com >= e <=
SELECT
    c.nome,
    c.cidade,
    c.renda
FROM clientes AS c
WHERE c.renda >= 5000
  AND c.renda <= 9000
  AND c.cidade IN ('Curitiba', 'Colombo', 'Pinhais')
  AND c.nome LIKE '%a%'
  AND EXISTS (
      SELECT 1
      FROM vendas AS v
      WHERE v.id_cliente = c.id_cliente
  )
ORDER BY
    c.renda DESC,
    c.nome ASC;


-- ------------------------------------------------------------
-- APENDICE C - Auditoria FULL OUTER JOIN simulado
-- ------------------------------------------------------------
-- FULL OUTER JOIN simulado no MySQL com LEFT + RIGHT + UNION
WITH produtos_vendidos AS (
    SELECT
        iv.id_produto,
        SUM(iv.quantidade) AS unidades_vendidas
    FROM itens_venda AS iv
    GROUP BY
        iv.id_produto
    HAVING SUM(iv.quantidade) > 0
),
full_outer_simulado AS (
    SELECT
        p.id_produto AS id_cadastro,
        pv.id_produto AS id_vendido
    FROM produtos AS p
    LEFT JOIN produtos_vendidos AS pv
        ON p.id_produto = pv.id_produto

    UNION

    SELECT
        p.id_produto AS id_cadastro,
        pv.id_produto AS id_vendido
    FROM produtos AS p
    RIGHT JOIN produtos_vendidos AS pv
        ON p.id_produto = pv.id_produto
)
SELECT
    COALESCE(SUM(
        CASE
            WHEN fos.id_cadastro IS NOT NULL
             AND fos.id_vendido IS NOT NULL THEN 1
            ELSE 0
        END
    ), 0) AS produtos_com_venda,
    COALESCE(SUM(
        CASE
            WHEN fos.id_cadastro IS NOT NULL
             AND fos.id_vendido IS NULL THEN 1
            ELSE 0
        END
    ), 0) AS produtos_sem_venda,
    COALESCE(SUM(
        CASE
            WHEN fos.id_cadastro IS NULL
             AND fos.id_vendido IS NOT NULL THEN 1
            ELSE 0
        END
    ), 0) AS vendas_sem_produto_cadastrado
FROM full_outer_simulado AS fos;


-- ------------------------------------------------------------
-- APENDICE D - Janela temporal
-- ------------------------------------------------------------
-- Análise temporal com BETWEEN, MIN e MAX
SELECT
    MIN(v.data_venda) AS primeira_venda_do_periodo,
    MAX(v.data_venda) AS ultima_venda_do_periodo,
    COUNT(v.id_venda) AS quantidade_vendas
FROM vendas AS v
WHERE v.data_venda BETWEEN '2026-01-01' AND '2026-09-30';
