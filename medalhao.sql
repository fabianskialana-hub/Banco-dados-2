-- ============================================================
-- HANDS-ON - Engenharia de Dados / Arquitetura Medalhao
-- Banco de Dados II - MySQL 8.0+
-- ============================================================
-- Antes de executar este arquivo, execute os scripts do professor
-- 01_camada_bronze.sql, 02_camada_silver.sql, 03_camada_gold.sql
-- e 04_procedure_silver_desafio.sql, nessa ordem.
-- Este arquivo substitui a procedure inicial e cria a Gold.
-- Nenhum dado da Bronze e alterado por estas procedures.

CREATE DATABASE IF NOT EXISTS db_sp
    CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- ============================================================
-- PARTE 1 - PROCEDURE SILVER (Bronze -> Silver)
-- ============================================================
DROP PROCEDURE IF EXISTS db_sp.sp_carregar_silver;

DELIMITER $$
CREATE PROCEDURE db_sp.sp_carregar_silver()
BEGIN
    -- Se ocorrer um erro, desfaz a carga e informa o erro original.
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        DROP TEMPORARY TABLE IF EXISTS tmp_vendas_silver;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_vendas_silver;
    START TRANSACTION;

    -- 1. Limpeza: apagar as vendas antes dos clientes por causa da FK.
    -- DELETE permite ROLLBACK, ao contrario de TRUNCATE.
    DELETE FROM db_silver.tb_vendas_rejeitadas;
    DELETE FROM db_silver.tb_vendas;
    DELETE FROM db_silver.tb_clientes;

    -- 2. Clientes: padronizar datas, classificar e corrigir e-mails.
    -- A consulta interna prepara a data no formato YYYY-MM-DD.
    INSERT INTO db_silver.tb_clientes
        (id_cliente, nome, email, status_email, cidade, data_cadastro)
    SELECT
        id_cliente,
        nome,
        CASE status_email
            WHEN 'VALIDO' THEN email
            WHEN 'CORRIGIDO' THEN CONCAT(email, '.com')
            ELSE NULL
        END,
        status_email,
        cidade,
        -- Verifica mes e dia, inclusive fevereiro e anos bissextos.
        CASE
            WHEN data_iso REGEXP '^[1-9][0-9]{3}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$'
            THEN CASE
                WHEN CAST(RIGHT(data_iso, 2) AS UNSIGNED)
                     <= DAY(LAST_DAY(CONCAT(LEFT(data_iso, 7), '-01')))
                THEN STR_TO_DATE(data_iso, '%Y-%m-%d')
                ELSE NULL
            END
            ELSE NULL
        END
    FROM (
        SELECT id_cliente, nome, email, cidade,
            CASE
                WHEN email NOT REGEXP '[[:space:]]'
                     AND email REGEXP '^[^@]+@([[:alnum:]-]+[.])+[[:alpha:]]{2,}$'
                    THEN 'VALIDO'
                WHEN email NOT REGEXP '[[:space:]]'
                     AND REGEXP_LIKE(email, '^[^@]+@gmail$', 'c')
                    THEN 'CORRIGIDO'
                ELSE 'INVALIDO'
            END AS status_email,
            CASE
                WHEN data_cadastro REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
                    THEN data_cadastro
                WHEN data_cadastro REGEXP '^[0-9]{4}/[0-9]{2}/[0-9]{2}$'
                    THEN REPLACE(data_cadastro, '/', '-')
                WHEN data_cadastro REGEXP '^[0-9]{4}[.][0-9]{2}[.][0-9]{2}$'
                    THEN REPLACE(data_cadastro, '.', '-')
                WHEN data_cadastro REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{4}$'
                    THEN CONCAT(RIGHT(data_cadastro, 4), '-',
                                SUBSTRING(data_cadastro, 4, 2), '-',
                                LEFT(data_cadastro, 2))
                ELSE NULL
            END AS data_iso
        FROM db_bronze.tb_clientes_raw
    ) AS clientes;

    -- 3. Vendas: preparar os dados uma unica vez em tabela temporaria.
    -- A consulta mais interna normaliza os textos; a seguinte converte
    -- apenas os formatos validos; a externa define o motivo da rejeicao.
    CREATE TEMPORARY TABLE tmp_vendas_silver ENGINE=InnoDB AS
    SELECT
        v.*,
        CASE
            WHEN c.id_cliente IS NULL THEN 'CLIENTE_INEXISTENTE'
            WHEN v.valor_tratado IS NULL THEN 'VALOR_INVALIDO'
            WHEN v.valor_tratado <= 0 THEN 'VALOR_NAO_POSITIVO'
            WHEN v.data_tratada IS NULL THEN 'DATA_INVALIDA'
            ELSE NULL
        END AS motivo
    FROM (
        SELECT
            id_venda, id_cliente, valor_venda_original,
            data_venda_original, produto,
            -- DECIMAL(12,2): ate 10 digitos inteiros e 2 decimais.
            CASE
                WHEN valor_texto REGEXP '^[+-]?[0-9]{1,10}([.][0-9]{1,2})?$'
                THEN CAST(valor_texto AS DECIMAL(12,2))
                ELSE NULL
            END AS valor_tratado,
            CASE
                WHEN data_iso REGEXP '^[1-9][0-9]{3}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$'
                THEN CASE
                    WHEN CAST(RIGHT(data_iso, 2) AS UNSIGNED)
                         <= DAY(LAST_DAY(CONCAT(LEFT(data_iso, 7), '-01')))
                    THEN STR_TO_DATE(data_iso, '%Y-%m-%d')
                    ELSE NULL
                END
                ELSE NULL
            END AS data_tratada
        FROM (
            SELECT
                id_venda, id_cliente, produto,
                valor_venda AS valor_venda_original,
                data_venda AS data_venda_original,
                CASE
                    -- Formato brasileiro: 1.200,00 ou 399,90.
                    WHEN TRIM(valor_venda) REGEXP '^[+-]?([0-9]+|[0-9]{1,3}([.][0-9]{3})+),[0-9]{1,2}$'
                        THEN REPLACE(REPLACE(TRIM(valor_venda), '.', ''), ',', '.')
                    -- Formato inteiro ou decimal com ponto: 45, 150.5, 75.50.
                    WHEN TRIM(valor_venda) REGEXP '^[+-]?[0-9]+([.][0-9]{1,2})?$'
                        THEN TRIM(valor_venda)
                    ELSE NULL
                END AS valor_texto,
                CASE
                    WHEN data_venda REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
                        THEN data_venda
                    WHEN data_venda REGEXP '^[0-9]{4}/[0-9]{2}/[0-9]{2}$'
                        THEN REPLACE(data_venda, '/', '-')
                    WHEN data_venda REGEXP '^[0-9]{4}[.][0-9]{2}[.][0-9]{2}$'
                        THEN REPLACE(data_venda, '.', '-')
                    WHEN data_venda REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{4}$'
                        THEN CONCAT(RIGHT(data_venda, 4), '-',
                                    SUBSTRING(data_venda, 4, 2), '-',
                                    LEFT(data_venda, 2))
                    ELSE NULL
                END AS data_iso
            FROM db_bronze.tb_vendas_raw
        ) AS vendas_normalizadas
    ) AS v
    LEFT JOIN db_silver.tb_clientes AS c
        ON c.id_cliente = v.id_cliente;

    -- 4. Somente vendas sem motivo de rejeicao entram na tabela valida.
    INSERT INTO db_silver.tb_vendas
        (id_venda, id_cliente, valor_venda, data_venda, produto)
    SELECT id_venda, id_cliente, valor_tratado, data_tratada, produto
    FROM tmp_vendas_silver
    WHERE motivo IS NULL;

    -- 5. Vendas rejeitadas mantem o ID e os dados originais da Bronze.
    INSERT INTO db_silver.tb_vendas_rejeitadas
        (id_venda, id_cliente, valor_venda_original, data_venda_original,
         produto, motivo)
    SELECT id_venda, id_cliente, valor_venda_original, data_venda_original,
           produto, motivo
    FROM tmp_vendas_silver
    WHERE motivo IS NOT NULL;

    DROP TEMPORARY TABLE tmp_vendas_silver;
    COMMIT;
