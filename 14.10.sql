CREATE DATABASE IF NOT EXISTS db_techmarket;
USE db_techmarket;

CREATE TABLE clientes (
    id_cliente INT PRIMARY KEY,
    nome VARCHAR(100),
    cidade VARCHAR(60),
    estado CHAR(2)
);

CREATE TABLE vendedores (
    id_vendedor INT PRIMARY KEY,
    nome VARCHAR(100),
    equipe VARCHAR(50)
);

CREATE TABLE produtos (
    id_produto INT PRIMARY KEY,
    descricao VARCHAR(100),
    categoria VARCHAR(50),
    preco DECIMAL(10,2)
);

CREATE TABLE pedidos (
    id_pedido INT PRIMARY KEY,
    id_cliente INT,
    id_vendedor INT,
    data_pedido DATE,
    status_pedido VARCHAR(20),
    FOREIGN KEY (id_cliente) REFERENCES clientes(id_cliente),
    FOREIGN KEY (id_vendedor) REFERENCES vendedores(id_vendedor)
);

CREATE TABLE itens_pedido (
    id_item INT PRIMARY KEY,
    id_pedido INT,
    id_produto INT,
    quantidade INT,
    preco_unitario DECIMAL(10,2),
    desconto_percentual DECIMAL(5,2),
    FOREIGN KEY (id_pedido) REFERENCES pedidos(id_pedido),
    FOREIGN KEY (id_produto) REFERENCES produtos(id_produto)
);

INSERT INTO clientes VALUES
(1,'Ana Souza','Curitiba','PR'),
(2,'Bruno Lima','Londrina','PR'),
(3,'Carla Mendes','Sao Paulo','SP'),
(4,'Daniel Rocha','Curitiba','PR'),
(5,'Eduarda Alves','Joinville','SC'),
(6,'Felipe Costa','Campinas','SP'),
(7,'Gabriela Martins','Maringa','PR'),
(8,'Henrique Dias','Florianopolis','SC');

INSERT INTO vendedores VALUES
(1,'Marcos Silva','Sul'),
(2,'Patricia Gomes','Sul'),
(3,'Ricardo Oliveira','Sudeste'),
(4,'Juliana Ferreira','Sudeste');

INSERT INTO produtos VALUES
(1,'Notebook Pro', 'Computadores',4500.00),
(2,'Mouse Gamer','Perifericos',180.00),
(3,'Teclado Mecanico','Perifericos',350.00),
(4,'Monitor 27','Monitores',1400.00),
(5,'Headset Pro','Audio',420.00),
(6,'Webcam HD','Acessorios',260.00),
(7,'SSD 1TB','Armazenamento',550.00),
(8,'Hub USB-C','Acessorios',150.00);

INSERT INTO pedidos VALUES
(101,1,1,'2026-09-01','Faturado'),
(102,2,1,'2026-09-02','Faturado'),
(103,3,3,'2026-09-03','Faturado'),
(104,4,2,'2026-09-05','Cancelado'),
(105,5,2,'2026-09-06','Faturado'),
(106,6,3,'2026-09-08','Faturado'),
(107,1,1,'2026-09-10','Faturado'),
(108,7,2,'2026-09-12','Pendente'),
(109,2,2,'2026-09-15','Faturado'),
(110,3,3,'2026-09-17','Faturado'),
(111,5,1,'2026-09-19','Faturado'),
(112,6,3,'2026-09-22','Faturado');

INSERT INTO itens_pedido VALUES
(1,101,1,1,4500,10),
(2,101,2,2,180,0),
(3,102,3,2,350,5),
(4,102,5,1,420,0),
(5,103,4,2,1400,10),
(6,103,6,1,260,0),
(7,104,1,1,4500,0),
(8,105,7,2,550,5),
(9,105,8,3,150,0),
(10,106,1,2,4500,5),
(11,106,3,1,350,0),
(12,107,4,1,1400,0),
(13,107,5,2,420,10),
(14,108,2,4,180,0),
(15,109,6,3,260,0),
(16,109,8,2,150,5),
(17,110,7,1,550,0),
(18,110,2,3,180,10),
(19,111,3,2,350,0),
(20,112,1,1,4500,15);

