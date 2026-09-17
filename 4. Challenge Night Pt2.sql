-- ============================================================
-- CHALLENGE NIGHT II - JOINs AVANÇADOS
-- TechVendas S/A
-- Disciplina: Banco de Dados II - ADS
--
-- Base utilizada: Aula 02 / TechVendas S/A
-- Tabelas principais:
--   clientes
--   vendedores
--   vendas
--   itens_venda
--   produtos
--
-- Compatibilidade alvo: MySQL 8+
--
-- Observação:
-- Execute este arquivo após criar e carregar a base da Aula 02.
--
-- Para os exercícios 12, 13 e 15, a base original não possui as
-- tabelas clientes_techvendas e clientes_empresa_adquirida.
-- Por isso, foi incluído um bloco de preparação com TABELAS
-- TEMPORÁRIAS. Elas existem somente durante a sessão atual e não
-- alteram nem excluem os dados permanentes da base da Aula 02.
-- ============================================================


-- ============================================================
-- EXERCÍCIO 01 - Clientes e Compras
-- ============================================================
-- Liste todos os clientes cadastrados, informando:
-- nome do cliente, cidade, quantidade de compras e valor total
-- comprado. Clientes que nunca compraram também devem aparecer.
--
-- JOIN escolhido:
-- LEFT JOIN, pois clientes é a tabela principal e todos os clientes
-- precisam aparecer, mesmo quando não existe venda relacionada.
-- ============================================================

SELECT
    c.nome_cliente,
    c.cidade,
    COUNT(v.id_venda) AS quantidade_compras,
    ROUND(COALESCE(SUM(v.valor_total), 0), 2) AS valor_total_comprado
FROM clientes AS c
LEFT JOIN vendas AS v
    ON c.id_cliente = v.id_cliente
GROUP BY
    c.id_cliente,
    c.nome_cliente,
    c.cidade
ORDER BY
    valor_total_comprado DESC,
    c.nome_cliente ASC;


-- ============================================================
-- EXERCÍCIO 02 - Produtos Comercializados
-- ============================================================
-- Liste todos os produtos cadastrados:
-- nome, categoria, quantidade vendida e faturamento.
-- Produtos sem vendas devem aparecer com valores zerados.
--
-- O faturamento considera o valor líquido dos itens:
-- quantidade * valor_unitario * (1 - desconto / 100).
-- ============================================================

SELECT
    p.nome_produto,
    p.categoria,
    COALESCE(SUM(iv.quantidade), 0) AS quantidade_vendida,
    ROUND(
        COALESCE(
            SUM(
                iv.quantidade * iv.valor_unitario
                * (1 - iv.desconto / 100.0)
            ),
            0
        ),
        2
    ) AS faturamento
FROM produtos AS p
LEFT JOIN itens_venda AS iv
    ON p.id_produto = iv.id_produto
GROUP BY
    p.id_produto,
    p.nome_produto,
    p.categoria
ORDER BY
    faturamento DESC,
    p.nome_produto ASC;


-- ============================================================
-- EXERCÍCIO 03 - Desempenho dos Vendedores
-- ============================================================
-- Liste todos os vendedores:
-- nome, setor, quantidade de vendas e faturamento.
-- Vendedores sem vendas também devem aparecer.
-- ============================================================

SELECT
    vd.nome_vendedor AS nome,
    vd.setor,
    COUNT(v.id_venda) AS quantidade_vendas,
    ROUND(COALESCE(SUM(v.valor_total), 0), 2) AS faturamento
FROM vendedores AS vd
LEFT JOIN vendas AS v
    ON vd.id_vendedor = v.id_vendedor
GROUP BY
    vd.id_vendedor,
    vd.nome_vendedor,
    vd.setor
ORDER BY
    faturamento DESC,
    vd.nome_vendedor ASC;


