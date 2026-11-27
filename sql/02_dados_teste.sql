-- =====================================================================
-- Arquivo 02: dados para testes (todos os dados são fictícios)
-- Executar logo após 01_schema.sql (os códigos gerados começam em 1)
-- =====================================================================

-- CLIENTES (cod_cliente 1..5)
INSERT INTO cliente (razao_social, cnpj, telefone, logradouro, numero, complemento, bairro, cidade, uf, cep) VALUES
('Alfa Distribuidora de Alimentos Ltda', '11222333000181', '(11) 3456-7890', 'Av. Paulista',            '1500', 'Conj. 42', 'Bela Vista',   'São Paulo',      'SP', '01310200'),
('Beta Móveis e Decoração S.A.',         '22333444000192', '(41) 3222-1100', 'Rua XV de Novembro',      '820',  NULL,       'Centro',       'Curitiba',       'PR', '80020310'),
('Gama Eletrônicos Comércio Ltda',       '33444555000103', '(31) 3555-2020', 'Av. Afonso Pena',         '3000', 'Sala 10',  'Funcionários', 'Belo Horizonte', 'MG', '30130009'),
('Delta Têxtil Indústria Ltda',          '44555666000114', '(47) 3333-4040', 'Rua das Indústrias',      '250',  NULL,       'Itoupava',     'Blumenau',       'SC', '89066000'),
('Ômega Farmacêutica Ltda',              '55666777000125', '(21) 2666-8080', 'Av. Brasil',              '9000', 'Galpão 3', 'Penha',        'Rio de Janeiro', 'RJ', '21030001');

-- MOTORISTAS (id_motorista 1..4)
INSERT INTO motorista (nome, cpf, num_cnh, categoria_cnh) VALUES
('Carlos Eduardo Souza',   '12345678901', '01234567890', 'E'),
('Mariana Alves Pereira',  '23456789012', '12345678901', 'D'),
('João Batista Ferreira',  '34567890123', '23456789012', 'AE'),
('Ana Paula Rodrigues',    '45678901234', '34567890123', 'C');

-- VEÍCULOS
INSERT INTO veiculo (placa, num_frota, marca, modelo, ano_fabricacao, capacidade_max_kg) VALUES
('ABC1D23', 'FR-001', 'Volvo',          'FH 540',       2022, 30000.00),
('BRA2E19', 'FR-002', 'Scania',         'R 450',        2021, 27000.00),
('QWE4567', 'FR-003', 'Mercedes-Benz',  'Atego 2430',   2019, 14000.00),
('RTY8F90', 'FR-004', 'Volkswagen',     'Delivery 11.180', 2023, 7000.00);

-- SOLICITAÇÕES (num_solicitacao 1..6)
INSERT INTO solicitacao (data_solicitacao, situacao,
    coleta_logradouro, coleta_numero, coleta_bairro, coleta_cidade, coleta_uf, coleta_cep,
    entrega_logradouro, entrega_numero, entrega_bairro, entrega_cidade, entrega_uf, entrega_cep,
    cod_cliente) VALUES
('2026-10-01', 'ENTREGUE',    'Av. Paulista', '1500', 'Bela Vista', 'São Paulo', 'SP', '01310200',
                              'Rua XV de Novembro', '820', 'Centro', 'Curitiba', 'PR', '80020310', 1),
('2026-10-05', 'ENTREGUE',    'Rua XV de Novembro', '820', 'Centro', 'Curitiba', 'PR', '80020310',
                              'Rua das Flores', '45', 'Centro', 'Joinville', 'SC', '89201000', 2),
('2026-10-20', 'EM_TRANSITO', 'Av. Afonso Pena', '3000', 'Funcionários', 'Belo Horizonte', 'MG', '30130009',
                              'Av. Paulista', '2000', 'Bela Vista', 'São Paulo', 'SP', '01310300', 3),
('2026-10-22', 'EM_TRANSITO', 'Rua das Indústrias', '250', 'Itoupava', 'Blumenau', 'SC', '89066000',
                              'Av. Afonso Pena', '1200', 'Centro', 'Belo Horizonte', 'MG', '30130001', 4),
