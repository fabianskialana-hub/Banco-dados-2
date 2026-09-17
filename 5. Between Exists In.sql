-- ============================================================
-- MISSÕES DA NOITE - TechVendas S/A
-- Arquivo: BetweenExistsIn.sql
-- Disciplina: Banco de Dados II - ADS
--
-- Compatibilidade alvo: MySQL 8+
--
-- IMPORTANTE:
-- A base TechVendas utilizada nas atividades anteriores possui:
--   clientes, vendedores, vendas, itens_venda e produtos.
--
-- Porém, esta nova lista utiliza campos que não existem naquela
-- versão da base:
--   clientes.renda
--   produtos.estoque
--
-- Além disso, a base anterior possui vendas em 2026, enquanto a
-- Missão 7 solicita vendas do primeiro trimestre de 2025.
--
-- Para manter esta atividade executável SEM alterar a base original,
-- este arquivo cria tabelas TEMPORÁRIAS a partir da TechVendas da
-- Aula 02 e acrescenta somente os dados necessários às missões.
--
-- As tabelas temporárias deixam de existir ao encerrar a sessão.
-- ============================================================


-- ============================================================
-- PREPARAÇÃO DA BASE TEMPORÁRIA PARA AS MISSÕES
-- ============================================================

DROP TEMPORARY TABLE IF EXISTS itens_venda_missoes;
DROP TEMPORARY TABLE IF EXISTS vendas_missoes;
DROP TEMPORARY TABLE IF EXISTS produtos_missoes;
DROP TEMPORARY TABLE IF EXISTS vendedores_missoes;
DROP TEMPORARY TABLE IF EXISTS clientes_missoes;


-- ------------------------------------------------------------
-- CLIENTES
-- ------------------------------------------------------------
-- A renda é criada apenas para esta atividade.
-- A fórmula gera valores variados, permitindo testar as faixas
-- solicitadas nas Missões 5, 6 e 19.
-- ------------------------------------------------------------

CREATE TEMPORARY TABLE clientes_missoes AS
SELECT
    c.id_cliente,
    c.nome_cliente,
    c.cidade,
    c.estado,
    CAST(
        2500 + ((c.id_cliente - 1) % 12) * 500
        AS DECIMAL(10,2)
    ) AS renda
FROM clientes AS c;


-- ------------------------------------------------------------
-- VENDEDORES
-- ------------------------------------------------------------

CREATE TEMPORARY TABLE vendedores_missoes AS
SELECT
    vd.id_vendedor,
    vd.nome_vendedor,
    vd.setor
FROM vendedores AS vd;

-- Registro didático para que a busca por "Eduardo" da Missão 14
-- produza resultado sem modificar a tabela permanente.
INSERT INTO vendedores_missoes (
    id_vendedor,
    nome_vendedor,
    setor
) VALUES (
    51,
    'Eduardo Martins',
    'E-commerce'
);


-- ------------------------------------------------------------
-- PRODUTOS
-- ------------------------------------------------------------
-- O estoque é criado apenas para esta atividade.
-- ------------------------------------------------------------

CREATE TEMPORARY TABLE produtos_missoes AS
SELECT
    p.id_produto,
    p.nome_produto,
    p.categoria,
    p.marca,
    p.preco,
    5 + ((p.id_produto * 7) % 46) AS estoque
FROM produtos AS p;


-- ------------------------------------------------------------
-- VENDAS
-- ------------------------------------------------------------

CREATE TEMPORARY TABLE vendas_missoes AS
SELECT
    v.id_venda,
    v.data_venda,
    v.id_cliente,
    v.id_vendedor,
    v.forma_pagamento,
    v.status,
    v.valor_total
FROM vendas AS v;