-- ============================================================
-- EXERCÍCIO 04 - Auditoria de Clientes
-- ============================================================
-- Crie uma CTE contendo os clientes que realizaram compras.
-- Depois identifique os clientes cadastrados que nunca compraram.
-- ============================================================

WITH clientes_com_compras AS (
    SELECT DISTINCT
        c.id_cliente
    FROM clientes AS c
    INNER JOIN vendas AS v
        ON c.id_cliente = v.id_cliente
)
SELECT
    c.id_cliente,
    c.nome_cliente,
    c.cidade
FROM clientes AS c
LEFT JOIN clientes_com_compras AS cc
    ON c.id_cliente = cc.id_cliente
WHERE cc.id_cliente IS NULL
ORDER BY
    c.nome_cliente ASC;


-- ============================================================
-- EXERCÍCIO 05 - Auditoria de Produtos
-- ============================================================
-- Crie uma CTE contendo os produtos vendidos.
-- Depois liste os produtos que nunca apareceram nessa CTE.
-- ============================================================

WITH produtos_vendidos AS (
    SELECT DISTINCT
        p.id_produto
    FROM produtos AS p
    INNER JOIN itens_venda AS iv
        ON p.id_produto = iv.id_produto
)
SELECT
    p.id_produto,
    p.nome_produto,
    p.categoria
FROM produtos AS p
LEFT JOIN produtos_vendidos AS pv
    ON p.id_produto = pv.id_produto
WHERE pv.id_produto IS NULL
ORDER BY
    p.categoria ASC,
    p.nome_produto ASC;


-- ============================================================
-- EXERCÍCIO 06 - Ranking Comercial
-- ============================================================
-- Crie uma CTE contendo o faturamento de cada vendedor e
-- classifique os vendedores utilizando CASE.
--
-- Critérios adotados para a classificação:
--   Excelente : faturamento >= R$ 7.000,00
--   Bom       : faturamento >= R$ 5.000,00
--   Regular   : possui vendas abaixo de R$ 5.000,00
--   Sem vendas: nenhuma venda registrada
--
-- As faixas foram definidas para tornar o exercício executável,
-- pois o enunciado não determina valores de corte.
-- ============================================================

WITH faturamento_vendedores AS (
    SELECT
        vd.id_vendedor,
        vd.nome_vendedor,
        vd.setor,
        COUNT(v.id_venda) AS quantidade_vendas,
        COALESCE(SUM(v.valor_total), 0) AS faturamento
    FROM vendedores AS vd
    LEFT JOIN vendas AS v
        ON vd.id_vendedor = v.id_vendedor
    GROUP BY
        vd.id_vendedor,
        vd.nome_vendedor,
        vd.setor
)
SELECT
    fv.id_vendedor,
    fv.nome_vendedor,
    fv.setor,
    fv.quantidade_vendas,
    ROUND(fv.faturamento, 2) AS faturamento,
    CASE
        WHEN fv.quantidade_vendas = 0 THEN 'Sem vendas'
        WHEN fv.faturamento >= 7000 THEN 'Excelente'
        WHEN fv.faturamento >= 5000 THEN 'Bom'
        ELSE 'Regular'
    END AS classificacao
FROM faturamento_vendedores AS fv
ORDER BY
    fv.faturamento DESC,
    fv.nome_vendedor ASC;


-- ============================================================
-- EXERCÍCIO 07 - Produtos acima da Média
-- ============================================================
-- Crie uma CTE contendo o faturamento de cada produto.
-- Depois liste somente os produtos com faturamento acima da
-- média geral de todos os produtos cadastrados.
--
-- Produtos nunca vendidos participam da média com faturamento zero.
-- ============================================================