-- missao 1 - visao consolidada das vendas
CREATE OR REPLACE VIEW vw_vendas_detalhadas AS
SELECT
    ip.id_item,
    p.id_pedido,
    p.data_pedido,
    c.id_cliente,
    c.nome AS cliente,
    c.cidade,
    c.estado,
    v.id_vendedor,
    v.nome AS vendedor,
    v.equipe,
    pr.id_produto,
    pr.descricao AS produto,
    pr.categoria,
    ip.quantidade,
    ip.preco_unitario,
    ip.desconto_percentual,
    ROUND(ip.quantidade * ip.preco_unitario, 2) AS valor_bruto,
    ROUND(
        (ip.quantidade * ip.preco_unitario)
        * (COALESCE(ip.desconto_percentual, 0) / 100),
        2
    ) AS valor_desconto,
    ROUND(
        (ip.quantidade * ip.preco_unitario)
        * (1 - COALESCE(ip.desconto_percentual, 0) / 100),
        2
    ) AS valor_faturado
FROM pedidos AS p
INNER JOIN clientes AS c
    ON c.id_cliente = p.id_cliente
INNER JOIN vendedores AS v
    ON v.id_vendedor = p.id_vendedor
INNER JOIN itens_pedido AS ip
    ON ip.id_pedido = p.id_pedido
INNER JOIN produtos AS pr
    ON pr.id_produto = ip.id_produto
WHERE p.status_pedido = 'Faturado';

-- 1. todas as vendas do maior para o menor valor faturado
SELECT *
FROM vw_vendas_detalhadas
ORDER BY valor_faturado DESC;

-- 2. 5 itens de venda com maior valor faturado
SELECT
    id_pedido,
    cliente,
    produto,
    valor_faturado
FROM vw_vendas_detalhadas
ORDER BY valor_faturado DESC
LIMIT 5;

-- 3. vendas realizadas para clientes do Parana
SELECT *
FROM vw_vendas_detalhadas
WHERE estado = 'PR'
ORDER BY data_pedido ASC, id_pedido ASC;

-- missão 2 - desempenho dos vendedores
CREATE OR REPLACE VIEW vw_desempenho_vendedores AS
SELECT
    v.id_vendedor,
    v.nome AS vendedor,
    v.equipe,
    COUNT(DISTINCT p.id_pedido) AS quantidade_pedidos_faturados,
    COALESCE(SUM(ip.quantidade), 0) AS quantidade_unidades_vendidas,
    ROUND(
        COALESCE(
            SUM(
                ip.quantidade
                * ip.preco_unitario
                * (1 - COALESCE(ip.desconto_percentual, 0) / 100)
            ),
            0
        ),
        2
    ) AS faturamento_total
FROM vendedores AS v
LEFT JOIN pedidos AS p
    ON p.id_vendedor = v.id_vendedor
   AND p.status_pedido = 'Faturado'
LEFT JOIN itens_pedido AS ip
    ON ip.id_pedido = p.id_pedido
GROUP BY
    v.id_vendedor,
    v.nome,
    v.equipe;

-- 4. ranking dos vendedores por faturamento com ticket medio
SELECT
    id_vendedor,
    vendedor,
    equipe,
    quantidade_pedidos_faturados,
    quantidade_unidades_vendidas,
    faturamento_total,
    CASE
        WHEN quantidade_pedidos_faturados = 0 THEN 0
        ELSE ROUND(
            faturamento_total / quantidade_pedidos_faturados,
            2
        )
    END AS ticket_medio_por_pedido
FROM vw_desempenho_vendedores
ORDER BY faturamento_total DESC;

-- 5. faturamento total e quantidade de pedidos por equipe
SELECT
    equipe,
    SUM(quantidade_pedidos_faturados) AS quantidade_pedidos_faturados,
    ROUND(SUM(faturamento_total), 2) AS faturamento_total
FROM vw_desempenho_vendedores
GROUP BY equipe
ORDER BY faturamento_total DESC;

-- missão 3 - visão estratégica de produtos
CREATE OR REPLACE VIEW vw_desempenho_produtos AS
SELECT
    pr.id_produto,
    pr.descricao AS produto,
    pr.categoria,
    COALESCE(
        SUM(
            CASE
                WHEN p.status_pedido = 'Faturado'
                THEN ip.quantidade
                ELSE 0
            END
        ),
        0
    ) AS quantidade_unidades_vendidas,
    COUNT(
        DISTINCT CASE
            WHEN p.status_pedido = 'Faturado'
            THEN p.id_pedido
            ELSE NULL
        END
    ) AS quantidade_pedidos_faturados,
    ROUND(
        COALESCE(
            SUM(
                CASE
                    WHEN p.status_pedido = 'Faturado'
                    THEN ip.quantidade
                         * ip.preco_unitario
                         * (1 - COALESCE(ip.desconto_percentual, 0) / 100)
                    ELSE 0
                END
            ),
            0
        ),
        2
    ) AS faturamento_total