-- Registros históricos didáticos em 2025 para a Missão 7.
INSERT INTO vendas_missoes (
    id_venda,
    data_venda,
    id_cliente,
    id_vendedor,
    forma_pagamento,
    status,
    valor_total
) VALUES
    (101, '2025-01-15', 1, 1, 'Pix',               'Concluída', 4599.90),
    (102, '2025-02-20', 3, 3, 'Cartão de Crédito', 'Concluída',  659.80),
    (103, '2025-03-28', 7, 5, 'Boleto',             'Concluída', 1099.80),
    (104, '2025-04-05', 8, 7, 'Pix',                'Concluída',  399.90);


-- ------------------------------------------------------------
-- ITENS DE VENDA
-- ------------------------------------------------------------

CREATE TEMPORARY TABLE itens_venda_missoes AS
SELECT
    iv.id_item,
    iv.id_venda,
    iv.id_produto,
    iv.quantidade,
    iv.valor_unitario,
    iv.desconto
FROM itens_venda AS iv;

INSERT INTO itens_venda_missoes (
    id_item,
    id_venda,
    id_produto,
    quantidade,
    valor_unitario,
    desconto
) VALUES
    (101, 101, 1, 1, 4599.90, 0.00),
    (102, 102, 3, 2,  329.90, 0.00),
    (103, 103, 5, 2,  449.90, 0.00),
    (104, 104, 8, 1,  399.90, 0.00);


-- ============================================================
-- PARTE 1 - COALESCE
-- ============================================================


-- ------------------------------------------------------------
-- MISSÃO 1 - Clientes sem compras
-- ------------------------------------------------------------
-- Marketing precisa de todos os clientes e do valor total gasto.
-- Clientes sem compras devem aparecer com 0,00.
-- Obrigatório: LEFT JOIN, agregação e COALESCE.
-- ------------------------------------------------------------

SELECT
    c.nome_cliente,
    c.cidade,
    ROUND(COALESCE(SUM(v.valor_total), 0.00), 2) AS valor_total_gasto
FROM clientes_missoes AS c
LEFT JOIN vendas_missoes AS v
    ON c.id_cliente = v.id_cliente
GROUP BY
    c.id_cliente,
    c.nome_cliente,
    c.cidade
ORDER BY
    valor_total_gasto DESC,
    c.nome_cliente ASC;


-- ------------------------------------------------------------
-- MISSÃO 2 - Produtos sem vendas
-- ------------------------------------------------------------
-- Exiba nome, preço, estoque e quantidade total vendida.
-- Produtos sem vendas devem aparecer com quantidade 0.
-- Obrigatório: LEFT JOIN, SUM() e COALESCE.
-- ------------------------------------------------------------

SELECT
    p.nome_produto,
    p.preco,
    p.estoque,
    COALESCE(SUM(iv.quantidade), 0) AS quantidade_total_vendida
FROM produtos_missoes AS p
LEFT JOIN itens_venda_missoes AS iv
    ON p.id_produto = iv.id_produto
GROUP BY
    p.id_produto,
    p.nome_produto,
    p.preco,
    p.estoque
ORDER BY
    quantidade_total_vendida DESC,
    p.nome_produto ASC;


-- ------------------------------------------------------------
-- MISSÃO 3 - Desempenho dos vendedores
-- ------------------------------------------------------------
-- Exiba todos os vendedores, a quantidade de vendas e o
-- faturamento total. Quem não vendeu deve aparecer com zeros.
-- Obrigatório: LEFT JOIN, COUNT(), SUM() e COALESCE.
-- ------------------------------------------------------------

SELECT
    vd.nome_vendedor,
    COUNT(v.id_venda) AS quantidade_vendas,
    ROUND(COALESCE(SUM(v.valor_total), 0.00), 2) AS faturamento_total
FROM vendedores_missoes AS vd
LEFT JOIN vendas_missoes AS v
    ON vd.id_vendedor = v.id_vendedor
GROUP BY
    vd.id_vendedor,
    vd.nome_vendedor
ORDER BY
    faturamento_total DESC,
    vd.nome_vendedor ASC;


