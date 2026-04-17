WITH stock_data AS (
    SELECT 
        w.id AS warehouse_id,
        w.name AS warehouse_name,
        p.id AS product_id,
        p.name AS product_name,
        i.stock
    FROM warehouses w
    JOIN inventory i ON w.id = i.warehouse_id
    JOIN products p ON i.product_id = p.id
),

sales_data AS (
    SELECT 
        o.warehouse_id,
        oi.product_id,
        SUM(oi.quantity) AS total_sold
    FROM orders o
    JOIN order_items oi ON o.id = oi.order_id
    GROUP BY o.warehouse_id, oi.product_id
),

combined AS (
    SELECT 
        sd.warehouse_id,
        sd.warehouse_name,
        sd.product_id,
        sd.product_name,
        sd.stock,
        COALESCE(s.total_sold, 0) AS total_sold
    FROM stock_data sd
    LEFT JOIN sales_data s 
        ON sd.warehouse_id = s.warehouse_id 
        AND sd.product_id = s.product_id
),

ranked AS (
    SELECT 
        *,
        RANK() OVER (PARTITION BY warehouse_id ORDER BY total_sold DESC) AS sales_rank,
        RANK() OVER (PARTITION BY warehouse_id ORDER BY stock ASC) AS low_stock_rank
    FROM combined
)

SELECT 
    warehouse_name,
    SUM(stock) AS total_stock,
    SUM(total_sold) AS total_sold,
    MAX(CASE WHEN sales_rank = 1 THEN product_name END) AS top_product,
    MAX(CASE WHEN low_stock_rank = 1 THEN product_name END) AS lowest_stock_product
FROM ranked
GROUP BY warehouse_name;
