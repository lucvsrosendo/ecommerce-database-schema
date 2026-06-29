-- =============================================================================
-- E-COMMERCE: DDL + DML + DQL
-- Banco: MySQL 8.0+
-- =============================================================================

DROP DATABASE IF EXISTS ecommerce;
CREATE DATABASE ecommerce
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE ecommerce;

-- =============================================================================
-- PARTE 1: DDL - Criação das Tabelas
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Cliente genérico (conta base: PF ou PJ)
-- -----------------------------------------------------------------------------
CREATE TABLE Cliente (
    id_cliente      INT AUTO_INCREMENT PRIMARY KEY,
    email           VARCHAR(150) NOT NULL UNIQUE,
    telefone        VARCHAR(20),
    data_cadastro   DATE NOT NULL DEFAULT (CURRENT_DATE),
    tipo_cliente    ENUM('PF', 'PJ') NOT NULL,
    CONSTRAINT chk_tipo_cliente CHECK (tipo_cliente IN ('PF', 'PJ'))
);

-- Pessoa Física (1:1 com Cliente quando tipo = PF)
CREATE TABLE Cliente_PF (
    id_cliente      INT PRIMARY KEY,
    cpf             CHAR(11) NOT NULL UNIQUE,
    nome_completo   VARCHAR(150) NOT NULL,
    data_nascimento DATE,
    CONSTRAINT fk_cliente_pf_cliente
        FOREIGN KEY (id_cliente) REFERENCES Cliente(id_cliente)
        ON DELETE CASCADE
);

-- Pessoa Jurídica (1:1 com Cliente quando tipo = PJ)
CREATE TABLE Cliente_PJ (
    id_cliente      INT PRIMARY KEY,
    cnpj            CHAR(14) NOT NULL UNIQUE,
    razao_social    VARCHAR(200) NOT NULL,
    nome_fantasia   VARCHAR(150),
    CONSTRAINT fk_cliente_pj_cliente
        FOREIGN KEY (id_cliente) REFERENCES Cliente(id_cliente)
        ON DELETE CASCADE
);

-- Formas de pagamento cadastradas pelo cliente (1:N)
CREATE TABLE Forma_Pagamento (
    id_forma_pagamento  INT AUTO_INCREMENT PRIMARY KEY,
    id_cliente          INT NOT NULL,
    tipo_pagamento      ENUM('CREDITO', 'DEBITO', 'PIX', 'BOLETO') NOT NULL,
    descricao           VARCHAR(100) NOT NULL,
    numero_referencia   VARCHAR(50),
    ativo               TINYINT(1) NOT NULL DEFAULT 1,
    CONSTRAINT fk_forma_pagamento_cliente
        FOREIGN KEY (id_cliente) REFERENCES Cliente(id_cliente)
        ON DELETE CASCADE
);

-- -----------------------------------------------------------------------------
-- Fornecedor e Terceiro Vendedor
-- -----------------------------------------------------------------------------
CREATE TABLE Fornecedor (
    id_fornecedor   INT AUTO_INCREMENT PRIMARY KEY,
    nome            VARCHAR(150) NOT NULL,
    cnpj            CHAR(14) NOT NULL UNIQUE,
    email           VARCHAR(150),
    telefone        VARCHAR(20)
);

CREATE TABLE Terceiro_Vendedor (
    id_vendedor     INT AUTO_INCREMENT PRIMARY KEY,
    nome            VARCHAR(150) NOT NULL,
    cnpj            CHAR(14) NOT NULL UNIQUE,
    email           VARCHAR(150),
    comissao_pct    DECIMAL(5, 2) NOT NULL DEFAULT 10.00,
    id_fornecedor   INT NULL,
    CONSTRAINT fk_vendedor_fornecedor
        FOREIGN KEY (id_fornecedor) REFERENCES Fornecedor(id_fornecedor)
        ON DELETE SET NULL
);

-- -----------------------------------------------------------------------------
-- Produto, Estoque e associações
-- -----------------------------------------------------------------------------
CREATE TABLE Produto (
    id_produto      INT AUTO_INCREMENT PRIMARY KEY,
    nome            VARCHAR(150) NOT NULL,
    descricao       TEXT,
    preco_venda     DECIMAL(10, 2) NOT NULL,
    id_vendedor     INT NULL,
    CONSTRAINT fk_produto_vendedor
        FOREIGN KEY (id_vendedor) REFERENCES Terceiro_Vendedor(id_vendedor)
        ON DELETE SET NULL,
    CONSTRAINT chk_preco_venda CHECK (preco_venda >= 0)
);

