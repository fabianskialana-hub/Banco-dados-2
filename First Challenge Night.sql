-- ============================================================
-- FIRST CHALLENGE NIGHT - DASHBOARD EXECUTIVO TECHVENDAS S/A
-- Disciplina: Banco de Dados II - ADS
-- Base utilizada: Aula 02 / TechVendas S/A
-- Tabelas: clientes, vendedores, vendas, itens_venda, produtos
--
-- Entrega: 15 KPIs estratégicos
-- Requisitos contemplados:
--   CTE, INNER JOIN, LEFT JOIN, COUNT, SUM, AVG, MIN, MAX,
--   COUNT(DISTINCT), GROUP BY, ORDER BY e COALESCE.
--   7 KPIs utilizam CTE e pelo menos 5 utilizam LEFT JOIN.
--
-- Observação: execute este arquivo após criar/carregar a base da Aula 02.
-- ============================================================


-- ============================================================
-- KPI 01 - Faturamento líquido por categoria em vendas concluídas
-- ============================================================
-- Objetivo:
-- Identificar quais categorias geram maior receita efetiva após a aplicação dos descontos, considerando apenas vendas concluídas.
--
-- Interpretação esperada:
-- O resultado permite comparar o peso financeiro das categorias sem confundir
-- receita bruta com receita efetiva dos itens. Categorias no topo concentram
-- maior faturamento líquido e merecem atenção em estoque, campanhas e negociação
-- comercial.
-- ============================================================

WITH itens_concluidos AS (
    SELECT
        p.categoria,
        iv.quantidade,
        iv.valor_unitario,
        iv.desconto
    FROM itens_venda AS iv
    INNER JOIN vendas AS v
        ON iv.id_venda = v.id_venda
    INNER JOIN produtos AS p
        ON iv.id_produto = p.id_produto
    WHERE v.status = 'Concluída'
)
SELECT
    ic.categoria,
    COUNT(*) AS quantidade_itens_venda,
    SUM(ic.quantidade) AS unidades_vendidas,
    ROUND(SUM(
        ic.quantidade * ic.valor_unitario * (1 - ic.desconto / 100.0)
    ), 2) AS faturamento_liquido
FROM itens_concluidos AS ic
GROUP BY ic.categoria
ORDER BY faturamento_liquido DESC;



-- ============================================================
-- KPI 02 - Índice de recorrência de clientes
-- ============================================================
-- Objetivo:
-- Mensurar qual parcela dos clientes que já compraram realizou mais de uma compra concluída.
--
-- Interpretação esperada:
-- Um percentual de recorrência maior indica que a empresa está conseguindo
-- transformar compradores em clientes repetidos. O indicador ajuda a acompanhar
-- retenção e pode orientar ações de fidelização e pós-venda.
-- ============================================================

WITH compras_por_cliente AS (
    SELECT
        v.id_cliente,
        COUNT(v.id_venda) AS quantidade_compras
    FROM vendas AS v
    WHERE v.status = 'Concluída'
    GROUP BY v.id_cliente
),
resumo_recorrencia AS (
    SELECT
        COUNT(*) AS clientes_com_compra,
        SUM(
            CASE
                WHEN cpc.quantidade_compras > 1 THEN 1
                ELSE 0
            END
        ) AS clientes_recorrentes
    FROM compras_por_cliente AS cpc
)
SELECT
    rr.clientes_com_compra,
    rr.clientes_recorrentes,
    ROUND(
        100.0 * rr.clientes_recorrentes
        / NULLIF(rr.clientes_com_compra, 0),
        2
    ) AS percentual_recorrencia
FROM resumo_recorrencia AS rr;



-- ============================================================
-- KPI 03 - Clientes sem histórico de compra
-- ============================================================
-- Objetivo:
-- Identificar clientes cadastrados que ainda não possuem nenhuma venda registrada.
--
-- Interpretação esperada:
-- Esses clientes representam uma base já conhecida pela empresa, mas ainda não
-- convertida em vendas. A lista pode apoiar campanhas de ativação, contato
-- comercial e análise da qualidade dos cadastros.
-- ============================================================

