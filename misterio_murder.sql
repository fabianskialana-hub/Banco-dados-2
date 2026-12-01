-- ============================================================
-- BANCO DE DADOS II - SQL MURDER MYSTERY
-- Investigacao do assassinato em SQL City - 15/01/2018
-- Banco: SQLite | https://mystery.knightlab.com/
-- ============================================================
-- Execute uma consulta por vez no editor do jogo, na ordem abaixo.
-- O esquema foi conferido no repositorio oficial dos criadores.
-- Os resultados indicados como esperados ainda precisam ser
-- confirmados no jogo: nao foi possivel acessar o banco original
-- neste ambiente. Nao foi consultada uma solucao pronta na internet.

-- ============================================================
-- PARTE 1 - INVESTIGACAO E PARTE 2 - EVIDENCIAS
-- ============================================================

-- 1. Conhecer as tabelas do banco.
-- Objetivo: identificar onde estao os relatorios, pessoas,
-- depoimentos e registros de atividades.
SELECT name, sql
FROM sqlite_master
WHERE type = 'table'
ORDER BY name;

-- 2. Recuperar o relatorio policial do assassinato.
-- Resultado esperado: duas testemunhas. Uma mora na ultima casa
-- da Northwestern Dr; a outra se chama Annabel e mora na Franklin Ave.
-- Conferir os nomes das ruas no relatorio antes de continuar.
SELECT *
FROM crime_scene_report
WHERE date = 20180115
  AND city = 'SQL City'
  AND type = 'murder';

-- 3. Localizar a primeira testemunha.
-- A ultima casa corresponde ao maior numero de endereco na rua.
-- Resultado esperado: Morty Schapiro (ID 14887).
SELECT id, name, address_number, address_street_name
FROM person
WHERE address_street_name = 'Northwestern Dr'
ORDER BY address_number DESC
LIMIT 1;

-- 4. Localizar a segunda testemunha.
-- LIKE permite procurar pessoas cujo nome comeca com Annabel.
-- Resultado esperado: Annabel Miller (ID 16371).
SELECT id, name, address_number, address_street_name
FROM person
WHERE name LIKE 'Annabel%'
  AND address_street_name = 'Franklin Ave';

-- 5. Consultar os depoimentos das duas testemunhas.
-- INNER JOIN relaciona a pessoa ao seu depoimento pelo ID.
-- Pistas esperadas de Morty: bolsa da academia Get Fit Now,
-- numero de associado iniciado por 48Z, plano gold e placa com H42W.
-- Pista esperada de Annabel: viu o assassino na academia em 09/01/2018.
-- A subconsulta encontra a primeira testemunha sem fixar seu ID.
SELECT p.id, p.name, i.transcript
FROM person AS p
INNER JOIN interview AS i ON i.person_id = p.id
WHERE p.id = (
    SELECT id
    FROM person
    WHERE address_street_name = 'Northwestern Dr'
    ORDER BY address_number DESC
    LIMIT 1
)
OR (p.name LIKE 'Annabel%' AND p.address_street_name = 'Franklin Ave');

-- 6. Buscar os associados da academia que correspondem a primeira pista.
-- Resultado esperado: Joe Germuska e Jeremy Bowers.
-- O prefixo do numero de associado e o plano restringem os suspeitos.
SELECT id, person_id, name, membership_status
FROM get_fit_now_member
WHERE id LIKE '48Z%'
  AND membership_status = 'gold';

-- 7. Conferir quem esteve na academia em 09/01/2018.
-- Relaciona o numero de associado aos registros de entrada.
-- Resultado esperado: os dois suspeitos possuem check-in nessa data.
SELECT m.person_id, m.name, m.id AS membership_id,
       m.membership_status, c.check_in_date,
       c.check_in_time, c.check_out_time
FROM get_fit_now_member AS m
INNER JOIN get_fit_now_check_in AS c ON c.membership_id = m.id
WHERE m.id LIKE '48Z%'
  AND m.membership_status = 'gold'
  AND c.check_in_date = 20180109;

-- 8. Cruzar os suspeitos com suas habilitacoes e placas.
-- LEFT JOIN preserva suspeitos mesmo que nao tenham habilitacao.
-- Permite comparar a placa de cada suspeito com a pista H42W.
-- Resultado esperado: a placa de Jeremy Bowers corresponde a pista.
SELECT DISTINCT p.id, p.name, d.plate_number
FROM get_fit_now_member AS m
INNER JOIN get_fit_now_check_in AS c ON c.membership_id = m.id
INNER JOIN person AS p ON p.id = m.person_id
LEFT JOIN drivers_license AS d ON d.id = p.license_id
WHERE m.id LIKE '48Z%'
  AND m.membership_status = 'gold'
  AND c.check_in_date = 20180109;

-- 9. Identificar o suspeito que atende simultaneamente a todas as pistas.
-- Resultado esperado: Jeremy Bowers (ID 67318), associado 48Z55,
-- plano gold, check-in em 09/01/2018 e placa 0H42W2.
-- DISTINCT evita repeticao caso existam varios check-ins na mesma data.
SELECT DISTINCT p.id, p.name, m.id AS membership_id,
       m.membership_status, c.check_in_date, d.plate_number