CREATE TABLE Estoque (
    id_estoque      INT AUTO_INCREMENT PRIMARY KEY,
    id_produto      INT NOT NULL UNIQUE,
    quantidade      INT NOT NULL DEFAULT 0,
    localizacao     VARCHAR(80),
    CONSTRAINT fk_estoque_produto
        FOREIGN KEY (id_produto) REFERENCES Produto(id_produto)
        ON DELETE CASCADE,
    CONSTRAINT chk_quantidade_estoque CHECK (quantidade >= 0)
);

CREATE TABLE Produto_Fornecedor (
    id_produto      INT NOT NULL,
    id_fornecedor   INT NOT NULL,
    preco_custo     DECIMAL(10, 2) NOT NULL,
    prazo_entrega_dias INT NOT NULL DEFAULT 7,
    PRIMARY KEY (id_produto, id_fornecedor),
    CONSTRAINT fk_pf_produto
        FOREIGN KEY (id_produto) REFERENCES Produto(id_produto)
        ON DELETE CASCADE,
    CONSTRAINT fk_pf_fornecedor
        FOREIGN KEY (id_fornecedor) REFERENCES Fornecedor(id_fornecedor)
        ON DELETE CASCADE,
    CONSTRAINT chk_preco_custo CHECK (preco_custo >= 0)
);

-- -----------------------------------------------------------------------------
-- Pedido, itens, pagamento e entrega
-- -----------------------------------------------------------------------------
CREATE TABLE Pedido (
    id_pedido       INT AUTO_INCREMENT PRIMARY KEY,
    id_cliente      INT NOT NULL,
    id_forma_pagamento INT NOT NULL,
    data_pedido     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status_pedido   ENUM('PENDENTE', 'PAGO', 'CANCELADO', 'ENTREGUE') NOT NULL DEFAULT 'PENDENTE',
    CONSTRAINT fk_pedido_cliente
        FOREIGN KEY (id_cliente) REFERENCES Cliente(id_cliente),
    CONSTRAINT fk_pedido_forma_pagamento
        FOREIGN KEY (id_forma_pagamento) REFERENCES Forma_Pagamento(id_forma_pagamento)
);

CREATE TABLE Produto_Pedido (
    id_pedido       INT NOT NULL,
    id_produto      INT NOT NULL,
    quantidade      INT NOT NULL,
    valor_unitario  DECIMAL(10, 2) NOT NULL,
    PRIMARY KEY (id_pedido, id_produto),
    CONSTRAINT fk_pp_pedido
        FOREIGN KEY (id_pedido) REFERENCES Pedido(id_pedido)
        ON DELETE CASCADE,
    CONSTRAINT fk_pp_produto
        FOREIGN KEY (id_produto) REFERENCES Produto(id_produto),
    CONSTRAINT chk_pp_quantidade CHECK (quantidade > 0),
    CONSTRAINT chk_pp_valor CHECK (valor_unitario >= 0)
);

CREATE TABLE Entrega (
    id_entrega      INT AUTO_INCREMENT PRIMARY KEY,
    id_pedido       INT NOT NULL UNIQUE,
    status_entrega  ENUM('PREPARANDO', 'ENVIADO', 'EM_TRANSITO', 'ENTREGUE', 'DEVOLVIDO') NOT NULL DEFAULT 'PREPARANDO',
    codigo_rastreio VARCHAR(50) NOT NULL UNIQUE,
    data_envio      DATE,
    data_entrega    DATE,
    CONSTRAINT fk_entrega_pedido
        FOREIGN KEY (id_pedido) REFERENCES Pedido(id_pedido)
        ON DELETE CASCADE
);

-- =============================================================================
-- PARTE 2: DML - Persistência de Dados Fictícios
-- =============================================================================

-- Clientes (3 PF + 2 PJ)
INSERT INTO Cliente (email, telefone, data_cadastro, tipo_cliente) VALUES
('ana.silva@email.com',   '(11) 98765-4321', '2024-01-15', 'PF'),
('bruno.costa@email.com', '(21) 97654-3210', '2024-02-20', 'PF'),
('carla.mendes@email.com','(31) 96543-2109', '2024-03-10', 'PF'),
('techstore@empresa.com', '(11) 4002-8922',  '2024-04-01', 'PJ'),
('modaexpress@loja.com',  '(48) 3333-4444',  '2024-05-12', 'PJ');

