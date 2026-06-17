-- 1. 建立並指定使用飲料點餐系統資料庫
CREATE DATABASE IF NOT EXISTS beverage_db;
USE beverage_db;

-- 2. 清理戰場（洗牌重來）
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS beverages;

-- 3. 建立飲料品項表
CREATE TABLE beverages (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    description VARCHAR(255) DEFAULT NULL,
    category VARCHAR(50) DEFAULT NULL,
    image_path VARCHAR(255) DEFAULT NULL,
    tag VARCHAR(50) DEFAULT NULL,
    price DECIMAL(10, 2) NOT NULL,
    is_available TINYINT(1) NOT NULL DEFAULT 1,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_beverages_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. 建立訂單主表
CREATE TABLE orders (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    customer_name VARCHAR(50) NOT NULL,
    customer_phone VARCHAR(20) DEFAULT NULL,
    total_amount DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. 建立訂單明細表
CREATE TABLE order_items (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    order_id BIGINT UNSIGNED NOT NULL,
    beverage_id BIGINT UNSIGNED NOT NULL,
    quantity INT NOT NULL DEFAULT 1,
    unit_price DECIMAL(10, 2) NOT NULL,
    subtotal DECIMAL(10, 2) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_items_to_order FOREIGN KEY (order_id) REFERENCES orders (id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_items_to_beverage FOREIGN KEY (beverage_id) REFERENCES beverages (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. 插入菜單資料（對應 index.html 的 v0 菜單）
INSERT INTO beverages (name, description, category, image_path, tag, price) VALUES
('黑糖珍珠鮮奶', '古法熬煮黑糖搭配Q彈珍珠與濃醇鮮奶', '奶茶系列', 'drinks/brown-sugar-milk.png', '人氣招牌', 65.00),
('凍頂烏龍奶茶', '高山凍頂烏龍茶香，回甘不膩口', '奶茶系列', 'drinks/oolong-tea.png', NULL, 55.00),
('宇治抹茶拿鐵', '日本宇治抹茶與綿密鮮奶的微苦平衡', '鮮奶拿鐵', 'drinks/matcha-latte.png', '季節限定', 70.00),
('草莓鮮奶拿鐵', '新鮮草莓果泥搭配北海道鮮奶', '鮮奶拿鐵', 'drinks/strawberry-latte.png', NULL, 75.00),
('鮮果水果茶', '當季新鮮水果現切，清爽酸甜', '茶飲鮮果', 'drinks/fruit-tea.png', NULL, 68.00),
('古早味冬瓜茶', '手工熬煮冬瓜露，沁涼解渴', '茶飲鮮果', 'drinks/winter-melon.png', NULL, 45.00);
