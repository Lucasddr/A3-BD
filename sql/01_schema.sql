-- =====================================================================
-- Sistema de Gestão de Transporte de Cargas — Modelo Físico
-- SGBD: PostgreSQL (testado na versão 18)
-- Arquivo 01: criação das tabelas e restrições
-- =====================================================================

DROP TABLE IF EXISTS ocorrencia         CASCADE;
DROP TABLE IF EXISTS viagem_solicitacao CASCADE;
DROP TABLE IF EXISTS viagem             CASCADE;
DROP TABLE IF EXISTS item_carga         CASCADE;
DROP TABLE IF EXISTS solicitacao        CASCADE;
DROP TABLE IF EXISTS veiculo            CASCADE;
DROP TABLE IF EXISTS motorista          CASCADE;
DROP TABLE IF EXISTS cliente            CASCADE;

-- ---------------------------------------------------------------------
-- CLIENTE (entidade forte)
-- ---------------------------------------------------------------------
CREATE TABLE cliente (
    cod_cliente     INTEGER      GENERATED ALWAYS AS IDENTITY,
    razao_social    VARCHAR(150) NOT NULL,
    cnpj            CHAR(14)     NOT NULL,
    telefone        VARCHAR(20)  NOT NULL,
    logradouro      VARCHAR(150) NOT NULL,
    numero          VARCHAR(10)  NOT NULL,
    complemento     VARCHAR(60),
    bairro          VARCHAR(80)  NOT NULL,
    cidade          VARCHAR(80)  NOT NULL,
    uf              CHAR(2)      NOT NULL,
    cep             CHAR(8)      NOT NULL,
    CONSTRAINT pk_cliente       PRIMARY KEY (cod_cliente),
    CONSTRAINT uk_cliente_cnpj  UNIQUE (cnpj),
    CONSTRAINT ck_cliente_cnpj  CHECK (cnpj ~ '^[0-9]{14}$'),
    CONSTRAINT ck_cliente_uf    CHECK (uf ~ '^[A-Z]{2}$'),
    CONSTRAINT ck_cliente_cep   CHECK (cep ~ '^[0-9]{8}$')
);

-- ---------------------------------------------------------------------
-- MOTORISTA (entidade forte)
-- ---------------------------------------------------------------------
CREATE TABLE motorista (
    id_motorista    INTEGER      GENERATED ALWAYS AS IDENTITY,
    nome            VARCHAR(120) NOT NULL,
    cpf             CHAR(11)     NOT NULL,
    num_cnh         CHAR(11)     NOT NULL,
    categoria_cnh   VARCHAR(2)   NOT NULL,
    CONSTRAINT pk_motorista           PRIMARY KEY (id_motorista),
    CONSTRAINT uk_motorista_cpf       UNIQUE (cpf),
    CONSTRAINT uk_motorista_cnh       UNIQUE (num_cnh),
    CONSTRAINT ck_motorista_cpf       CHECK (cpf ~ '^[0-9]{11}$'),
    CONSTRAINT ck_motorista_cnh       CHECK (num_cnh ~ '^[0-9]{11}$'),
    CONSTRAINT ck_motorista_categoria CHECK (categoria_cnh IN ('A','B','C','D','E','AB','AC','AD','AE'))
);

-- ---------------------------------------------------------------------
-- VEICULO (entidade forte — PK natural: placa)
-- ---------------------------------------------------------------------
CREATE TABLE veiculo (
    placa              CHAR(7)       NOT NULL,
    num_frota          VARCHAR(10)   NOT NULL,
    marca              VARCHAR(50)   NOT NULL,
    modelo             VARCHAR(60)   NOT NULL,
    ano_fabricacao     SMALLINT      NOT NULL,
    capacidade_max_kg  NUMERIC(10,2) NOT NULL,
    CONSTRAINT pk_veiculo            PRIMARY KEY (placa),
    CONSTRAINT uk_veiculo_frota      UNIQUE (num_frota),
    -- aceita placa antiga (ABC1234) e Mercosul (ABC1D23)
    CONSTRAINT ck_veiculo_placa      CHECK (placa ~ '^[A-Z]{3}[0-9][A-Z0-9][0-9]{2}$'),
    CONSTRAINT ck_veiculo_ano        CHECK (ano_fabricacao BETWEEN 1950 AND 2100),
    CONSTRAINT ck_veiculo_capacidade CHECK (capacidade_max_kg > 0)
);

-- ---------------------------------------------------------------------
-- SOLICITACAO (entidade forte) — R1: pertence a 1 cliente
-- ---------------------------------------------------------------------
CREATE TABLE solicitacao (
    num_solicitacao    INTEGER      GENERATED ALWAYS AS IDENTITY,
    data_solicitacao   DATE         NOT NULL DEFAULT CURRENT_DATE,
    situacao           VARCHAR(11)  NOT NULL DEFAULT 'ABERTA',
    coleta_logradouro  VARCHAR(150) NOT NULL,
    coleta_numero      VARCHAR(10)  NOT NULL,
    coleta_bairro      VARCHAR(80)  NOT NULL,
    coleta_cidade      VARCHAR(80)  NOT NULL,
    coleta_uf          CHAR(2)      NOT NULL,
    coleta_cep         CHAR(8)      NOT NULL,
    entrega_logradouro VARCHAR(150) NOT NULL,
    entrega_numero     VARCHAR(10)  NOT NULL,
    entrega_bairro     VARCHAR(80)  NOT NULL,
    entrega_cidade     VARCHAR(80)  NOT NULL,
    entrega_uf         CHAR(2)      NOT NULL,
    entrega_cep        CHAR(8)      NOT NULL,
    cod_cliente        INTEGER      NOT NULL,
    CONSTRAINT pk_solicitacao          PRIMARY KEY (num_solicitacao),
    CONSTRAINT fk_solicitacao_cliente  FOREIGN KEY (cod_cliente)
        REFERENCES cliente (cod_cliente) ON UPDATE CASCADE ON DELETE RESTRICT,
    -- DOMÍNIO DE ATRIBUTO exigido pelo cenário
    CONSTRAINT ck_solicitacao_situacao CHECK (situacao IN ('ABERTA','EM_TRANSITO','ENTREGUE','CANCELADA')),
    CONSTRAINT ck_solicitacao_coleta_uf   CHECK (coleta_uf  ~ '^[A-Z]{2}$'),
    CONSTRAINT ck_solicitacao_entrega_uf  CHECK (entrega_uf ~ '^[A-Z]{2}$'),
    CONSTRAINT ck_solicitacao_coleta_cep  CHECK (coleta_cep  ~ '^[0-9]{8}$'),
    CONSTRAINT ck_solicitacao_entrega_cep CHECK (entrega_cep ~ '^[0-9]{8}$')
);