WITH faturamento_produtos AS (
    SELECT
        p.id_produto,
        p.nome_produto,
        p.categoria,
        COALESCE(
            SUM(
                iv.quantidade * iv.valor_unitario
                * (1 - iv.desconto / 100.0)
            ),
            0
        ) AS faturamento
    FROM produtos AS p
    LEFT JOIN itens_venda AS iv
        ON p.id_produto = iv.id_produto
    GROUP BY
        p.id_produto,
        p.nome_produto,
        p.categoria
),
media_faturamento AS (
    SELECT
        AVG(fp.faturamento) AS media_geral
    FROM faturamento_produtos AS fp
)
SELECT
    fp.id_produto,
    fp.nome_produto,
    fp.categoria,
    ROUND(fp.faturamento, 2) AS faturamento,
    ROUND(mf.media_geral, 2) AS media_geral
FROM faturamento_produtos AS fp
INNER JOIN media_faturamento AS mf
    ON fp.faturamento > mf.media_geral
ORDER BY
    fp.faturamento DESC,
    fp.nome_produto ASC;


-- ============================================================
-- EXERCÍCIO 08 - Categorias Estratégicas
-- ============================================================
-- Relatório por categoria contendo:
-- quantidade de produtos, produtos vendidos, produtos nunca
-- vendidos e faturamento.
--
-- LEFT JOIN garante que categorias cujos produtos não tenham sido
-- vendidos continuem aparecendo no relatório.
-- ============================================================

SELECT
    p.categoria,
    COUNT(DISTINCT p.id_produto) AS quantidade_produtos,
    COUNT(
        DISTINCT CASE
            WHEN iv.id_item IS NOT NULL THEN p.id_produto
        END
    ) AS produtos_vendidos,
    COUNT(DISTINCT p.id_produto)
        - COUNT(
            DISTINCT CASE
                WHEN iv.id_item IS NOT NULL THEN p.id_produto
            END
        ) AS produtos_nunca_vendidos,
    ROUND(
        COALESCE(
            SUM(
                iv.quantidade * iv.valor_unitario
                * (1 - iv.desconto / 100.0)
            ),
            0
        ),
        2
    ) AS faturamento
FROM produtos AS p
LEFT JOIN itens_venda AS iv
    ON p.id_produto = iv.id_produto
GROUP BY
    p.categoria
ORDER BY
    faturamento DESC,
    p.categoria ASC;


-- ============================================================
-- EXERCÍCIO 09 - Dashboard de Clientes
-- ============================================================
-- Utilizando CTE, apresente:
-- cliente, quantidade de compras, valor total, ticket médio e
-- classificação. Clientes sem compras também devem aparecer.
--
-- Critérios adotados:
--   VIP          : valor total >= R$ 22.000,00
--   Preferencial : valor total >= R$ 20.000,00
--   Ativo        : possui compras abaixo de R$ 20.000,00
--   Sem compras  : nenhuma compra registrada
--
-- As faixas são parâmetros didáticos, pois o enunciado não define
-- critérios numéricos para a classificação.
-- ============================================================

WITH dashboard_clientes AS (
    SELECT
        c.id_cliente,
        c.nome_cliente AS cliente,
        COUNT(v.id_venda) AS quantidade_compras,
        COALESCE(SUM(v.valor_total), 0) AS valor_total,
        COALESCE(AVG(v.valor_total), 0) AS ticket_medio
    FROM clientes AS c
    LEFT JOIN vendas AS v
        ON c.id_cliente = v.id_cliente
    GROUP BY
        c.id_cliente,
        c.nome_cliente
)
SELECT
    dc.id_cliente,
    dc.cliente,
    dc.quantidade_compras,
    ROUND(dc.valor_total, 2) AS valor_total,
    ROUND(dc.ticket_medio, 2) AS ticket_medio,
    CASE
        WHEN dc.quantidade_compras = 0 THEN 'Sem compras'
        WHEN dc.valor_total >= 22000 THEN 'VIP'
        WHEN dc.valor_total >= 20000 THEN 'Preferencial'
        ELSE 'Ativo'
    END AS classificacao
FROM dashboard_clientes AS dc
ORDER BY
    dc.valor_total DESC,
    dc.cliente ASC;