SELECT
    c.id_cliente,
    c.nome_cliente,
    c.cidade,
    c.estado
FROM clientes AS c
LEFT JOIN vendas AS v
    ON c.id_cliente = v.id_cliente
WHERE v.id_venda IS NULL
ORDER BY c.nome_cliente ASC;



-- ============================================================
-- KPI 04 - Vendedores sem atividade comercial
-- ============================================================
-- Objetivo:
-- Localizar vendedores cadastrados que ainda não possuem nenhuma venda associada.
--
-- Interpretação esperada:
-- O indicador evidencia profissionais sem movimentação no período disponível.
-- Isso pode sinalizar necessidade de redistribuição de carteira, acompanhamento
-- de produtividade ou simples cadastros ainda não utilizados.
-- ============================================================

SELECT
    vd.id_vendedor,
    vd.nome_vendedor,
    vd.setor
FROM vendedores AS vd
LEFT JOIN vendas AS v
    ON vd.id_vendedor = v.id_vendedor
WHERE v.id_venda IS NULL
ORDER BY vd.setor ASC, vd.nome_vendedor ASC;



-- ============================================================
-- KPI 05 - Produtos sem movimentação comercial
-- ============================================================
-- Objetivo:
-- Identificar produtos cadastrados que nunca apareceram em itens de venda.
--
-- Interpretação esperada:
-- Produtos sem movimentação podem representar estoque parado, itens recém-
-- cadastrados ou produtos com baixa exposição comercial. O resultado ajuda a
-- direcionar promoções e revisar o portfólio.
-- ============================================================

SELECT
    p.id_produto,
    p.nome_produto,
    p.categoria,
    p.preco
FROM produtos AS p
LEFT JOIN itens_venda AS iv
    ON p.id_produto = iv.id_produto
WHERE iv.id_item IS NULL
ORDER BY p.categoria ASC, p.nome_produto ASC;



-- ============================================================
-- KPI 06 - Impacto financeiro dos descontos por categoria
-- ============================================================
-- Objetivo:
-- Comparar faturamento bruto, faturamento líquido e valor concedido em descontos por categoria nas vendas concluídas.
--
-- Interpretação esperada:
-- O KPI mostra onde os descontos têm maior impacto financeiro e se determinadas
-- categorias dependem mais de redução de preço para vender. Isso apoia decisões
-- de política comercial e rentabilidade.
-- ============================================================

WITH base_descontos AS (
    SELECT
        p.categoria,
        iv.quantidade,
        iv.valor_unitario,
        iv.desconto
    FROM itens_venda AS iv
    INNER JOIN vendas AS v
        ON iv.id_venda = v.id_venda
    INNER JOIN produtos AS p
        ON iv.id_produto = p.id_produto
    WHERE v.status = 'Concluída'
)
SELECT
    bd.categoria,
    ROUND(SUM(bd.quantidade * bd.valor_unitario), 2)
        AS faturamento_bruto,
    ROUND(SUM(
        bd.quantidade * bd.valor_unitario
        * (1 - bd.desconto / 100.0)
    ), 2) AS faturamento_liquido,
    ROUND(SUM(
        bd.quantidade * bd.valor_unitario
        * (bd.desconto / 100.0)
    ), 2) AS valor_concedido_descontos,
    ROUND(AVG(bd.desconto), 2) AS desconto_medio_percentual
FROM base_descontos AS bd
GROUP BY bd.categoria
ORDER BY valor_concedido_descontos DESC;



-- ============================================================
-- KPI 07 - Taxa de conclusão por forma de pagamento
-- ============================================================
-- Objetivo:
-- Avaliar quais formas de pagamento apresentam maior proporção de vendas concluídas entre todas as vendas registradas.
--
-- Interpretação esperada:
-- O indicador ajuda a detectar meios de pagamento associados a maior ou menor
-- efetivação de vendas. Diferenças relevantes podem indicar pontos de atrito,
-- cancelamento ou pendência no processo de pagamento.
-- ============================================================