-- ---------------------------------------------------------------------
-- ITEM_CARGA (ENTIDADE FRACA de SOLICITACAO) — R2
-- PK composta: num_solicitacao (FK) + num_item (chave parcial)
-- ---------------------------------------------------------------------
CREATE TABLE item_carga (
    num_solicitacao      INTEGER      NOT NULL,
    num_item             SMALLINT     NOT NULL,
    descricao_mercadoria VARCHAR(200) NOT NULL,
    peso_kg              NUMERIC(10,2) NOT NULL,
    qtd_volumes          INTEGER      NOT NULL,
    CONSTRAINT pk_item_carga             PRIMARY KEY (num_solicitacao, num_item),
    CONSTRAINT fk_item_carga_solicitacao FOREIGN KEY (num_solicitacao)
        REFERENCES solicitacao (num_solicitacao) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_item_carga_num_item    CHECK (num_item > 0),
    CONSTRAINT ck_item_carga_peso        CHECK (peso_kg > 0),
    CONSTRAINT ck_item_carga_volumes     CHECK (qtd_volumes > 0)
);

-- ---------------------------------------------------------------------
-- VIAGEM (entidade forte) — R4: 1 veículo; R5: 1 motorista responsável
-- ---------------------------------------------------------------------
CREATE TABLE viagem (
    cod_viagem        INTEGER      GENERATED ALWAYS AS IDENTITY,
    data_hora_saida   TIMESTAMP    NOT NULL,
    previsao_chegada  TIMESTAMP    NOT NULL,
    local_origem      VARCHAR(120) NOT NULL,
    local_destino     VARCHAR(120) NOT NULL,
    placa             CHAR(7)      NOT NULL,
    id_motorista      INTEGER      NOT NULL,
    CONSTRAINT pk_viagem           PRIMARY KEY (cod_viagem),
    CONSTRAINT fk_viagem_veiculo   FOREIGN KEY (placa)
        REFERENCES veiculo (placa) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_viagem_motorista FOREIGN KEY (id_motorista)
        REFERENCES motorista (id_motorista) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_viagem_datas     CHECK (previsao_chegada > data_hora_saida)
);

-- ---------------------------------------------------------------------
-- VIAGEM_SOLICITACAO (ENTIDADE ASSOCIATIVA do N:N R3)
-- PK composta: cod_viagem + num_solicitacao
-- ---------------------------------------------------------------------
CREATE TABLE viagem_solicitacao (
    cod_viagem        INTEGER       NOT NULL,
    num_solicitacao   INTEGER       NOT NULL,
    data_carregamento DATE          NOT NULL,
    valor_frete       NUMERIC(12,2) NOT NULL,
    previsao_entrega  DATE          NOT NULL,
    CONSTRAINT pk_viagem_solicitacao PRIMARY KEY (cod_viagem, num_solicitacao),
    CONSTRAINT fk_vs_viagem          FOREIGN KEY (cod_viagem)
        REFERENCES viagem (cod_viagem) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_vs_solicitacao     FOREIGN KEY (num_solicitacao)
        REFERENCES solicitacao (num_solicitacao) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_vs_valor_frete     CHECK (valor_frete >= 0),
    CONSTRAINT ck_vs_datas           CHECK (previsao_entrega >= data_carregamento)
);

-- ---------------------------------------------------------------------
-- OCORRENCIA (ENTIDADE FRACA de VIAGEM) — R6
-- PK composta: cod_viagem (FK) + num_ocorrencia (chave parcial)
-- ---------------------------------------------------------------------
CREATE TABLE ocorrencia (
    cod_viagem       INTEGER      NOT NULL,
    num_ocorrencia   SMALLINT     NOT NULL,
    data_hora        TIMESTAMP    NOT NULL,
    descricao        VARCHAR(300) NOT NULL,
    local_ocorrencia VARCHAR(150) NOT NULL,
    CONSTRAINT pk_ocorrencia        PRIMARY KEY (cod_viagem, num_ocorrencia),
    CONSTRAINT fk_ocorrencia_viagem FOREIGN KEY (cod_viagem)
        REFERENCES viagem (cod_viagem) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_ocorrencia_num    CHECK (num_ocorrencia > 0)
);

-- Índices para as FKs mais consultadas
CREATE INDEX ix_solicitacao_cliente ON solicitacao (cod_cliente);
CREATE INDEX ix_viagem_placa        ON viagem (placa);
CREATE INDEX ix_viagem_motorista    ON viagem (id_motorista);
CREATE INDEX ix_vs_solicitacao      ON viagem_solicitacao (num_solicitacao);