-- ------------------------------------------------------------
-- MISSÃO 4 - Classificação de clientes
-- ------------------------------------------------------------
-- Crie uma CTE contendo todos os clientes e seu total gasto.
-- Clientes sem compras devem aparecer com zero.
-- Obrigatório: CTE, LEFT JOIN e COALESCE.
-- ------------------------------------------------------------

WITH total_por_cliente AS (
    SELECT
        c.id_cliente,
        c.nome_cliente,
        c.cidade,
        COALESCE(SUM(v.valor_total), 0.00) AS total_gasto
    FROM clientes_missoes AS c
    LEFT JOIN vendas_missoes AS v
        ON c.id_cliente = v.id_cliente
    GROUP BY
        c.id_cliente,
        c.nome_cliente,
        c.cidade
)
SELECT
    tpc.nome_cliente AS nome,
    tpc.cidade,
    ROUND(tpc.total_gasto, 2) AS total_gasto
FROM total_por_cliente AS tpc
ORDER BY
    tpc.total_gasto DESC,
    tpc.nome_cliente ASC;


-- ============================================================
-- PARTE 2 - BETWEEN E >= / <=
-- ============================================================


-- ------------------------------------------------------------
-- MISSÃO 5 - Clientes por faixa de renda
-- ------------------------------------------------------------
-- Liste clientes com renda entre R$ 3.000 e R$ 6.000.
-- Obrigatório: BETWEEN.
-- ------------------------------------------------------------

SELECT
    c.nome_cliente AS nome,
    c.cidade,
    c.renda
FROM clientes_missoes AS c
WHERE c.renda BETWEEN 3000 AND 6000
ORDER BY
    c.renda ASC,
    c.nome_cliente ASC;


-- ------------------------------------------------------------
-- MISSÃO 6 - Comparando formas de escrever intervalos
-- ------------------------------------------------------------
-- Mesma faixa da missão anterior, sem BETWEEN.
-- Obrigatório: >= e <=.
-- ------------------------------------------------------------

SELECT
    c.nome_cliente AS nome,
    c.cidade,
    c.renda
FROM clientes_missoes AS c
WHERE c.renda >= 3000
  AND c.renda <= 6000
ORDER BY
    c.renda ASC,
    c.nome_cliente ASC;

-- COMPARAÇÃO:
-- Os resultados das Missões 5 e 6 devem ser IGUAIS.
-- BETWEEN é inclusivo nas duas extremidades.
--
-- Portanto:
--     renda BETWEEN 3000 AND 6000
-- equivale a:
--     renda >= 3000 AND renda <= 6000


-- ------------------------------------------------------------
-- MISSÃO 7 - Período de vendas
-- ------------------------------------------------------------
-- Vendas realizadas no primeiro trimestre de 2025.
-- Exiba código, data, cliente e vendedor.
-- Obrigatório: BETWEEN + JOIN.
-- ------------------------------------------------------------

SELECT
    v.id_venda AS codigo_venda,
    v.data_venda AS data,
    c.nome_cliente AS cliente,
    vd.nome_vendedor AS vendedor
FROM vendas_missoes AS v
INNER JOIN clientes_missoes AS c
    ON v.id_cliente = c.id_cliente
INNER JOIN vendedores_missoes AS vd
    ON v.id_vendedor = vd.id_vendedor
WHERE v.data_venda BETWEEN '2025-01-01' AND '2025-03-31'
ORDER BY
    v.data_venda ASC,
    v.id_venda ASC;


-- ------------------------------------------------------------
-- MISSÃO 8 - Produtos em determinada faixa de preço
-- ------------------------------------------------------------
-- Produtos com preço >= R$ 100 e <= R$ 250.
-- Não utilizar BETWEEN.
-- ------------------------------------------------------------

SELECT
    p.nome_produto AS produto,
    p.preco,
    p.estoque