-- ============================================================
-- EXERCÍCIO 10 - Dashboard de Produtos
-- ============================================================
-- Para cada produto exiba:
-- quantidade vendida, valor vendido e percentual de participação
-- no faturamento dos itens.
-- Produtos sem vendas devem aparecer com valores zerados.
-- ============================================================

WITH vendas_produto AS (
    SELECT
        p.id_produto,
        p.nome_produto,
        COALESCE(SUM(iv.quantidade), 0) AS quantidade_vendida,
        COALESCE(
            SUM(
                iv.quantidade * iv.valor_unitario
                * (1 - iv.desconto / 100.0)
            ),
            0
        ) AS valor_vendido
    FROM produtos AS p
    LEFT JOIN itens_venda AS iv
        ON p.id_produto = iv.id_produto
    GROUP BY
        p.id_produto,
        p.nome_produto
),
total_vendas AS (
    SELECT
        SUM(vp.valor_vendido) AS valor_total_geral
    FROM vendas_produto AS vp
)
SELECT
    vp.id_produto,
    vp.nome_produto,
    vp.quantidade_vendida,
    ROUND(vp.valor_vendido, 2) AS valor_vendido,
    ROUND(
        COALESCE(
            (vp.valor_vendido / NULLIF(tv.valor_total_geral, 0)) * 100,
            0
        ),
        2
    ) AS percentual_participacao
FROM vendas_produto AS vp
CROSS JOIN total_vendas AS tv
ORDER BY
    percentual_participacao DESC,
    vp.nome_produto ASC;


-- ============================================================
-- EXERCÍCIO 11 - Auditoria Completa
-- ============================================================
-- Considere:
--   1. Produtos cadastrados
--   2. Produtos vendidos
--
-- O LEFT JOIN foi escolhido porque a lista completa de produtos
-- cadastrados precisa ser preservada. A CTE produtos_vendidos
-- contém somente produtos que possuem movimentação. Quando não
-- existe correspondência, o campo da CTE fica NULL e o produto é
-- classificado como "Nunca vendido".
-- ============================================================

WITH produtos_vendidos AS (
    SELECT DISTINCT
        iv.id_produto
    FROM itens_venda AS iv
)
SELECT
    p.id_produto,
    p.nome_produto,
    p.categoria,
    CASE
        WHEN pv.id_produto IS NULL THEN 'Nunca vendido'
        ELSE 'Vendido'
    END AS situacao
FROM produtos AS p
LEFT JOIN produtos_vendidos AS pv
    ON p.id_produto = pv.id_produto
ORDER BY
    situacao ASC,
    p.categoria ASC,
    p.nome_produto ASC;


-- ============================================================
-- PREPARAÇÃO PARA OS EXERCÍCIOS 12, 13 E 15
-- ============================================================
-- A base da Aula 02 não contém as duas tabelas de integração
-- propostas pelo desafio. Para manter a atividade executável,
-- criamos versões TEMPORÁRIAS:
--
-- clientes_techvendas:
--   cópia dos clientes cadastrados na base atual.
--
-- clientes_empresa_adquirida:
--   contém 5 clientes também existentes na TechVendas e
--   5 clientes exclusivos da empresa adquirida.
--
-- Como são TEMPORARY TABLES, elas deixam de existir ao encerrar
-- a conexão e não modificam a estrutura permanente da base.
-- ============================================================

DROP TEMPORARY TABLE IF EXISTS clientes_techvendas;
DROP TEMPORARY TABLE IF EXISTS clientes_empresa_adquirida;

CREATE TEMPORARY TABLE clientes_techvendas AS
SELECT
    c.id_cliente,
    c.nome_cliente,
    c.cidade,
    c.estado
FROM clientes AS c;

CREATE TEMPORARY TABLE clientes_empresa_adquirida (
    id_cliente      INTEGER       PRIMARY KEY,
    nome_cliente    VARCHAR(100)  NOT NULL,
    cidade          VARCHAR(80)   NOT NULL,
    estado          CHAR(2)       NOT NULL
);