SELECT
    v.forma_pagamento,
    COUNT(v.id_venda) AS vendas_registradas,
    SUM(
        CASE
            WHEN v.status = 'Concluída' THEN 1
            ELSE 0
        END
    ) AS vendas_concluidas,
    ROUND(
        100.0 * SUM(
            CASE
                WHEN v.status = 'Concluída' THEN 1
                ELSE 0
            END
        ) / COUNT(v.id_venda),
        2
    ) AS taxa_conclusao_percentual,
    ROUND(AVG(
        CASE
            WHEN v.status = 'Concluída' THEN v.valor_total
            ELSE NULL
        END
    ), 2) AS valor_medio_venda_concluida
FROM vendas AS v
GROUP BY v.forma_pagamento
ORDER BY taxa_conclusao_percentual DESC, vendas_registradas DESC;



-- ============================================================
-- KPI 08 - Diversidade de categorias compradas por cliente
-- ============================================================
-- Objetivo:
-- Identificar clientes que compram em maior variedade de categorias, considerando apenas vendas concluídas.
--
-- Interpretação esperada:
-- Clientes com maior diversidade de categorias demonstram relacionamento mais
-- amplo com o portfólio da empresa. Eles são bons candidatos a ações de
-- fidelização, cross-sell e ofertas personalizadas.
-- ============================================================

SELECT
    c.id_cliente,
    c.nome_cliente,
    COUNT(DISTINCT p.categoria) AS categorias_distintas,
    COUNT(DISTINCT v.id_venda) AS compras_concluidas,
    ROUND(SUM(
        iv.quantidade * iv.valor_unitario
        * (1 - iv.desconto / 100.0)
    ), 2) AS valor_liquido_dos_itens
FROM clientes AS c
INNER JOIN vendas AS v
    ON c.id_cliente = v.id_cliente
INNER JOIN itens_venda AS iv
    ON v.id_venda = iv.id_venda
INNER JOIN produtos AS p
    ON iv.id_produto = p.id_produto
WHERE v.status = 'Concluída'
GROUP BY c.id_cliente, c.nome_cliente
ORDER BY categorias_distintas DESC, valor_liquido_dos_itens DESC;



-- ============================================================
-- KPI 09 - Concentração de vendas concluídas por cidade
-- ============================================================
-- Objetivo:
-- Mostrar em quais cidades estão concentrados os clientes e o valor das vendas concluídas.
--
-- Interpretação esperada:
-- O resultado revela praças com maior atividade comercial e ajuda a priorizar
-- campanhas regionais, logística e expansão. A combinação de clientes distintos
-- e receita evita olhar somente para volume de pedidos.
-- ============================================================

SELECT
    c.estado,
    c.cidade,
    COUNT(DISTINCT c.id_cliente) AS clientes_com_compra,
    COUNT(v.id_venda) AS vendas_concluidas,
    ROUND(SUM(v.valor_total), 2) AS valor_vendas_concluidas
FROM clientes AS c
INNER JOIN vendas AS v
    ON c.id_cliente = v.id_cliente
WHERE v.status = 'Concluída'
GROUP BY c.estado, c.cidade
ORDER BY valor_vendas_concluidas DESC, vendas_concluidas DESC;



-- ============================================================
-- KPI 10 - Evolução mensal das vendas concluídas
-- ============================================================
-- Objetivo:
-- Acompanhar, mês a mês, a quantidade e o valor das vendas concluídas, além do valor médio por venda.
--
-- Interpretação esperada:
-- A série mensal permite identificar crescimento, queda ou sazonalidade no
-- desempenho comercial. Também possibilita verificar se a evolução de receita é
-- acompanhada por maior volume de vendas ou por vendas de maior valor.
-- ============================================================

WITH desempenho_mensal AS (
    SELECT
        SUBSTR(v.data_venda, 1, 7) AS competencia,
        COUNT(v.id_venda) AS quantidade_vendas,
        SUM(v.valor_total) AS valor_vendas,
        AVG(v.valor_total) AS valor_medio_venda
    FROM vendas AS v
    WHERE v.status = 'Concluída'
    GROUP BY SUBSTR(v.data_venda, 1, 7)
)
SELECT
    dm.competencia,
    dm.quantidade_vendas,
    ROUND(dm.valor_vendas, 2) AS valor_vendas,
    ROUND(dm.valor_medio_venda, 2) AS valor_medio_venda