FROM produtos_missoes AS p
WHERE p.preco >= 100
  AND p.preco <= 250
ORDER BY
    p.preco ASC,
    p.nome_produto ASC;


-- ============================================================
-- PARTE 3 - IN
-- ============================================================


-- ------------------------------------------------------------
-- MISSÃO 9 - Campanha regional
-- ------------------------------------------------------------
-- Clientes de Curitiba, Colombo ou São José dos Pinhais.
-- Obrigatório: IN.
-- ------------------------------------------------------------

SELECT
    c.id_cliente,
    c.nome_cliente,
    c.cidade
FROM clientes_missoes AS c
WHERE c.cidade IN (
    'Curitiba',
    'Colombo',
    'São José dos Pinhais'
)
ORDER BY
    c.cidade ASC,
    c.nome_cliente ASC;


-- ------------------------------------------------------------
-- MISSÃO 10 - Produtos selecionados
-- ------------------------------------------------------------
-- Produtos de códigos 1, 3, 5 e 7.
-- Obrigatório: IN.
-- ------------------------------------------------------------

SELECT
    p.id_produto AS codigo,
    p.nome_produto AS nome,
    p.preco,
    p.estoque
FROM produtos_missoes AS p
WHERE p.id_produto IN (1, 3, 5, 7)
ORDER BY
    p.id_produto ASC;


-- ------------------------------------------------------------
-- MISSÃO 11 - Vendas de vendedores selecionados
-- ------------------------------------------------------------
-- Vendas dos vendedores 1, 3 e 5.
-- Obrigatório: IN + JOIN.
-- ------------------------------------------------------------

SELECT
    vd.nome_vendedor,
    v.id_venda AS codigo_venda,
    v.data_venda
FROM vendas_missoes AS v
INNER JOIN vendedores_missoes AS vd
    ON v.id_vendedor = vd.id_vendedor
WHERE vd.id_vendedor IN (1, 3, 5)
ORDER BY
    vd.nome_vendedor ASC,
    v.data_venda ASC;


-- ============================================================
-- PARTE 4 - LIKE
-- ============================================================


-- ------------------------------------------------------------
-- MISSÃO 12 - Busca por nomes
-- ------------------------------------------------------------
-- Clientes cujo nome começa com a letra A.
-- Obrigatório: LIKE.
-- ------------------------------------------------------------

SELECT
    c.nome_cliente AS nome,
    c.cidade,
    c.renda
FROM clientes_missoes AS c
WHERE c.nome_cliente LIKE 'A%'
ORDER BY
    c.nome_cliente ASC;


-- ------------------------------------------------------------
-- MISSÃO 13 - Busca por sobrenome
-- ------------------------------------------------------------
-- Clientes cujo nome completo termina com "Silva".
-- ------------------------------------------------------------

SELECT
    c.nome_cliente AS nome,
    c.cidade,
    c.renda
FROM clientes_missoes AS c
WHERE c.nome_cliente LIKE '%Silva'
ORDER BY
    c.nome_cliente ASC;


-- ------------------------------------------------------------
-- MISSÃO 14 - Busca por parte do nome
-- ------------------------------------------------------------
-- Vendedores que possuem "Eduardo" em qualquer parte do nome.
-- Obrigatório: LIKE com % antes e depois.
-- ------------------------------------------------------------

SELECT
    vd.id_vendedor,
    vd.nome_vendedor,
    vd.setor
FROM vendedores_missoes AS vd
WHERE vd.nome_vendedor LIKE '%Eduardo%'
ORDER BY
    vd.nome_vendedor ASC;


-- ============================================================
-- PARTE 5 - EXISTS
-- ============================================================


-- ------------------------------------------------------------
-- MISSÃO 15 - Clientes que já compraram
-- ------------------------------------------------------------
-- Não utilizar INNER JOIN.
-- Obrigatório: EXISTS.
-- ------------------------------------------------------------