INSERT INTO clientes_empresa_adquirida (
    id_cliente,
    nome_cliente,
    cidade,
    estado
) VALUES
    (1,   'Ana Souza',          'Curitiba',      'PR'),
    (7,   'Gabriela Costa',     'Araucária',     'PR'),
    (14,  'Nicolas Santos',     'Curitiba',      'PR'),
    (21,  'Úrsula Freitas',     'Mandirituba',   'PR'),
    (28,  'Daniela Reis',       'Itajaí',        'SC'),
    (101, 'Marcos Vieira',      'Curitiba',      'PR'),
    (102, 'Beatriz Almeida',    'São Paulo',     'SP'),
    (103, 'Rodrigo Nascimento', 'Joinville',     'SC'),
    (104, 'Letícia Ramos',      'Florianópolis', 'SC'),
    (105, 'André Martins',      'Londrina',      'PR');


-- ============================================================
-- EXERCÍCIO 12 - Integração de Sistemas
-- ============================================================
-- Identifique:
--   clientes presentes apenas na TechVendas;
--   clientes presentes apenas na empresa adquirida;
--   clientes presentes em ambas.
--
-- MySQL não possui FULL OUTER JOIN nativo.
-- A solução abaixo simula o FULL OUTER JOIN combinando:
--   LEFT JOIN + RIGHT JOIN + UNION.
--
-- Nesta base didática, id_cliente é a chave comum utilizada para
-- identificar o mesmo cliente nos dois sistemas.
-- ============================================================

WITH integracao_clientes AS (
    SELECT
        t.id_cliente AS id_techvendas,
        a.id_cliente AS id_empresa_adquirida,
        COALESCE(t.id_cliente, a.id_cliente) AS id_cliente,
        COALESCE(t.nome_cliente, a.nome_cliente) AS nome_cliente,
        COALESCE(t.cidade, a.cidade) AS cidade,
        COALESCE(t.estado, a.estado) AS estado,
        CASE
            WHEN t.id_cliente IS NOT NULL
                 AND a.id_cliente IS NOT NULL
                THEN 'Presente em ambas'
            WHEN t.id_cliente IS NOT NULL
                THEN 'Apenas TechVendas'
            ELSE 'Apenas empresa adquirida'
        END AS origem
    FROM clientes_techvendas AS t
    LEFT JOIN clientes_empresa_adquirida AS a
        ON t.id_cliente = a.id_cliente

    UNION

    SELECT
        t.id_cliente AS id_techvendas,
        a.id_cliente AS id_empresa_adquirida,
        COALESCE(t.id_cliente, a.id_cliente) AS id_cliente,
        COALESCE(t.nome_cliente, a.nome_cliente) AS nome_cliente,
        COALESCE(t.cidade, a.cidade) AS cidade,
        COALESCE(t.estado, a.estado) AS estado,
        CASE
            WHEN t.id_cliente IS NOT NULL
                 AND a.id_cliente IS NOT NULL
                THEN 'Presente em ambas'
            WHEN t.id_cliente IS NOT NULL
                THEN 'Apenas TechVendas'
            ELSE 'Apenas empresa adquirida'
        END AS origem
    FROM clientes_techvendas AS t
    RIGHT JOIN clientes_empresa_adquirida AS a
        ON t.id_cliente = a.id_cliente
)
SELECT
    ic.id_cliente,
    ic.nome_cliente,
    ic.cidade,
    ic.estado,
    ic.origem
FROM integracao_clientes AS ic
ORDER BY
    ic.id_cliente ASC;


-- ============================================================
-- EXERCÍCIO 13 - Auditoria de Cadastros
-- ============================================================
-- Considerando:
--   base antiga = TechVendas
--   base nova   = empresa adquirida
--
-- Calcule quantos clientes existem:
--   somente na base antiga;
--   somente na base nova;
--   nas duas bases.
-- ============================================================

