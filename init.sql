-- Beverage ordering system: schema + seed data
-- Compatible with MySQL 8.0+ / MariaDB 10.5+

CREATE DATABASE IF NOT EXISTS beverage_system
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;

USE beverage_system;

-- ---------------------------------------------------------------------------
-- Schema
-- ---------------------------------------------------------------------------

CREATE TABLE categories (
  id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(50)  NOT NULL,
  sort_order  INT          NOT NULL DEFAULT 0,
  is_active   TINYINT(1)   NOT NULL DEFAULT 1,
  created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_categories_name (name)
) ENGINE=InnoDB;

CREATE TABLE products (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  category_id   INT UNSIGNED NOT NULL,
  name          VARCHAR(100) NOT NULL,
  description   VARCHAR(255) NULL,
  base_price    DECIMAL(8, 2) NOT NULL,
  is_available  TINYINT(1)   NOT NULL DEFAULT 1,
  created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_products_category
    FOREIGN KEY (category_id) REFERENCES categories (id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  KEY idx_products_category (category_id)
) ENGINE=InnoDB;

CREATE TABLE option_groups (
  id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(50)  NOT NULL,
  is_required TINYINT(1)   NOT NULL DEFAULT 1,
  sort_order  INT          NOT NULL DEFAULT 0,
  UNIQUE KEY uk_option_groups_name (name)
) ENGINE=InnoDB;

CREATE TABLE option_values (
  id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  option_group_id INT UNSIGNED NOT NULL,
  label           VARCHAR(50)  NOT NULL,
  price_adjust    DECIMAL(8, 2) NOT NULL DEFAULT 0.00,
  sort_order      INT          NOT NULL DEFAULT 0,
  is_active       TINYINT(1)   NOT NULL DEFAULT 1,
  CONSTRAINT fk_option_values_group
    FOREIGN KEY (option_group_id) REFERENCES option_groups (id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  KEY idx_option_values_group (option_group_id)
) ENGINE=InnoDB;

CREATE TABLE product_option_groups (
  product_id      INT UNSIGNED NOT NULL,
  option_group_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (product_id, option_group_id),
  CONSTRAINT fk_pog_product
    FOREIGN KEY (product_id) REFERENCES products (id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_pog_group
    FOREIGN KEY (option_group_id) REFERENCES option_groups (id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE orders (
  id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_no     VARCHAR(20)  NOT NULL,
  customer_name VARCHAR(50) NULL,
  status       ENUM('pending', 'preparing', 'ready', 'completed', 'cancelled')
               NOT NULL DEFAULT 'pending',
  total_amount DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
  note         VARCHAR(255) NULL,
  created_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uk_orders_order_no (order_no),
  KEY idx_orders_status_created (status, created_at)
) ENGINE=InnoDB;

CREATE TABLE order_items (
  id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_id     INT UNSIGNED NOT NULL,
  product_id   INT UNSIGNED NOT NULL,
  product_name VARCHAR(100) NOT NULL,
  quantity     INT UNSIGNED NOT NULL DEFAULT 1,
  unit_price   DECIMAL(8, 2)  NOT NULL,
  subtotal     DECIMAL(10, 2) NOT NULL,
  options_text VARCHAR(255)   NULL,
  created_at   TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_order_items_order
    FOREIGN KEY (order_id) REFERENCES orders (id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_order_items_product
    FOREIGN KEY (product_id) REFERENCES products (id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  KEY idx_order_items_order (order_id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------------
-- Seed data
-- ---------------------------------------------------------------------------

INSERT INTO categories (name, sort_order) VALUES
  ('經典奶茶', 1),
  ('純茶系列', 2),
  ('咖啡', 3),
  ('特調', 4);

INSERT INTO products (category_id, name, description, base_price) VALUES
  (1, '珍珠奶茶', '招牌黑糖珍珠搭配濃厚奶茶', 55.00),
  (1, '布丁奶茶', '滑嫩布丁與奶茶的經典組合', 60.00),
  (2, '四季春青茶', '清香回甘，可調甜度冰塊', 35.00),
  (2, '烏龍茶', '中度發酵，茶韻醇厚', 35.00),
  (3, '美式咖啡', '中深焙咖啡豆現萃', 45.00),
  (3, '拿鐵咖啡', 'Espresso 搭配鮮奶', 65.00),
  (4, '檸檬蜂蜜', '新鮮檸檬與天然蜂蜜', 50.00),
  (4, '芒果冰沙', '季節芒果現打冰沙', 70.00);

INSERT INTO option_groups (name, is_required, sort_order) VALUES
  ('杯型', 1, 1),
  ('甜度', 1, 2),
  ('冰量', 1, 3);

INSERT INTO option_values (option_group_id, label, price_adjust, sort_order) VALUES
  (1, '中杯', 0.00, 1),
  (1, '大杯', 10.00, 2),
  (2, '全糖', 0.00, 1),
  (2, '少糖', 0.00, 2),
  (2, '半糖', 0.00, 3),
  (2, '微糖', 0.00, 4),
  (2, '無糖', 0.00, 5),
  (3, '正常冰', 0.00, 1),
  (3, '少冰', 0.00, 2),
  (3, '微冰', 0.00, 3),
  (3, '去冰', 0.00, 4),
  (3, '熱飲', 0.00, 5);

-- All drinks support size, sweetness, and ice level
INSERT INTO product_option_groups (product_id, option_group_id)
SELECT p.id, g.id
FROM products p
CROSS JOIN option_groups g;

INSERT INTO orders (order_no, customer_name, status, total_amount, note) VALUES
  ('ORD20250617001', '王小明', 'completed', 120.00, '珍珠少一點'),
  ('ORD20250617002', '李美玲', 'preparing', 65.00, NULL),
  ('ORD20250617003', NULL, 'pending', 105.00, '外帶');

INSERT INTO order_items (order_id, product_id, product_name, quantity, unit_price, subtotal, options_text) VALUES
  (1, 1, '珍珠奶茶', 2, 60.00, 120.00, '大杯 / 半糖 / 少冰'),
  (2, 6, '拿鐵咖啡', 1, 65.00, 65.00, '中杯 / 無糖 / 熱飲'),
  (3, 4, '烏龍茶', 1, 35.00, 35.00, '大杯 / 微糖 / 去冰'),
  (3, 7, '檸檬蜂蜜', 1, 70.00, 70.00, '大杯 / 半糖 / 正常冰');