SELECT
    c.id_cliente AS codigo,
    c.nome_cliente AS nome,
    c.cidade
FROM clientes_missoes AS c
WHERE EXISTS (
    SELECT 1
    FROM vendas_missoes AS v
    WHERE v.id_cliente = c.id_cliente
)
ORDER BY
    c.nome_cliente ASC;


-- ------------------------------------------------------------
-- MISSÃO 16 - Produtos que já foram vendidos
-- ------------------------------------------------------------
-- Obrigatório: EXISTS.
-- ------------------------------------------------------------

SELECT
    p.id_produto AS codigo,
    p.nome_produto AS nome,
    p.preco
FROM produtos_missoes AS p
WHERE EXISTS (
    SELECT 1
    FROM itens_venda_missoes AS iv
    WHERE iv.id_produto = p.id_produto
)
ORDER BY
    p.nome_produto ASC;


-- ------------------------------------------------------------
-- MISSÃO 17 - Vendedores ativos
-- ------------------------------------------------------------
-- Vendedores que possuem pelo menos uma venda.
-- Obrigatório: EXISTS.
-- ------------------------------------------------------------

SELECT
    vd.id_vendedor AS codigo_vendedor,
    vd.nome_vendedor AS nome_vendedor
FROM vendedores_missoes AS vd
WHERE EXISTS (
    SELECT 1
    FROM vendas_missoes AS v
    WHERE v.id_vendedor = vd.id_vendedor
)
ORDER BY
    vd.nome_vendedor ASC;


-- ------------------------------------------------------------
-- MISSÃO 18 - Clientes que NÃO compraram
-- ------------------------------------------------------------
-- Obrigatório: NOT EXISTS.
-- ------------------------------------------------------------

SELECT
    c.nome_cliente AS nome,
    c.cidade,
    c.renda
FROM clientes_missoes AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM vendas_missoes AS v
    WHERE v.id_cliente = c.id_cliente
)
ORDER BY
    c.nome_cliente ASC;


-- ============================================================
-- PARTE 6 - COMBINANDO OS CONCEITOS
-- ============================================================


-- ------------------------------------------------------------
-- MISSÃO 19 - Clientes de alto potencial
-- ------------------------------------------------------------
-- Critérios:
--   renda entre R$ 5.000 e R$ 8.000;
--   cidade em Curitiba, Colombo ou São José dos Pinhais;
--   pelo menos uma compra realizada.
--
-- Obrigatório: BETWEEN + IN + EXISTS.
-- ------------------------------------------------------------

SELECT
    c.nome_cliente AS cliente,
    c.cidade,
    c.renda
FROM clientes_missoes AS c
WHERE c.renda BETWEEN 5000 AND 8000
  AND c.cidade IN (
      'Curitiba',
      'Colombo',
      'São José dos Pinhais'
  )
  AND EXISTS (
      SELECT 1
      FROM vendas_missoes AS v
      WHERE v.id_cliente = c.id_cliente
  )
ORDER BY
    c.renda DESC,
    c.nome_cliente ASC;


-- ------------------------------------------------------------
-- MISSÃO 20 - Produtos estratégicos
-- ------------------------------------------------------------
-- Critérios:
--   preço entre R$ 100 e R$ 300;
--   produto já vendido;
--   estoque superior a 20 unidades.
--
-- Obrigatório: BETWEEN + EXISTS.
-- ------------------------------------------------------------

SELECT
    p.nome_produto AS produto,
    p.preco,
    p.estoque
FROM produtos_missoes AS p
WHERE p.preco BETWEEN 100 AND 300
  AND p.estoque > 20
  AND EXISTS (
      SELECT 1
      FROM itens_venda_missoes AS iv
      WHERE iv.id_produto = p.id_produto
  )
ORDER BY
    p.preco ASC,
    p.nome_produto ASC;


-- ============================================================
-- FIM - MISSÕES DA NOITE
-- ============================================================
