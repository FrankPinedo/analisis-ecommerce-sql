
/* ============================================================
   ANALISIS 4: PRODUCTOS, VENTA CRUZADA Y DEVOLUCIONES
   Archivo: sql/07_productos.sql
   Objetivo:
   4a. Evaluar lanzamientos y valor de pedidos.
   4b. Analizar productos vendidos juntos.
   4c. Evaluar ingresos, margen y devoluciones.
   ============================================================ */


/* ============================================================
   4A. ¿LOS LANZAMIENTOS AUMENTARON EL VALOR DE CADA PEDIDO?
   ============================================================ */

SELECT
    EXTRACT(YEAR FROM created_at) AS anio,
    COUNT(order_id) AS pedidos,
    ROUND(AVG(items_purchased), 2) AS productos_por_pedido,
    ROUND(AVG(price_usd), 2) AS AOV

FROM orders

GROUP BY EXTRACT(YEAR FROM created_at)

ORDER BY anio;


/* ============================================================
   4B. ¿QUE PRODUCTOS SE VENDEN JUNTOS?
   Analisis desde el 5 de febrero de 2014.
   ============================================================ */

SELECT
    p.product_name AS principal,

    COUNT(DISTINCT o.order_id) AS pedidos,

    COUNT(DISTINCT CASE
        WHEN oi.product_id = 1 THEN o.order_id
    END) AS cruzado_mr_fuzzy,

    COUNT(DISTINCT CASE
        WHEN oi.product_id = 2 THEN o.order_id
    END) AS cruzado_love_bear,

    COUNT(DISTINCT CASE
        WHEN oi.product_id = 3 THEN o.order_id
    END) AS cruzado_sugar_panda,

    COUNT(DISTINCT CASE
        WHEN oi.product_id = 4 THEN o.order_id
    END) AS cruzado_mini_bear,

    ROUND(
        100.0 * COUNT(DISTINCT oi.order_id) /
        COUNT(DISTINCT o.order_id),
        1
    ) AS pct_venta_cruzada

FROM orders o

INNER JOIN products p
    ON o.primary_product_id = p.product_id

LEFT JOIN order_items oi
    ON oi.order_id = o.order_id
    AND oi.is_primary_item = 0

WHERE o.created_at >= '2014-02-05'

GROUP BY
    p.product_id,
    p.product_name

ORDER BY p.product_id;


/* ============================================================
   4C. ¿HAY PROBLEMAS DE CALIDAD? (DEVOLUCIONES)
   ============================================================ */

SELECT
    p.product_name AS producto,

    COUNT(oi.order_item_id) AS unidades,

    ROUND(SUM(oi.price_usd), 2) AS ingresos,

    ROUND(
        100.0 * SUM(oi.price_usd - oi.cogs_usd) /
        NULLIF(SUM(oi.price_usd), 0),
        1
    ) AS margen_pct,

    ROUND(
        100.0 * COUNT(DISTINCT r.order_item_id) /
        NULLIF(COUNT(oi.order_item_id), 0),
        1
    ) AS tasa_devolucion_pct

FROM order_items oi

INNER JOIN products p
    ON oi.product_id = p.product_id

LEFT JOIN order_item_refunds r
    ON oi.order_item_id = r.order_item_id

GROUP BY
    p.product_id,
    p.product_name

ORDER BY p.product_id;