FROM produtos AS pr
LEFT JOIN itens_pedido AS ip
    ON ip.id_produto = pr.id_produto
LEFT JOIN pedidos AS p
    ON p.id_pedido = ip.id_pedido
GROUP BY
    pr.id_produto,
    pr.descricao,
    pr.categoria;

-- 6. produtos com maior receita
SELECT
    id_produto,
    produto,
    categoria,
    quantidade_unidades_vendidas,
    faturamento_total
FROM vw_desempenho_produtos
ORDER BY faturamento_total DESC;

-- 7. categorias com faturamento superior a R$ 2000
SELECT
    categoria,
    SUM(quantidade_unidades_vendidas) AS quantidade_unidades_vendidas,
    ROUND(SUM(faturamento_total), 2) AS faturamento_total
FROM vw_desempenho_produtos
GROUP BY categoria
HAVING SUM(faturamento_total) > 2000
ORDER BY faturamento_total DESC;

-- 8. 3 produtos com maior valor medio faturado por unidade
SELECT
    id_produto,
    produto,
    categoria,
    quantidade_unidades_vendidas,
    faturamento_total,
    ROUND(
        faturamento_total / NULLIF(quantidade_unidades_vendidas, 0),
        2
    ) AS valor_medio_faturado_por_unidade
FROM vw_desempenho_produtos
WHERE quantidade_unidades_vendidas > 0
ORDER BY valor_medio_faturado_por_unidade DESC
LIMIT 3;

-- missão 4 - comportamento dos clientes
CREATE OR REPLACE VIEW vw_resumo_clientes AS
SELECT
    c.id_cliente,
    c.nome AS cliente,
    c.cidade,
    c.estado,
    COUNT(DISTINCT p.id_pedido) AS quantidade_pedidos_faturados,
    ROUND(
        COALESCE(
            SUM(
                ip.quantidade
                * ip.preco_unitario
                * (1 - COALESCE(ip.desconto_percentual, 0) / 100)
            ),
            0
        ),
        2
    ) AS valor_total_gasto
FROM clientes AS c
LEFT JOIN pedidos AS p
    ON p.id_cliente = c.id_cliente
   AND p.status_pedido = 'Faturado'
LEFT JOIN itens_pedido AS ip
    ON ip.id_pedido = p.id_pedido
GROUP BY
    c.id_cliente,
    c.nome,
    c.cidade,
    c.estado;

-- 9. ranking dos clientes por valor acumulado com ticket medio
SELECT
    id_cliente,
    cliente,
    cidade,
    estado,
    quantidade_pedidos_faturados,
    valor_total_gasto,
    CASE
        WHEN quantidade_pedidos_faturados = 0 THEN 0
        ELSE ROUND(
            valor_total_gasto / quantidade_pedidos_faturados,
            2
        )
    END AS ticket_medio
FROM vw_resumo_clientes
ORDER BY valor_total_gasto DESC;

-- 10. classificacao dos clientes em VIP regular e sem compras
SELECT
    id_cliente,
    cliente,
    estado,
    quantidade_pedidos_faturados,
    valor_total_gasto,
    CASE
        WHEN valor_total_gasto >= 5000 THEN 'VIP'
        WHEN valor_total_gasto > 0 THEN 'Regular'
        ELSE 'Sem compras'
    END AS classificacao_cliente
FROM vw_resumo_clientes
ORDER BY valor_total_gasto DESC;

-- 11. faturamento, quantidade de clientes e media por estado
SELECT
    estado,
    ROUND(SUM(valor_total_gasto), 2) AS faturamento_total,
    COUNT(*) AS quantidade_clientes_cadastrados,
    ROUND(AVG(valor_total_gasto), 2) AS media_faturamento_por_cliente
FROM vw_resumo_clientes
GROUP BY estado
ORDER BY faturamento_total DESC;