END$$
DELIMITER ;

-- ============================================================
-- PARTE 2 - PROCEDURE GOLD (Silver -> Gold)
-- ============================================================
DROP PROCEDURE IF EXISTS db_sp.sp_carregar_gold;

DELIMITER $$
CREATE PROCEDURE db_sp.sp_carregar_gold()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        DROP TEMPORARY TABLE IF EXISTS tmp_resumo_vendas;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_resumo_vendas;
    START TRANSACTION;

    -- LEFT JOIN preserva clientes sem vendas.
    -- COUNT(v.id_venda) conta apenas vendas existentes.
    -- COALESCE substitui NULL por zero em SUM e AVG.
    CREATE TEMPORARY TABLE tmp_resumo_vendas ENGINE=InnoDB AS
    SELECT
        c.id_cliente,
        c.nome AS nome_cliente,
        COALESCE(SUM(v.valor_venda), 0) AS total_vendas,
        COUNT(v.id_venda) AS qtd_vendas,
        COALESCE(ROUND(AVG(v.valor_venda), 2), 0) AS ticket_medio
    FROM db_silver.tb_clientes AS c
    LEFT JOIN db_silver.tb_vendas AS v
        ON c.id_cliente = v.id_cliente
    GROUP BY c.id_cliente, c.nome;

    -- Limpa o relatorio antigo e grava o novo dentro da transacao.
    DELETE FROM db_gold.tb_relatorio_vendas;

    INSERT INTO db_gold.tb_relatorio_vendas
        (id_cliente, nome_cliente, total_vendas, qtd_vendas, ticket_medio)
    SELECT id_cliente, nome_cliente, total_vendas, qtd_vendas, ticket_medio
    FROM tmp_resumo_vendas;

    DROP TEMPORARY TABLE tmp_resumo_vendas;
    COMMIT;
