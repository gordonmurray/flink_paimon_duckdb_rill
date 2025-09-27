CREATE DATABASE IF NOT EXISTS mydatabase;

USE mydatabase;

CREATE TABLE IF NOT EXISTS products (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    price DECIMAL(10,2) NOT NULL
);

INSERT INTO products (name, price) VALUES
    ('Product A', 19.99),
    ('Product B', 29.99),
    ('Product C', 39.99),
    ('Product D', 49.99),
    ('Product E', 59.99),
    ('Product F', 69.99),
    ('Product G', 79.99),
    ('Product H', 89.99),
    ('Product I', 99.99),
    ('Product J', 109.99),
    ('Product K', 119.99),
    ('Product L', 129.99),
    ('Product M', 139.99),
    ('Product N', 149.99),
    ('Product O', 159.99),
    ('Product P', 169.99),
    ('Product Q', 179.99),
    ('Product R', 189.99),
    ('Product S', 199.99),
    ('Product T', 209.99),
    ('Product U', 219.99),
    ('Product V', 229.99),
    ('Product W', 239.99),
    ('Product X', 249.99),
    ('Product Y', 259.99),
    ('Product Z', 269.99);