FROM desempenho_mensal AS dm
ORDER BY dm.competencia ASC;



-- ============================================================
-- KPI 11 - Amplitude de valor das compras por cliente
-- ============================================================
-- Objetivo:
-- Comparar a menor, a maior e a média das compras concluídas de cada cliente, medindo a variação do padrão de gasto.
--
-- Interpretação esperada:
-- Uma amplitude elevada mostra clientes que alternam compras pequenas e grandes;
-- amplitude baixa indica comportamento mais estável. Esse padrão pode apoiar
-- segmentação e definição de ofertas por perfil de compra.
-- ============================================================

SELECT
    c.id_cliente,
    c.nome_cliente,
    COUNT(v.id_venda) AS compras_concluidas,
    ROUND(MIN(v.valor_total), 2) AS menor_compra,
    ROUND(MAX(v.valor_total), 2) AS maior_compra,
    ROUND(AVG(v.valor_total), 2) AS media_das_compras,
    ROUND(MAX(v.valor_total) - MIN(v.valor_total), 2)
        AS amplitude_de_valor
FROM clientes AS c
INNER JOIN vendas AS v
    ON c.id_cliente = v.id_cliente
WHERE v.status = 'Concluída'
GROUP BY c.id_cliente, c.nome_cliente
ORDER BY amplitude_de_valor DESC, maior_compra DESC;



-- ============================================================
-- KPI 12 - Cobertura e resultado por setor comercial
-- ============================================================
-- Objetivo:
-- Comparar os setores da equipe comercial considerando vendedores cadastrados, vendedores com vendas, volume e valor das vendas concluídas.
--
-- Interpretação esperada:
-- O KPI permite observar setores com maior utilização da equipe e maior geração
-- de receita. Como o LEFT JOIN preserva vendedores sem vendas, a visão não
-- esconde capacidade comercial ociosa.
-- ============================================================

SELECT
    vd.setor,
    COUNT(DISTINCT vd.id_vendedor) AS vendedores_cadastrados,
    COUNT(DISTINCT CASE
        WHEN v.id_venda IS NOT NULL THEN vd.id_vendedor
        ELSE NULL
    END) AS vendedores_com_venda,
    COUNT(v.id_venda) AS vendas_concluidas,
    COALESCE(ROUND(SUM(v.valor_total), 2), 0) AS valor_vendas,
    COALESCE(ROUND(AVG(v.valor_total), 2), 0) AS valor_medio_venda
FROM vendedores AS vd
LEFT JOIN vendas AS v
    ON vd.id_vendedor = v.id_vendedor
    AND v.status = 'Concluída'
GROUP BY vd.setor
ORDER BY valor_vendas DESC;



-- ============================================================
-- KPI 13 - Desempenho do portfólio por produto
-- ============================================================
-- Objetivo:
-- Exibir todos os produtos com número de vendas concluídas, unidades vendidas e faturamento líquido gerado pelos itens.
--
-- Interpretação esperada:
-- A consulta cria uma visão completa do portfólio: produtos com movimento
-- aparecem com seus resultados e produtos sem venda permanecem com zero. Isso
-- facilita identificar itens fortes, intermediários e sem tração.
-- ============================================================

WITH itens_concluidos AS (
    SELECT
        iv.id_produto,
        iv.id_venda,
        iv.quantidade,
        iv.quantidade * iv.valor_unitario
            * (1 - iv.desconto / 100.0) AS valor_liquido
    FROM itens_venda AS iv
    INNER JOIN vendas AS v
        ON iv.id_venda = v.id_venda
    WHERE v.status = 'Concluída'
),
desempenho_produtos AS (
    SELECT
        p.id_produto,
        p.nome_produto,
        p.categoria,
        COUNT(DISTINCT ic.id_venda) AS vendas_concluidas,
        COALESCE(SUM(ic.quantidade), 0) AS unidades_vendidas,
        COALESCE(SUM(ic.valor_liquido), 0) AS faturamento_liquido
    FROM produtos AS p
    LEFT JOIN itens_concluidos AS ic
        ON p.id_produto = ic.id_produto
    GROUP BY p.id_produto, p.nome_produto, p.categoria
)
SELECT
    dp.id_produto,
    dp.nome_produto,
    dp.categoria,
    dp.vendas_concluidas,
    dp.unidades_vendidas,
    ROUND(dp.faturamento_liquido, 2) AS faturamento_liquido
