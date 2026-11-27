-- =====================================================================
-- Arquivo 03: exemplos de SELECT, UPDATE, DELETE e testes de restrições
-- =====================================================================

-- ---------------------------------------------------------------------
-- SELECT
-- ---------------------------------------------------------------------

-- 1) Solicitações com o nome do cliente, total de itens, peso total e situação
SELECT s.num_solicitacao, c.razao_social, s.data_solicitacao, s.situacao,
       COUNT(i.num_item)  AS qtd_itens,
       SUM(i.peso_kg)     AS peso_total_kg
  FROM solicitacao s
  JOIN cliente c         ON c.cod_cliente = s.cod_cliente
  LEFT JOIN item_carga i ON i.num_solicitacao = s.num_solicitacao
 GROUP BY s.num_solicitacao, c.razao_social, s.data_solicitacao, s.situacao
 ORDER BY s.num_solicitacao;

-- 2) Viagens com veículo, motorista e solicitações transportadas (associativa)
SELECT v.cod_viagem, v.local_origem, v.local_destino, v.data_hora_saida,
       ve.placa, ve.modelo, m.nome AS motorista,
       vs.num_solicitacao, vs.data_carregamento, vs.valor_frete, vs.previsao_entrega
  FROM viagem v
  JOIN veiculo ve               ON ve.placa = v.placa
  JOIN motorista m              ON m.id_motorista = v.id_motorista
  LEFT JOIN viagem_solicitacao vs ON vs.cod_viagem = v.cod_viagem
 ORDER BY v.cod_viagem, vs.num_solicitacao;

-- 3) Faturamento de frete por cliente
SELECT c.razao_social, SUM(vs.valor_frete) AS total_frete
  FROM cliente c
  JOIN solicitacao s         ON s.cod_cliente = c.cod_cliente
  JOIN viagem_solicitacao vs ON vs.num_solicitacao = s.num_solicitacao
 GROUP BY c.razao_social
 ORDER BY total_frete DESC;

-- 4) Ocorrências por viagem
SELECT o.cod_viagem, o.num_ocorrencia, o.data_hora, o.descricao, o.local_ocorrencia
  FROM ocorrencia o
 ORDER BY o.cod_viagem, o.num_ocorrencia;

-- 5) Peso carregado por viagem x capacidade do veículo
SELECT v.cod_viagem, ve.placa, ve.capacidade_max_kg,
       COALESCE(SUM(i.peso_kg), 0) AS peso_solicitacoes_kg
  FROM viagem v
  JOIN veiculo ve                 ON ve.placa = v.placa
  LEFT JOIN viagem_solicitacao vs ON vs.cod_viagem = v.cod_viagem
  LEFT JOIN item_carga i          ON i.num_solicitacao = vs.num_solicitacao
 GROUP BY v.cod_viagem, ve.placa, ve.capacidade_max_kg
 ORDER BY v.cod_viagem;

-- ---------------------------------------------------------------------
-- UPDATE
-- ---------------------------------------------------------------------
UPDATE solicitacao SET situacao = 'EM_TRANSITO' WHERE num_solicitacao = 5;
UPDATE cliente     SET telefone = '(11) 3456-0000' WHERE cod_cliente = 1;
UPDATE viagem_solicitacao SET valor_frete = 2750.00
 WHERE cod_viagem = 4 AND num_solicitacao = 4;

-- ---------------------------------------------------------------------
-- DELETE
-- ---------------------------------------------------------------------
-- Remove uma ocorrência específica (chave composta)
DELETE FROM ocorrencia WHERE cod_viagem = 1 AND num_ocorrencia = 2;
-- Remove a solicitação cancelada: os itens (entidade fraca) saem junto (ON DELETE CASCADE)
DELETE FROM solicitacao WHERE num_solicitacao = 6;
SELECT * FROM item_carga WHERE num_solicitacao = 6;   -- retorna 0 linhas

-- ---------------------------------------------------------------------
-- TESTES DE RESTRIÇÃO (cada comando abaixo DEVE falhar)
-- ---------------------------------------------------------------------
-- Domínio de situação
-- UPDATE solicitacao SET situacao = 'PENDENTE' WHERE num_solicitacao = 1;
--   -> viola ck_solicitacao_situacao
-- CNPJ duplicado
-- INSERT INTO cliente (razao_social, cnpj, telefone, logradouro, numero, bairro, cidade, uf, cep)
-- VALUES ('Teste', '11222333000181', '0', 'Rua A', '1', 'B', 'C', 'SP', '01000000');
--   -> viola uk_cliente_cnpj
-- Item de carga sem solicitação (entidade fraca)
-- INSERT INTO item_carga VALUES (999, 1, 'Caixa', 10, 1);
--   -> viola fk_item_carga_solicitacao
-- Mesmo número de item repetido na mesma solicitação (PK composta)
-- INSERT INTO item_carga VALUES (1, 1, 'Caixa', 10, 1);
--   -> viola pk_item_carga
-- Categoria de CNH inválida
-- INSERT INTO motorista (nome, cpf, num_cnh, categoria_cnh) VALUES ('X', '99999999999', '99999999999', 'Z');
--   -> viola ck_motorista_categoria
-- Excluir cliente que possui solicitações
-- DELETE FROM cliente WHERE cod_cliente = 1;
--   -> viola fk_solicitacao_cliente (ON DELETE RESTRICT)
