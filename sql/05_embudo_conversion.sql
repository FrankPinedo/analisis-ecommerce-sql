/* =====================================================================
   Proyecto : Análisis de marketing y conversión · Maven Fuzzy Factory
   Script   : 05_embudo_conversion.sql
   Etapa    : Análisis 2 · Embudo de conversión
   Pregunta : ¿En qué etapa del proceso de compra se pierden más clientes?
   Técnicas : MAX(CASE ...) como flag por sesión, LATERAL (VALUES ...),
              funciones de ventana LAG() y FIRST_VALUE()
   Motor    : PostgreSQL
   ===================================================================== */

WITH embudo_sesiones AS (
    SELECT
        website_session_id,

        -- 1. Llegó al catálogo de productos
        MAX(CASE WHEN pageview_url = '/products' THEN 1 ELSE 0 END) AS llego_productos,

        -- 2. Llegó a la página de algún producto
        MAX(CASE WHEN pageview_url IN ('/the-original-mr-fuzzy',
                                       '/the-forever-love-bear',
                                       '/the-birthday-sugar-panda',
                                       '/the-hudson-river-mini-bear')
                 THEN 1 ELSE 0 END)                                AS llego_producto,

        -- 3. Llegó al carrito
        MAX(CASE WHEN pageview_url = '/cart' THEN 1 ELSE 0 END)     AS llego_carrito,

        -- 4. Llegó a la página de envío
        MAX(CASE WHEN pageview_url = '/shipping' THEN 1 ELSE 0 END) AS llego_envio,

        -- 5. Llegó a la página de pago (hubo dos versiones: /billing y /billing-2)
        MAX(CASE WHEN pageview_url IN ('/billing', '/billing-2')
                 THEN 1 ELSE 0 END)                                AS llego_pago,

        -- 6. Completó la compra (página de confirmación)
        MAX(CASE WHEN pageview_url = '/thank-you-for-your-order'
                 THEN 1 ELSE 0 END)                                AS llego_compra

    FROM website_pageviews
    GROUP BY website_session_id
),

totales AS (
    SELECT COUNT(*)             AS entrada,
           SUM(llego_productos) AS productos,
           SUM(llego_producto)  AS producto,
           SUM(llego_carrito)   AS carrito,
           SUM(llego_envio)     AS envio,
           SUM(llego_pago)      AS pago,
           SUM(llego_compra)    AS compra
    FROM embudo_sesiones
)

/* ---------------------------------------------------------------------
   Resultado en formato vertical: una fila por etapa del embudo.
   - avance_pct     : % que pasa desde la etapa anterior
   - acumulado_pct  : % del total de sesiones que llega a esta etapa
   --------------------------------------------------------------------- */
SELECT e.orden,
       e.etapa,
       e.sesiones,
       ROUND(100.0 * e.sesiones / LAG(e.sesiones) OVER (ORDER BY e.orden), 1) AS avance_pct,
       ROUND(100.0 * e.sesiones / FIRST_VALUE(e.sesiones) OVER (ORDER BY e.orden), 2) AS acumulado_pct
FROM totales t
CROSS JOIN LATERAL (
    VALUES (1, 'Entrada (home / lander)', t.entrada),
           (2, 'Catálogo (/products)',    t.productos),
           (3, 'Página de producto',      t.producto),
           (4, 'Carrito',                 t.carrito),
           (5, 'Envío',                   t.envio),
           (6, 'Pago',                    t.pago),
           (7, 'Compra',                  t.compra)
) AS e (orden, etapa, sesiones)
ORDER BY e.orden;
