/* =====================================================================
   Proyecto : Análisis de marketing y conversión · Maven Fuzzy Factory
   Script   : 07_productos.sql
   Etapa    : Análisis 4 · Productos, venta cruzada y devoluciones
   Pregunta : ¿Los lanzamientos aumentaron el valor de cada pedido?
              ¿Qué productos se venden juntos? ¿Hay problemas de calidad?
   Técnicas : AVG, COUNT(DISTINCT CASE ...) como matriz, condición dentro
              del ON en un LEFT JOIN, NULLIF
   Motor    : PostgreSQL
   ===================================================================== */


/* ---------------------------------------------------------------------
   4a · Productos por pedido y valor promedio del pedido (AOV) por año.
   --------------------------------------------------------------------- */
SELECT
    EXTRACT(YEAR FROM created_at)  AS anio,
    COUNT(order_id)                AS pedidos,
    ROUND(AVG(items_purchased), 2) AS productos_por_pedido,
    ROUND(AVG(price_usd), 2)       AS valor_promedio_pedido
FROM orders
GROUP BY anio
ORDER BY anio;


/* ---------------------------------------------------------------------
   4b · Matriz de venta cruzada: producto principal (filas) vs. producto
        agregado (columnas). Solo pedidos desde el lanzamiento del último
        producto, cuando los 4 estaban disponibles.
        El filtro is_primary_item = 0 va dentro del ON: en el WHERE
        eliminaría los pedidos sin venta cruzada.
   --------------------------------------------------------------------- */
SELECT
    p.product_name                                                 AS principal,
    COUNT(DISTINCT o.order_id)                                     AS pedidos,
    COUNT(DISTINCT CASE WHEN oi.product_id = 1 THEN o.order_id END) AS cruzado_mr_fuzzy,
    COUNT(DISTINCT CASE WHEN oi.product_id = 2 THEN o.order_id END) AS cruzado_love_bear,
    COUNT(DISTINCT CASE WHEN oi.product_id = 3 THEN o.order_id END) AS cruzado_sugar_panda,
    COUNT(DISTINCT CASE WHEN oi.product_id = 4 THEN o.order_id END) AS cruzado_mini_bear,
    ROUND(100.0 * COUNT(DISTINCT oi.order_id)
          / COUNT(DISTINCT o.order_id), 1)                         AS pct_venta_cruzada
FROM orders o
INNER JOIN products p
        ON p.product_id = o.primary_product_id
LEFT JOIN order_items oi
       ON oi.order_id = o.order_id
      AND oi.is_primary_item = 0
WHERE o.created_at >= (SELECT MAX(created_at) FROM products)
GROUP BY p.product_id, p.product_name
ORDER BY p.product_id;


/* ---------------------------------------------------------------------
   4c · Unidades, ingresos, margen y tasa de devolución por producto.
   --------------------------------------------------------------------- */
SELECT
    p.product_name                                          AS producto,
    COUNT(oi.order_item_id)                                 AS unidades,
    ROUND(SUM(oi.price_usd), 2)                             AS ingresos,
    ROUND(100.0 * SUM(oi.price_usd - oi.cogs_usd)
          / NULLIF(SUM(oi.price_usd), 0), 1)                AS margen_pct,
    ROUND(100.0 * COUNT(DISTINCT r.order_item_id)
          / NULLIF(COUNT(oi.order_item_id), 0), 1)          AS tasa_devolucion_pct
FROM order_items oi
INNER JOIN products p
        ON p.product_id = oi.product_id
LEFT JOIN order_item_refunds r
       ON r.order_item_id = oi.order_item_id
GROUP BY p.product_id, p.product_name
ORDER BY p.product_id;