END$$
DELIMITER ;

-- ============================================================
-- PARTE 3 - CONSULTAS DE VALIDACAO
-- ============================================================

-- TESTE 1: executar e conferir a Silver.
CALL db_sp.sp_carregar_silver();
SELECT * FROM db_silver.tb_clientes ORDER BY id_cliente;
SELECT * FROM db_silver.tb_vendas ORDER BY id_venda;
SELECT * FROM db_silver.tb_vendas_rejeitadas ORDER BY id_venda;

SELECT status_email, COUNT(*) AS qtd_clientes
FROM db_silver.tb_clientes
GROUP BY status_email;

SELECT motivo, COUNT(*) AS qtd_vendas
FROM db_silver.tb_vendas_rejeitadas
GROUP BY motivo;

-- TESTE 2: executar e conferir a Gold.
CALL db_sp.sp_carregar_gold();
SELECT * FROM db_gold.tb_relatorio_vendas ORDER BY id_cliente;

-- TESTE 3: reexecucao e comparacao dos totais.
-- Guarda os numeros da primeira execucao em variaveis da sessao.
SELECT COUNT(*) INTO @clientes_antes FROM db_silver.tb_clientes;
SELECT COUNT(*), COALESCE(SUM(valor_venda), 0)
INTO @validas_antes, @receita_silver_antes FROM db_silver.tb_vendas;
SELECT COUNT(*) INTO @rejeitadas_antes FROM db_silver.tb_vendas_rejeitadas;
SELECT COUNT(*), COALESCE(SUM(total_vendas), 0)
INTO @gold_antes, @receita_gold_antes FROM db_gold.tb_relatorio_vendas;

CALL db_sp.sp_carregar_silver();
CALL db_sp.sp_carregar_gold();

-- O resultado esperado e IGUAL em todas as linhas.
SELECT 'Clientes Silver' AS indicador, @clientes_antes AS antes,
       COUNT(*) AS depois, IF(COUNT(*) = @clientes_antes, 'IGUAL', 'DIFERENTE') AS resultado
FROM db_silver.tb_clientes
UNION ALL
SELECT 'Vendas validas', @validas_antes, COUNT(*),
       IF(COUNT(*) = @validas_antes, 'IGUAL', 'DIFERENTE')
FROM db_silver.tb_vendas
UNION ALL
SELECT 'Vendas rejeitadas', @rejeitadas_antes, COUNT(*),
       IF(COUNT(*) = @rejeitadas_antes, 'IGUAL', 'DIFERENTE')
FROM db_silver.tb_vendas_rejeitadas
UNION ALL
SELECT 'Clientes Gold', @gold_antes, COUNT(*),
       IF(COUNT(*) = @gold_antes, 'IGUAL', 'DIFERENTE')