FROM desempenho_produtos AS dp
ORDER BY dp.faturamento_liquido DESC, dp.unidades_vendidas DESC;



-- ============================================================
-- KPI 14 - Clientes com relacionamento multcategoria
-- ============================================================
-- Objetivo:
-- Destacar clientes que realizaram compras concluídas em três ou mais categorias distintas e medir a intensidade desse relacionamento.
--
-- Interpretação esperada:
-- Esses clientes demonstram maior penetração do portfólio e potencial de
-- fidelidade. A empresa pode tratá-los como público prioritário para benefícios,
-- lançamentos e programas de relacionamento.
-- ============================================================

WITH perfil_cliente AS (
    SELECT
        c.id_cliente,
        c.nome_cliente,
        COUNT(DISTINCT v.id_venda) AS compras_concluidas,
        COUNT(DISTINCT p.categoria) AS categorias_distintas,
        SUM(v.valor_total) AS valor_total_compras
    FROM clientes AS c
    INNER JOIN vendas AS v
        ON c.id_cliente = v.id_cliente
    INNER JOIN itens_venda AS iv
        ON v.id_venda = iv.id_venda
    INNER JOIN produtos AS p
        ON iv.id_produto = p.id_produto
    WHERE v.status = 'Concluída'
    GROUP BY c.id_cliente, c.nome_cliente
)
SELECT
    pc.id_cliente,
    pc.nome_cliente,
    pc.compras_concluidas,
    pc.categorias_distintas,
    ROUND(pc.valor_total_compras, 2) AS valor_total_compras
FROM perfil_cliente AS pc
WHERE pc.categorias_distintas >= 3
ORDER BY pc.categorias_distintas DESC, pc.valor_total_compras DESC;



-- ============================================================
-- KPI 15 - Cobertura do catálogo por categoria
-- ============================================================
-- Objetivo:
-- Medir, por categoria, quantos produtos cadastrados tiveram ao menos uma venda concluída e qual percentual do catálogo realmente teve giro.
--
-- Interpretação esperada:
-- A cobertura baixa indica categorias com muitos produtos sem movimentação,
-- enquanto cobertura alta mostra maior aproveitamento do portfólio. O indicador
-- apoia decisões de mix, exposição e racionalização de catálogo.
-- ============================================================

WITH produtos_movimentados AS (
    SELECT DISTINCT
        iv.id_produto
    FROM itens_venda AS iv
    INNER JOIN vendas AS v
        ON iv.id_venda = v.id_venda
    WHERE v.status = 'Concluída'
),
cobertura_categoria AS (
    SELECT
        p.categoria,
        COUNT(p.id_produto) AS produtos_cadastrados,
        SUM(
            CASE
                WHEN pm.id_produto IS NOT NULL THEN 1
                ELSE 0
            END
        ) AS produtos_com_venda
    FROM produtos AS p
    LEFT JOIN produtos_movimentados AS pm
        ON p.id_produto = pm.id_produto
    GROUP BY p.categoria
)
SELECT
    cc.categoria,
    cc.produtos_cadastrados,
    cc.produtos_com_venda,
    cc.produtos_cadastrados - cc.produtos_com_venda
        AS produtos_sem_venda,
    ROUND(
        100.0 * cc.produtos_com_venda
        / NULLIF(cc.produtos_cadastrados, 0),
        2
    ) AS percentual_catalogo_com_giro
FROM cobertura_categoria AS cc
ORDER BY percentual_catalogo_com_giro DESC, cc.categoria ASC;