INSERT INTO Cliente_PF (id_cliente, cpf, nome_completo, data_nascimento) VALUES
(1, '12345678901', 'Ana Paula Silva',      '1990-05-20'),
(2, '23456789012', 'Bruno Henrique Costa', '1985-11-03'),
(3, '34567890123', 'Carla Mendes Souza',   '1998-07-14');

INSERT INTO Cliente_PJ (id_cliente, cnpj, razao_social, nome_fantasia) VALUES
(4, '11222333000181', 'Tech Store Comercio LTDA',    'TechStore'),
(5, '22333444000192', 'Moda Express Vestuario SA',   'Moda Express');

-- Formas de pagamento (múltiplas por cliente)
INSERT INTO Forma_Pagamento (id_cliente, tipo_pagamento, descricao, numero_referencia) VALUES
(1, 'PIX',     'PIX CPF Ana',           '12345678901'),
(1, 'CREDITO', 'Visa final 4321',       '****4321'),
(2, 'DEBITO',  'Conta Bradesco',        'AG1234-CC5678'),
(2, 'PIX',     'PIX Bruno',             '23456789012'),
(3, 'BOLETO',  'Boleto bancário',       NULL),
(3, 'CREDITO', 'Mastercard final 8765', '****8765'),
(4, 'PIX',     'PIX CNPJ TechStore',    '11222333000181'),
(4, 'BOLETO',  'Boleto corporativo',    NULL),
(5, 'CREDITO', 'Amex corporativo',      '****0011'),
(5, 'PIX',     'PIX Moda Express',      '22333444000192');

-- Fornecedores
INSERT INTO Fornecedor (nome, cnpj, email, telefone) VALUES
('Distribuidora Alpha',     '33444555000101', 'contato@alpha.com',     '(11) 3333-1111'),
('MegaSupply Importadora',  '44555666000102', 'vendas@megasupply.com', '(21) 3333-2222'),
('TechParts Componentes',   '55666777000103', 'tech@techparts.com',    '(11) 3333-3333'),
('Fashion Wholesale',       '66777888000104', 'moda@fashionwh.com',    '(48) 3333-4444'),
('LogiExpress Atacado',     '77888999000105', 'logi@express.com',      '(31) 3333-5555');

-- Terceiros vendedores (TechParts também é fornecedor — id_fornecedor = 3)
INSERT INTO Terceiro_Vendedor (nome, cnpj, email, comissao_pct, id_fornecedor) VALUES
('TechParts Marketplace',   '55666777000103', 'marketplace@techparts.com', 12.50, 3),
('GadgetHub Vendas',        '88999000000106', 'vendas@gadgethub.com',      15.00, NULL),
('Casa & Decor Online',     '99000000000107', 'contato@casadecor.com',     10.00, NULL);

-- Produtos (10 itens)
INSERT INTO Produto (nome, descricao, preco_venda, id_vendedor) VALUES
('Notebook Pro 15',       'Notebook 16GB RAM, SSD 512GB',        4599.90, 1),
('Mouse Gamer RGB',       'Mouse óptico 16000 DPI',                 189.90, 1),
('Teclado Mecânico',      'Switch blue, retroiluminação RGB',     349.90, 1),
('Monitor 27 4K',         'IPS, 144Hz, HDR10',                   2199.00, 2),
('Webcam Full HD',        '1080p 60fps com microfone',            279.90, 2),
('Headset Wireless',      'Bluetooth 5.0, cancelamento ruído',      499.90, 2),
('Cadeira Ergonômica',    'Apoio lombar ajustável',              1299.00, 3),
('Luminária LED Mesa',    'Regulagem de intensidade',             159.90, 3),
('Tapete Antiderrapante', 'Base para mouse grande',                89.90, 3),
('Hub USB-C 7 Portas',    'USB 3.0 + HDMI',                       229.90, 1);

-- Estoque
INSERT INTO Estoque (id_produto, quantidade, localizacao) VALUES
(1,  25, 'Corredor A - Prateleira 1'),
(2,  150,'Corredor A - Prateleira 2'),
(3,  80, 'Corredor A - Prateleira 3'),
(4,  40, 'Corredor B - Prateleira 1'),
(5,  60, 'Corredor B - Prateleira 2'),
(6,  45, 'Corredor B - Prateleira 3'),
(7,  20, 'Corredor C - Prateleira 1'),
(8,  100,'Corredor C - Prateleira 2'),
(9,  200,'Corredor C - Prateleira 3'),
(10, 70, 'Corredor A - Prateleira 4');