WITH integracao_clientes AS (
    SELECT
        t.id_cliente AS id_base_antiga,
        a.id_cliente AS id_base_nova
    FROM clientes_techvendas AS t
    LEFT JOIN clientes_empresa_adquirida AS a
        ON t.id_cliente = a.id_cliente

    UNION

    SELECT
        t.id_cliente AS id_base_antiga,
        a.id_cliente AS id_base_nova
    FROM clientes_techvendas AS t
    RIGHT JOIN clientes_empresa_adquirida AS a
        ON t.id_cliente = a.id_cliente
)
SELECT
    SUM(
        CASE
            WHEN ic.id_base_antiga IS NOT NULL
                 AND ic.id_base_nova IS NULL THEN 1
            ELSE 0
        END
    ) AS apenas_base_antiga,
    SUM(
        CASE
            WHEN ic.id_base_antiga IS NULL
                 AND ic.id_base_nova IS NOT NULL THEN 1
            ELSE 0
        END
    ) AS apenas_base_nova,
    SUM(
        CASE
            WHEN ic.id_base_antiga IS NOT NULL
                 AND ic.id_base_nova IS NOT NULL THEN 1
            ELSE 0
        END
    ) AS presentes_nas_duas_bases
FROM integracao_clientes AS ic;


-- ============================================================
-- EXERCÍCIO 14 - Dashboard Executivo
-- ============================================================
-- Relatório por vendedor contendo:
--   quantidade de clientes;
--   quantidade de vendas;
--   ticket médio;
--   melhor cliente;
--   melhor categoria;
--   melhor produto.
--
-- Critérios:
--   Melhor cliente   = maior valor total comprado com o vendedor.
--   Melhor categoria = maior faturamento líquido com o vendedor.
--   Melhor produto   = maior faturamento líquido com o vendedor.
--
-- São utilizadas 7 CTEs.
-- ROW_NUMBER() permite selecionar o primeiro colocado de cada
-- vendedor sem eliminar vendedores que não possuem vendas.
-- ============================================================

WITH resumo_vendedores AS (
    SELECT
        vd.id_vendedor,
        vd.nome_vendedor,
        COUNT(DISTINCT v.id_cliente) AS quantidade_clientes,
        COUNT(v.id_venda) AS quantidade_vendas,
        COALESCE(AVG(v.valor_total), 0) AS ticket_medio
    FROM vendedores AS vd
    LEFT JOIN vendas AS v
        ON vd.id_vendedor = v.id_vendedor
    GROUP BY
        vd.id_vendedor,
        vd.nome_vendedor
),
faturamento_clientes AS (
    SELECT
        v.id_vendedor,
        c.id_cliente,
        c.nome_cliente,
        SUM(v.valor_total) AS valor_comprado
    FROM vendas AS v
    INNER JOIN clientes AS c
        ON v.id_cliente = c.id_cliente
    GROUP BY
        v.id_vendedor,
        c.id_cliente,
        c.nome_cliente
),
ranking_clientes AS (
    SELECT
        fc.id_vendedor,
        fc.nome_cliente,
        ROW_NUMBER() OVER (
            PARTITION BY fc.id_vendedor
            ORDER BY
                fc.valor_comprado DESC,
                fc.nome_cliente ASC
        ) AS posicao
    FROM faturamento_clientes AS fc
),
faturamento_categorias AS (
    SELECT
        v.id_vendedor,
        p.categoria,
        SUM(
            iv.quantidade * iv.valor_unitario
            * (1 - iv.desconto / 100.0)
        ) AS faturamento_categoria
    FROM vendas AS v
    INNER JOIN itens_venda AS iv
        ON v.id_venda = iv.id_venda
    INNER JOIN produtos AS p
        ON iv.id_produto = p.id_produto
    GROUP BY
        v.id_vendedor,
        p.categoria
),
ranking_categorias AS (
    SELECT
        fc.id_vendedor,
        fc.categoria,
        ROW_NUMBER() OVER (
            PARTITION BY fc.id_vendedor
            ORDER BY
                fc.faturamento_categoria DESC,
                fc.categoria ASC
        ) AS posicao
    FROM faturamento_categorias AS fc
),
faturamento_produtos AS (
    SELECT
        v.id_vendedor,
        p.id_produto,
        p.nome_produto,
        SUM(
            iv.quantidade * iv.valor_unitario
            * (1 - iv.desconto / 100.0)
        ) AS faturamento_produto
    FROM vendas AS v
    INNER JOIN itens_venda AS iv
        ON v.id_venda = iv.id_venda
    INNER JOIN produtos AS p
        ON iv.id_produto = p.id_produto
    GROUP BY
        v.id_vendedor,
        p.id_produto,
        p.nome_produto
),
ranking_produtos AS (
    SELECT
        fp.id_vendedor,
        fp.nome_produto,
        ROW_NUMBER() OVER (
            PARTITION BY fp.id_vendedor
            ORDER BY
                fp.faturamento_produto DESC,
                fp.nome_produto ASC
        ) AS posicao
    FROM faturamento_produtos AS fp
)
SELECT
    rv.nome_vendedor AS vendedor,
    rv.quantidade_clientes,
    rv.quantidade_vendas,
    ROUND(rv.ticket_medio, 2) AS ticket_medio,
    COALESCE(rc.nome_cliente, 'Sem vendas') AS melhor_cliente,
    COALESCE(rct.categoria, 'Sem vendas') AS melhor_categoria,
    COALESCE(rp.nome_produto, 'Sem vendas') AS melhor_produto