FROM person AS p
INNER JOIN get_fit_now_member AS m ON m.person_id = p.id
INNER JOIN get_fit_now_check_in AS c ON c.membership_id = m.id
INNER JOIN drivers_license AS d ON d.id = p.license_id
WHERE m.id LIKE '48Z%'
  AND m.membership_status = 'gold'
  AND c.check_in_date = 20180109
  AND d.plate_number LIKE '%H42W%';

-- 10. Ler o depoimento do suspeito identificado.
-- Resultado esperado: Jeremy afirma ter sido contratado por uma mulher.
-- Esta evidencia reforca a identificacao e abre o misterio adicional.
SELECT p.name, i.transcript
FROM person AS p
INNER JOIN interview AS i ON i.person_id = p.id
WHERE p.id IN (
    SELECT p2.id
    FROM person AS p2
    INNER JOIN get_fit_now_member AS m ON m.person_id = p2.id
    INNER JOIN get_fit_now_check_in AS c ON c.membership_id = m.id
    INNER JOIN drivers_license AS d ON d.id = p2.license_id
    WHERE m.id LIKE '48Z%'
      AND m.membership_status = 'gold'
      AND c.check_in_date = 20180109
      AND d.plate_number LIKE '%H42W%'
);

-- 11. Confirmar o assassino no mecanismo oficial do jogo.
-- Executar no editor de verificacao somente depois de conferir a etapa 9.
-- O jogo deve retornar uma mensagem de acerto e convidar a investigar
-- quem contratou o assassino. A verificacao ainda nao foi realizada aqui.
INSERT INTO solution VALUES (1, 'Jeremy Bowers');
SELECT value FROM solution;

-- ============================================================
-- MISTERIO ADICIONAL (OPCIONAL) - IDENTIFICAR A MANDANTE
-- ============================================================
-- 12. Investigar as caracteristicas da mulher descrita por Jeremy.
-- Pistas esperadas: mulher ruiva, entre 65 e 67 polegadas de altura,
-- que dirige um Tesla Model S.
SELECT p.id, p.name, d.gender, d.hair_color, d.height,
       d.car_make, d.car_model
FROM person AS p
INNER JOIN drivers_license AS d ON d.id = p.license_id
WHERE d.gender = 'female'
  AND d.hair_color = 'red'
  AND d.height BETWEEN 65 AND 67
  AND d.car_make = 'Tesla'
  AND d.car_model = 'Model S';

-- 13. Cruzar as caracteristicas com os eventos do Facebook.
-- O depoimento indica tres presencas no SQL Symphony Concert
-- em dezembro de 2017. GROUP BY agrupa os eventos por pessoa;
-- HAVING filtra as pessoas com exatamente tres registros.
-- Resultado esperado: Miranda Priestly.
SELECT p.id, p.name, COUNT(*) AS qtd_eventos
FROM person AS p
INNER JOIN drivers_license AS d ON d.id = p.license_id
INNER JOIN facebook_event_checkin AS f ON f.person_id = p.id
WHERE d.gender = 'female'
  AND d.hair_color = 'red'
  AND d.height BETWEEN 65 AND 67
  AND d.car_make = 'Tesla'
  AND d.car_model = 'Model S'
  AND f.event_name = 'SQL Symphony Concert'
  AND f.date BETWEEN 20171201 AND 20171231
GROUP BY p.id, p.name
HAVING COUNT(*) = 3;

-- 14. Confirmar a mandante no jogo, apos conferir a consulta anterior.
-- Execute separadamente da verificacao do assassino.
INSERT INTO solution VALUES (1, 'Miranda Priestly');
SELECT value FROM solution;

-- ============================================================
-- PARTE 3 - CONCLUSAO (RESULTADOS ESPERADOS, A CONFIRMAR NO JOGO)
-- ============================================================
-- 1. Quem foi o responsavel pelo assassinato?
-- Jeremy Bowers e o executor esperado. No misterio adicional,
-- Miranda Priestly e a mandante esperada.
--
-- 2. Quais foram as principais evidencias?
-- O relatorio policial permitiu localizar duas testemunhas.
-- Os depoimentos indicaram o prefixo 48Z, o plano gold da academia,
-- a presenca em 09/01/2018 e uma placa contendo H42W. O cruzamento
-- dessas pistas deve identificar Jeremy Bowers. Seu depoimento
-- acrescenta caracteristicas da mandante e suas idas ao concerto.
--
-- 3. Quais tabelas foram fundamentais?
-- crime_scene_report, person, interview, get_fit_now_member,
-- get_fit_now_check_in e drivers_license. Para o caso adicional,
-- facebook_event_checkin. A tabela solution verifica as respostas.
--
-- 4. Como os relacionamentos contribuiram para a investigacao?
-- person.id conecta pessoas a entrevistas e associados da academia.
-- get_fit_now_member.id conecta associados aos check-ins.
-- person.license_id conecta pessoas as habilitacoes.
-- facebook_event_checkin.person_id conecta pessoas aos eventos.
-- Esses relacionamentos permitem combinar pistas de tabelas
-- diferentes e reduzir o conjunto de suspeitos.
--
-- Antes de entregar: execute cada consulta no jogo e confirme os
-- resultados e as mensagens da tabela solution. Ajuste os comentarios
-- se algum resultado divergir. Nao houve execucao no banco original
-- durante a preparacao deste roteiro.
