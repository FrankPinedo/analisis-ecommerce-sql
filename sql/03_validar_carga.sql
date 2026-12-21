/* =====================================================================
   Proyecto : Análisis de marketing y conversión · Maven Fuzzy Factory
   Script   : 03_validar_carga.sql
   Etapa    : Preparación · 3 de 3
   Objetivo : Comprobar que la carga es completa y consistente
              antes de empezar el análisis.
   Motor    : PostgreSQL
   ===================================================================== */

-- 1. INTEGRIDAD DE VOLUMEN: ¿se cargaron todas las filas?
--    Se compara con el número de líneas de cada CSV (menos el encabezado).
SELECT 'products'           AS tabla, COUNT(*) AS filas FROM products
UNION ALL SELECT 'website_sessions',   COUNT(*) FROM website_sessions
UNION ALL SELECT 'website_pageviews',  COUNT(*) FROM website_pageviews
UNION ALL SELECT 'orders',             COUNT(*) FROM orders
UNION ALL SELECT 'order_items',        COUNT(*) FROM order_items
UNION ALL SELECT 'order_item_refunds', COUNT(*) FROM order_item_refunds;


-- 2. COBERTURA TEMPORAL: ¿qué período cubren los datos?
SELECT MIN(created_at) AS primera_sesion,
       MAX(created_at) AS ultima_sesion
FROM website_sessions;


-- 3. NULOS: ¿la corrección del texto 'NULL' funcionó?
SELECT COUNT(*)                                       AS total_sesiones,
       COUNT(*) FILTER (WHERE utm_source   IS NULL)   AS sin_utm,
       COUNT(*) FILTER (WHERE http_referer IS NULL)   AS sin_referer
FROM website_sessions;


-- 4. DISTRIBUCIÓN: ¿qué canales hay y cuántas sesiones trae cada uno?
SELECT utm_source,
       utm_campaign,
       COUNT(*) AS sesiones
FROM website_sessions
GROUP BY utm_source, utm_campaign
ORDER BY sesiones DESC;


-- 5. CONSISTENCIA DE NEGOCIO: ¿el total de cada pedido coincide con la
--    suma de sus productos? Si hay diferencias, los datos no cuadran.
WITH detalle AS (
    SELECT o.order_id,
           o.items_purchased,
           o.price_usd,
           COUNT(oi.order_item_id) AS items_en_detalle,
           SUM(oi.price_usd)       AS suma_detalle
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    GROUP BY o.order_id, o.items_purchased, o.price_usd
)
SELECT COUNT(*) FILTER (WHERE items_en_detalle <> items_purchased) AS pedidos_con_items_distintos,
       COUNT(*) FILTER (WHERE suma_detalle     <> price_usd)       AS pedidos_con_precio_distinto
FROM detalle;