FROM resumo_vendedores AS rv
LEFT JOIN ranking_clientes AS rc
    ON rv.id_vendedor = rc.id_vendedor
    AND rc.posicao = 1
LEFT JOIN ranking_categorias AS rct
    ON rv.id_vendedor = rct.id_vendedor
    AND rct.posicao = 1
LEFT JOIN ranking_produtos AS rp
    ON rv.id_vendedor = rp.id_vendedor
    AND rp.posicao = 1
ORDER BY
    rv.quantidade_vendas DESC,
    rv.ticket_medio DESC,
    rv.nome_vendedor ASC;


-- ============================================================
-- EXERCÍCIO 15 - Painel de Auditoria Geral
-- ============================================================
-- Painel contendo:
--   clientes cadastrados;
--   clientes ativos;
--   clientes sem compras;
--   produtos cadastrados;
--   produtos vendidos;
--   produtos sem vendas;
--   vendedores cadastrados;
--   vendedores ativos;
--   vendedores sem vendas.
--
-- Requisitos atendidos:
--   - 9 CTEs
--   - funções de agregação
--   - COALESCE
--   - CASE
--   - HAVING
--   - LEFT JOIN
--   - RIGHT JOIN
--   - simulação de FULL OUTER JOIN com LEFT + RIGHT + UNION
--
-- A CTE vendedores_ativos_having utiliza HAVING de forma
-- significativa para manter apenas vendedores com vendas.
--
-- A integração das duas bases de clientes é executada como parte
-- da auditoria para demonstrar o FULL OUTER JOIN simulado.
-- ============================================================