('2026-11-02', 'ABERTA',      'Av. Brasil', '9000', 'Penha', 'Rio de Janeiro', 'RJ', '21030001',
                              'Av. Paulista', '1000', 'Bela Vista', 'São Paulo', 'SP', '01310100', 5),
('2026-11-03', 'CANCELADA',   'Av. Paulista', '1500', 'Bela Vista', 'São Paulo', 'SP', '01310200',
                              'Av. Brasil', '500', 'Centro', 'Rio de Janeiro', 'RJ', '20071001', 1);

-- ITENS DE CARGA (entidade fraca: número sequencial dentro de cada solicitação)
INSERT INTO item_carga (num_solicitacao, num_item, descricao_mercadoria, peso_kg, qtd_volumes) VALUES
(1, 1, 'Paletes de arroz 5 kg',              4800.00, 8),
(1, 2, 'Caixas de óleo de soja',             1200.00, 60),
(2, 1, 'Sofás 3 lugares embalados',           900.00, 10),
(2, 2, 'Mesas de jantar desmontadas',         650.00, 13),
(3, 1, 'Caixas de notebooks',                 350.00, 70),
(3, 2, 'Monitores 27 polegadas',              480.00, 60),
(3, 3, 'Volumes de cabos e acessórios',       120.00, 15),
(4, 1, 'Fardos de tecido de algodão',        5200.00, 52),
(5, 1, 'Caixas de medicamentos termolábeis',  300.00, 40),
(6, 1, 'Paletes de feijão 1 kg',             3000.00, 5);

-- VIAGENS (cod_viagem 1..4)
INSERT INTO viagem (data_hora_saida, previsao_chegada, local_origem, local_destino, placa, id_motorista) VALUES
('2026-10-03 06:00', '2026-10-03 14:00', 'São Paulo/SP',      'Curitiba/PR',       'ABC1D23', 1),
('2026-10-06 08:00', '2026-10-06 11:30', 'Curitiba/PR',       'Joinville/SC',      'QWE4567', 2),
('2026-10-23 05:00', '2026-10-24 18:00', 'Blumenau/SC',       'São Paulo/SP',      'BRA2E19', 3),
('2026-10-25 07:00', '2026-10-25 17:00', 'São Paulo/SP',      'Belo Horizonte/MG', 'BRA2E19', 3);

-- VIAGEM x SOLICITAÇÃO (entidade associativa)
-- Viagem 3 leva cargas de duas solicitações (3 e 4) e a solicitação 4
-- é atendida por duas viagens (3 e 4) — exemplos do N:N.
INSERT INTO viagem_solicitacao (cod_viagem, num_solicitacao, data_carregamento, valor_frete, previsao_entrega) VALUES
(1, 1, '2026-10-03', 4500.00, '2026-10-03'),
(2, 2, '2026-10-06', 1800.00, '2026-10-06'),
(3, 4, '2026-10-23', 3900.00, '2026-10-25'),
(3, 3, '2026-10-24', 2100.00, '2026-10-25'),
(4, 4, '2026-10-25', 2600.00, '2026-10-25');

-- OCORRÊNCIAS (entidade fraca: número sequencial dentro de cada viagem)
INSERT INTO ocorrencia (cod_viagem, num_ocorrencia, data_hora, descricao, local_ocorrencia) VALUES
(1, 1, '2026-10-03 09:15', 'Fiscalização da ANTT — documentação conferida',  'BR-116, km 520 — Registro/SP'),
(1, 2, '2026-10-03 11:40', 'Parada não programada por chuva forte',          'BR-116, km 60 — Campina Grande do Sul/PR'),
(3, 1, '2026-10-23 13:20', 'Pneu furado — troca realizada em 40 minutos',    'BR-101, km 200 — Itajaí/SC'),
(4, 1, '2026-10-25 12:00', 'Congestionamento por acidente na pista',         'BR-381, km 480 — Betim/MG');