-- missão 5 - painel executivo / integração de views

-- 12. desempenho por equipe
SELECT
    e.equipe,
    COALESCE(v.quantidade_pedidos_faturados, 0)
        AS quantidade_pedidos_faturados,
    COALESCE(v.faturamento_total, 0)
        AS faturamento_total,
    CASE
        WHEN COALESCE(v.quantidade_pedidos_faturados, 0) = 0 THEN 0
        ELSE ROUND(
            v.faturamento_total / v.quantidade_pedidos_faturados,
            2
        )
    END AS ticket_medio_equipe
FROM (
    SELECT DISTINCT equipe
    FROM vw_desempenho_vendedores
) AS e
LEFT JOIN (
    SELECT
        equipe,
        COUNT(DISTINCT id_pedido) AS quantidade_pedidos_faturados,
        ROUND(SUM(valor_faturado), 2) AS faturamento_total
    FROM vw_vendas_detalhadas
    GROUP BY equipe
) AS v
    ON v.equipe = e.equipe
ORDER BY faturamento_total DESC;

-- 13. participacao de cada categoria no faturamento total
SELECT
    dp.categoria,
    ROUND(SUM(dp.faturamento_total), 2) AS faturamento_categoria,
    ROUND(
        (
            SUM(dp.faturamento_total)
            / NULLIF(
                (SELECT SUM(valor_faturado)
                 FROM vw_vendas_detalhadas),
                0
            )
        ) * 100,
        2
    ) AS percentual_participacao
FROM vw_desempenho_produtos AS dp
GROUP BY dp.categoria
ORDER BY faturamento_categoria DESC;

-- 14. clientes com faturamento superior a media dos clientes que compram
SELECT
    rc.cliente,
    rc.estado,
    rc.valor_total_gasto,
    ROUND(
        rc.valor_total_gasto - m.media_faturamento_clientes,
        2
    ) AS diferenca_em_relacao_a_media
FROM vw_resumo_clientes AS rc
CROSS JOIN (
    SELECT AVG(t.total_cliente) AS media_faturamento_clientes
    FROM (
        SELECT
            id_cliente,
            SUM(valor_faturado) AS total_cliente
        FROM vw_vendas_detalhadas
        GROUP BY id_cliente
    ) AS t
) AS m
WHERE rc.valor_total_gasto > m.media_faturamento_clientes
ORDER BY rc.valor_total_gasto DESC;

-- missão 6 - desconto total por vendedor
CREATE OR REPLACE VIEW vw_desempenho_vendedores AS
SELECT
    v.id_vendedor,
    v.nome AS vendedor,
    v.equipe,
    COUNT(DISTINCT p.id_pedido) AS quantidade_pedidos_faturados,
    COALESCE(SUM(ip.quantidade), 0) AS quantidade_unidades_vendidas,
    ROUND(
        COALESCE(
            SUM(
                ip.quantidade
                * ip.preco_unitario
                * (1 - COALESCE(ip.desconto_percentual, 0) / 100)
            ),
            0
        ),
        2
    ) AS faturamento_total,
    ROUND(
        COALESCE(
            SUM(
                ip.quantidade
                * ip.preco_unitario
                * (COALESCE(ip.desconto_percentual, 0) / 100)
            ),
            0
        ),
        2
    ) AS desconto_total_concedido
FROM vendedores AS v
LEFT JOIN pedidos AS p
    ON p.id_vendedor = v.id_vendedor
   AND p.status_pedido = 'Faturado'
LEFT JOIN itens_pedido AS ip
    ON ip.id_pedido = p.id_pedido
GROUP BY
    v.id_vendedor,
    v.nome,
    v.equipe;

-- consulta de conferencia da nova coluna
SELECT *
FROM vw_desempenho_vendedores
ORDER BY faturamento_total DESC;

-- reexecucao do relatorio 4 apos a alteracao da VIEW
SELECT
    id_vendedor,
    vendedor,
    equipe,
    quantidade_pedidos_faturados,
    quantidade_unidades_vendidas,
    faturamento_total,
    CASE
        WHEN quantidade_pedidos_faturados = 0 THEN 0
        ELSE ROUND(
            faturamento_total / quantidade_pedidos_faturados,
            2
        )
    END AS ticket_medio_por_pedido
FROM vw_desempenho_vendedores
ORDER BY faturamento_total DESC;