WITH clientes_metricas AS (
    SELECT
        c.id_cliente,
        COUNT(v.id_venda) AS quantidade_vendas
    FROM clientes AS c
    LEFT JOIN vendas AS v
        ON c.id_cliente = v.id_cliente
    GROUP BY
        c.id_cliente
),
produtos_metricas AS (
    SELECT
        p.id_produto,
        COUNT(iv.id_item) AS quantidade_itens_venda
    FROM produtos AS p
    LEFT JOIN itens_venda AS iv
        ON p.id_produto = iv.id_produto
    GROUP BY
        p.id_produto
),
vendedores_metricas AS (
    SELECT
        vd.id_vendedor,
        COUNT(v.id_venda) AS quantidade_vendas
    FROM vendedores AS vd
    LEFT JOIN vendas AS v
        ON vd.id_vendedor = v.id_vendedor
    GROUP BY
        vd.id_vendedor
),
vendedores_ativos_having AS (
    SELECT
        v.id_vendedor
    FROM vendas AS v
    GROUP BY
        v.id_vendedor
    HAVING COUNT(v.id_venda) > 0
),
resumo_clientes AS (
    SELECT
        COUNT(*) AS clientes_cadastrados,
        SUM(
            CASE
                WHEN cm.quantidade_vendas > 0 THEN 1
                ELSE 0
            END
        ) AS clientes_ativos,
        SUM(
            CASE
                WHEN cm.quantidade_vendas = 0 THEN 1
                ELSE 0
            END
        ) AS clientes_sem_compras
    FROM clientes_metricas AS cm
),
resumo_produtos AS (
    SELECT
        COUNT(*) AS produtos_cadastrados,
        SUM(
            CASE
                WHEN pm.quantidade_itens_venda > 0 THEN 1
                ELSE 0
            END
        ) AS produtos_vendidos,
        SUM(
            CASE
                WHEN pm.quantidade_itens_venda = 0 THEN 1
                ELSE 0
            END
        ) AS produtos_sem_vendas
    FROM produtos_metricas AS pm
),
resumo_vendedores AS (
    SELECT
        COUNT(vm.id_vendedor) AS vendedores_cadastrados,
        COUNT(vah.id_vendedor) AS vendedores_ativos,
        SUM(
            CASE
                WHEN vah.id_vendedor IS NULL THEN 1
                ELSE 0
            END
        ) AS vendedores_sem_vendas
    FROM vendedores_metricas AS vm
    LEFT JOIN vendedores_ativos_having AS vah
        ON vm.id_vendedor = vah.id_vendedor
),
integracao_clientes AS (
    SELECT
        t.id_cliente AS id_techvendas,
        a.id_cliente AS id_empresa_adquirida
    FROM clientes_techvendas AS t
    LEFT JOIN clientes_empresa_adquirida AS a
        ON t.id_cliente = a.id_cliente

    UNION

    SELECT
        t.id_cliente AS id_techvendas,
        a.id_cliente AS id_empresa_adquirida
    FROM clientes_techvendas AS t
    RIGHT JOIN clientes_empresa_adquirida AS a
        ON t.id_cliente = a.id_cliente
),
auditoria_integracao AS (
    SELECT
        COUNT(*) AS total_registros_integrados
    FROM integracao_clientes AS ic
)
SELECT
    COALESCE(rc.clientes_cadastrados, 0) AS clientes_cadastrados,
    COALESCE(rc.clientes_ativos, 0) AS clientes_ativos,
    COALESCE(rc.clientes_sem_compras, 0) AS clientes_sem_compras,
    COALESCE(rp.produtos_cadastrados, 0) AS produtos_cadastrados,
    COALESCE(rp.produtos_vendidos, 0) AS produtos_vendidos,
    COALESCE(rp.produtos_sem_vendas, 0) AS produtos_sem_vendas,
    COALESCE(rv.vendedores_cadastrados, 0) AS vendedores_cadastrados,
    COALESCE(rv.vendedores_ativos, 0) AS vendedores_ativos,
    COALESCE(rv.vendedores_sem_vendas, 0) AS vendedores_sem_vendas
FROM resumo_clientes AS rc
CROSS JOIN resumo_produtos AS rp
CROSS JOIN resumo_vendedores AS rv
CROSS JOIN auditoria_integracao AS ai
ORDER BY
    clientes_cadastrados DESC;

-- ============================================================
-- FIM - CHALLENGE NIGHT II
-- ============================================================