-- Produto x Fornecedor
INSERT INTO Produto_Fornecedor (id_produto, id_fornecedor, preco_custo, prazo_entrega_dias) VALUES
(1,  1, 3200.00, 10),
(1,  3, 3150.00,  7),
(2,  3,  120.00,  5),
(3,  3,  220.00,  5),
(4,  1, 1600.00, 12),
(4,  2, 1550.00, 15),
(5,  2,  180.00,  8),
(6,  2,  320.00,  8),
(7,  5,  850.00, 20),
(8,  5,  100.00, 10),
(9,  4,   45.00,  7),
(10, 3,  150.00,  5);

-- Pedidos
INSERT INTO Pedido (id_cliente, id_forma_pagamento, data_pedido, status_pedido) VALUES
(1, 1, '2024-06-01 10:30:00', 'ENTREGUE'),
(1, 2, '2024-06-15 14:20:00', 'ENTREGUE'),
(2, 3, '2024-06-10 09:00:00', 'PAGO'),
(3, 5, '2024-07-02 16:45:00', 'ENTREGUE'),
(4, 7, '2024-07-10 11:00:00', 'PAGO'),
(4, 8, '2024-08-01 08:30:00', 'PENDENTE'),
(5, 9, '2024-08-05 13:15:00', 'ENTREGUE'),
(2, 4, '2024-08-20 17:00:00', 'CANCELADO'),
(1, 1, '2024-09-01 12:00:00', 'PAGO');

-- Itens dos pedidos
INSERT INTO Produto_Pedido (id_pedido, id_produto, quantidade, valor_unitario) VALUES
(1, 2, 1, 189.90),
(1, 3, 1, 349.90),
(2, 1, 1, 4599.90),
(3, 4, 1, 2199.00),
(3, 6, 2, 499.90),
(4, 7, 1, 1299.00),
(4, 8, 2, 159.90),
(5, 1, 2, 4499.00),
(5, 10, 3, 229.90),
(6, 5, 1, 279.90),
(7, 9, 5, 89.90),
(7, 2, 2, 189.90),
(8, 4, 1, 2199.00),
(9, 5, 1, 279.90),
(9, 10, 1, 229.90);

-- Entregas
INSERT INTO Entrega (id_pedido, status_entrega, codigo_rastreio, data_envio, data_entrega) VALUES
(1, 'ENTREGUE',    'BR123456789BR', '2024-06-02', '2024-06-08'),
(2, 'ENTREGUE',    'BR234567890BR', '2024-06-16', '2024-06-22'),
(3, 'EM_TRANSITO', 'BR345678901BR', '2024-06-11', NULL),
(4, 'ENTREGUE',    'BR456789012BR', '2024-07-03', '2024-07-10'),
(5, 'ENVIADO',     'BR567890123BR', '2024-07-11', NULL),
(7, 'ENTREGUE',    'BR678901234BR', '2024-08-06', '2024-08-12'),
(9, 'PREPARANDO',  'BR789012345BR', NULL,         NULL);

-- =============================================================================
-- PARTE 3: DQL - Consultas Complexas
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Q1: Quantos pedidos foram feitos por cada cliente?
--     Cláusulas obrigatórias: JOIN, GROUP BY, ORDER BY
-- -----------------------------------------------------------------------------
SELECT
    c.id_cliente,
    COALESCE(pf.nome_completo, pj.razao_social) AS nome_cliente,
    c.tipo_cliente,
    COUNT(p.id_pedido) AS total_pedidos
FROM Cliente c
    LEFT JOIN Cliente_PF pf ON pf.id_cliente = c.id_cliente
    LEFT JOIN Cliente_PJ pj ON pj.id_cliente = c.id_cliente
    LEFT JOIN Pedido p ON p.id_cliente = c.id_cliente
GROUP BY c.id_cliente, nome_cliente, c.tipo_cliente
ORDER BY total_pedidos DESC, nome_cliente;

-- -----------------------------------------------------------------------------
-- Q2: Algum vendedor também é fornecedor?
--     Cláusulas obrigatórias: JOIN ou subquery
-- -----------------------------------------------------------------------------
SELECT
    tv.id_vendedor,
    tv.nome AS nome_vendedor,
    tv.cnpj AS cnpj_vendedor,
    f.id_fornecedor,
    f.nome AS nome_fornecedor,
    f.cnpj AS cnpj_fornecedor