-- reexecucao do relatorio 5 apos a alteracao da VIEW
SELECT
    equipe,
    SUM(quantidade_pedidos_faturados) AS quantidade_pedidos_faturados,
    ROUND(SUM(faturamento_total), 2) AS faturamento_total
FROM vw_desempenho_vendedores
GROUP BY equipe
ORDER BY faturamento_total DESC;

-- reexecucao do relatorio 12 que tambem usa vw_desempenho_vendedores
SELECT
    e.equipe,
    COALESCE(v.quantidade_pedidos_faturados, 0)
        AS quantidade_pedidos_faturados,
    COALESCE(v.faturamento_total, 0)
        AS faturamento_total,
    CASE
        WHEN COALESCE(v.quantidade_pedidos_faturados, 0) = 0 THEN 0
        ELSE ROUND(
            v.faturamento_total / v.quantidade_pedidos_faturados,
            2
        )
    END AS ticket_medio_equipe
FROM (
    SELECT DISTINCT equipe
    FROM vw_desempenho_vendedores
) AS e
LEFT JOIN (
    SELECT
        equipe,
        COUNT(DISTINCT id_pedido) AS quantidade_pedidos_faturados,
        ROUND(SUM(valor_faturado), 2) AS faturamento_total
    FROM vw_vendas_detalhadas
    GROUP BY equipe
) AS v
    ON v.equipe = e.equipe
ORDER BY faturamento_total DESC;

-- ============================================================
-- QUESTÕES DE ANALISE TÉCNICA
-- ============================================================
-- pergunta 15: qual é a vantagem de modificar uma view em vez de alterar individualmente todos os relatórios que dependem dela?
-- resposta 15: a view centraliza a regra de negócio. ao alterar sua definição, os relatórios que continuam utilizando os mesmos campos podem aproveitar a nova estrutura sem que a lógica precise ser repetida em cada consulta. isso reduz a duplicação de código, inconsistências e o custo de manutenção.

-- pergunta 16: qual é a diferença entre consultar uma tabela original e consultar uma view?
-- resposta 16: uma tabela armazena fisicamente os registros do banco de dados. uma view tradicional é uma consulta sql salva que apresenta dados derivados de uma ou mais tabelas ou outras views como se fosse uma tabela.

-- pergunta 17: uma view tradicional armazena fisicamente os resultados de sua consulta? o que acontece quando os dados das tabelas de origem são modificados?
-- resposta 17: normalmente, não. a view armazena sua definição, e não uma cópia permanente dos resultados. ao consultá-la novamente, o mysql utiliza os dados atuais das tabelas de origem. portanto, alterações realizadas nessas tabelas são refletidas na view.

-- pergunta 18: o que pode acontecer com os relatórios se uma view utilizada por eles for excluída?
-- resposta 18: as consultas que dependem dessa view passam a falhar porque a fonte de dados referenciada deixa de existir. isso pode interromper relatórios, dashboards e outras views que dependam dessa estrutura.

-- pergunta 19: em quais situações o uso excessivo de views pode dificultar a manutenção ou prejudicar o desempenho?
-- resposta 19: isso pode ocorrer quando existem muitas views encadeadas, regras distribuídas em várias camadas, agregações repetidas, joins complexos ou filtros pouco seletivos. nesses casos, torna-se mais difícil compreender as dependências, realizar a manutenção e diagnosticar consultas lentas. por isso, é importante manter as views simples, bem nomeadas, documentadas e analisar os planos de execução quando necessário.

-- ============================================================
-- PARECER GERENCIAL
-- os relatórios permitem acompanhar o faturamento efetivo da techmarket sem considerar pedidos cancelados ou pendentes.
-- é possível comparar vendedores e equipes por receita, quantidade de pedidos, unidades vendidas e ticket médio.
-- a análise de produtos mostra quais itens e categorias concentram maior receita e maior volume comercializado.
-- os descontos são considerados no cálculo do faturamento e também podem ser avaliados por vendedor.
-- o resumo de clientes permite identificar clientes vip, clientes regulares e clientes cadastrados que ainda não realizaram compras.
-- a análise por estado ajuda a comparar o faturamento, a quantidade de clientes e a média de receita por consumidor.
-- em conjunto, as views formam uma camada reutilizável de informações para relatórios e futuros dashboards gerenciais.