FROM db_gold.tb_relatorio_vendas
UNION ALL
SELECT 'Receita Silver', @receita_silver_antes, COALESCE(SUM(valor_venda), 0),
       IF(COALESCE(SUM(valor_venda), 0) = @receita_silver_antes, 'IGUAL', 'DIFERENTE')
FROM db_silver.tb_vendas
UNION ALL
SELECT 'Receita Gold', @receita_gold_antes, COALESCE(SUM(total_vendas), 0),
       IF(COALESCE(SUM(total_vendas), 0) = @receita_gold_antes, 'IGUAL', 'DIFERENTE')
FROM db_gold.tb_relatorio_vendas;

-- Verificacao de IDs duplicados (nenhuma linha deve ser retornada).
SELECT 'Clientes Silver' AS tabela, id_cliente AS id, COUNT(*) AS qtd
FROM db_silver.tb_clientes GROUP BY id_cliente HAVING COUNT(*) > 1
UNION ALL
SELECT 'Vendas Silver', id_venda, COUNT(*)
FROM db_silver.tb_vendas GROUP BY id_venda HAVING COUNT(*) > 1
UNION ALL
SELECT 'Vendas rejeitadas', id_venda, COUNT(*)
FROM db_silver.tb_vendas_rejeitadas GROUP BY id_venda HAVING COUNT(*) > 1
UNION ALL
SELECT 'Clientes Gold', id_cliente, COUNT(*)
FROM db_gold.tb_relatorio_vendas GROUP BY id_cliente HAVING COUNT(*) > 1;

-- Confere se todas as vendas da Bronze foram classificadas uma unica vez.
SELECT b.id_venda
FROM db_bronze.tb_vendas_raw AS b
LEFT JOIN db_silver.tb_vendas AS v ON v.id_venda = b.id_venda
LEFT JOIN db_silver.tb_vendas_rejeitadas AS r ON r.id_venda = b.id_venda
WHERE (v.id_venda IS NULL AND r.id_venda IS NULL)
   OR (v.id_venda IS NOT NULL AND r.id_venda IS NOT NULL);
-- Esperado: nenhuma linha.

-- TESTE 4: indicadores gerenciais.

-- a) Tres clientes com maior faturamento (desempate pelo ID).
SELECT id_cliente, nome_cliente, total_vendas
FROM db_gold.tb_relatorio_vendas
ORDER BY total_vendas DESC, id_cliente ASC
LIMIT 3;

-- b) Cliente com maior ticket medio.
SELECT id_cliente, nome_cliente, ticket_medio
FROM db_gold.tb_relatorio_vendas
WHERE qtd_vendas > 0
ORDER BY ticket_medio DESC, id_cliente ASC
LIMIT 1;

-- c) Clientes que nao realizaram compras validas.
SELECT id_cliente, nome_cliente, total_vendas, qtd_vendas, ticket_medio
FROM db_gold.tb_relatorio_vendas
WHERE qtd_vendas = 0;

-- d) Faturamento total na Silver.
SELECT COALESCE(SUM(valor_venda), 0) AS receita_silver
FROM db_silver.tb_vendas;

-- e) Faturamento total na Gold.
SELECT COALESCE(SUM(total_vendas), 0) AS receita_gold
FROM db_gold.tb_relatorio_vendas;

-- f) Comparacao final: os faturamentos devem ser iguais.
SELECT receita_silver, receita_gold,
       IF(receita_silver = receita_gold, 'IGUAL', 'DIFERENTE') AS resultado
FROM (
    SELECT
        (SELECT COALESCE(SUM(valor_venda), 0) FROM db_silver.tb_vendas) AS receita_silver,
        (SELECT COALESCE(SUM(total_vendas), 0) FROM db_gold.tb_relatorio_vendas) AS receita_gold
) AS conferencia;

-- RESULTADOS ESPERADOS COM OS DADOS ORIGINAIS DO PROFESSOR:
-- 25 clientes Silver / 25 clientes Gold.
-- 22 e-mails validos, 1 corrigido, 2 invalidos.
-- 67 vendas validas, 5 rejeitadas (IDs 8, 19, 30, 41 e 55).
-- Receita Silver = Receita Gold = 39279.85.
-- Maior faturamento e ticket medio: Thiago Ribeiro.
-- Cliente sem vendas validas: Sofia Nunes.