FROM Terceiro_Vendedor tv
    INNER JOIN Fornecedor f
        ON tv.id_fornecedor = f.id_fornecedor
        OR tv.cnpj = f.cnpj;

-- Alternativa com subquery:
-- SELECT * FROM Terceiro_Vendedor tv
-- WHERE tv.cnpj IN (SELECT cnpj FROM Fornecedor);

-- -----------------------------------------------------------------------------
-- Q3: Relação de produtos, fornecedores e estoques
--     Cláusulas obrigatórias: múltiplos JOINs
-- -----------------------------------------------------------------------------
SELECT
    pr.id_produto,
    pr.nome AS produto,
    pr.preco_venda,
    f.id_fornecedor,
    f.nome AS fornecedor,
    pf.preco_custo,
    pf.prazo_entrega_dias,
    e.quantidade AS qtd_estoque,
    e.localizacao
FROM Produto pr
    INNER JOIN Produto_Fornecedor pf ON pf.id_produto = pr.id_produto
    INNER JOIN Fornecedor f ON f.id_fornecedor = pf.id_fornecedor
    INNER JOIN Estoque e ON e.id_produto = pr.id_produto
ORDER BY pr.nome, f.nome;

-- -----------------------------------------------------------------------------
-- Q4: Relação de nomes dos fornecedores e nomes dos produtos
-- -----------------------------------------------------------------------------
SELECT
    f.nome AS fornecedor,
    pr.nome AS produto
FROM Fornecedor f
    INNER JOIN Produto_Fornecedor pf ON pf.id_fornecedor = f.id_fornecedor
    INNER JOIN Produto pr ON pr.id_produto = pf.id_produto
ORDER BY f.nome, pr.nome;

-- -----------------------------------------------------------------------------
-- Q5: Atributo derivado — valor total do pedido (quantidade * valor unitário)
-- -----------------------------------------------------------------------------
SELECT
    p.id_pedido,
    c.id_cliente,
    COALESCE(pf.nome_completo, pj.razao_social) AS nome_cliente,
    p.data_pedido,
    p.status_pedido,
    SUM(pp.quantidade * pp.valor_unitario) AS valor_total_pedido
FROM Pedido p
    INNER JOIN Cliente c ON c.id_cliente = p.id_cliente
    LEFT JOIN Cliente_PF pf ON pf.id_cliente = c.id_cliente
    LEFT JOIN Cliente_PJ pj ON pj.id_cliente = c.id_cliente
    INNER JOIN Produto_Pedido pp ON pp.id_pedido = p.id_pedido
GROUP BY p.id_pedido, c.id_cliente, nome_cliente, p.data_pedido, p.status_pedido
ORDER BY valor_total_pedido DESC;

-- -----------------------------------------------------------------------------
-- Q6: Filtro com WHERE — pedidos entregues com rastreio a partir de jul/2024
-- -----------------------------------------------------------------------------
SELECT
    p.id_pedido,
    COALESCE(pf.nome_completo, pj.razao_social) AS cliente,
    p.data_pedido,
    e.status_entrega,
    e.codigo_rastreio,
    e.data_entrega
FROM Pedido p
    INNER JOIN Cliente c ON c.id_cliente = p.id_cliente
    LEFT JOIN Cliente_PF pf ON pf.id_cliente = c.id_cliente
    LEFT JOIN Cliente_PJ pj ON pj.id_cliente = c.id_cliente
    INNER JOIN Entrega e ON e.id_pedido = p.id_pedido
WHERE e.status_entrega = 'ENTREGUE'
  AND p.data_pedido >= '2024-07-01 00:00:00'
ORDER BY p.data_pedido;

-- -----------------------------------------------------------------------------
-- Q7: Filtro com HAVING — clientes com mais de 2 pedidos
-- -----------------------------------------------------------------------------
SELECT
    c.id_cliente,
    COALESCE(pf.nome_completo, pj.razao_social) AS nome_cliente,
    COUNT(p.id_pedido) AS total_pedidos
FROM Cliente c
    LEFT JOIN Cliente_PF pf ON pf.id_cliente = c.id_cliente
    LEFT JOIN Cliente_PJ pj ON pj.id_cliente = c.id_cliente
    INNER JOIN Pedido p ON p.id_cliente = c.id_cliente
GROUP BY c.id_cliente, nome_cliente
HAVING COUNT(p.id_pedido) > 2
ORDER BY total_pedidos DESC;
