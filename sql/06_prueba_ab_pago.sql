/* =====================================================================
   Proyecto : Análisis de marketing y conversión · Maven Fuzzy Factory
   Script   : 06_prueba_ab_pago.sql
   Etapa    : Análisis 3 · Prueba A/B de la página de pago
   Pregunta : ¿La nueva página de pago (/billing-2) convierte mejor que
              la original (/billing)? ¿Cuánto ingreso generó el cambio?
   Técnicas : período de prueba calculado con subconsultas, CROSS JOIN,
              COUNT(DISTINCT ...)
   Motor    : PostgreSQL
   ===================================================================== */


/* ---------------------------------------------------------------------
   3a · Conversión e ingreso por sesión de cada versión, solo durante
        el período en que ambas páginas estuvieron activas a la vez.
   --------------------------------------------------------------------- */
WITH periodo_prueba AS (
    SELECT
        (SELECT MIN(created_at)
         FROM website_pageviews
         WHERE pageview_url = '/billing-2') AS fecha_inicio,

        (SELECT MAX(created_at)
         FROM website_pageviews
         WHERE pageview_url = '/billing')   AS fecha_fin
),

vistas_pago AS (
    SELECT
        pv.website_session_id,
        pv.pageview_url
    FROM website_pageviews pv
    CROSS JOIN periodo_prueba pp
    WHERE pv.pageview_url IN ('/billing', '/billing-2')
      AND pv.created_at BETWEEN pp.fecha_inicio AND pp.fecha_fin
)

SELECT
    vp.pageview_url                                   AS version,
    COUNT(DISTINCT vp.website_session_id)             AS sesiones,
    COUNT(DISTINCT o.order_id)                        AS pedidos,
    ROUND(100.0 * COUNT(DISTINCT o.order_id)
          / COUNT(DISTINCT vp.website_session_id), 1) AS conversion_pct,
    ROUND(COALESCE(SUM(o.price_usd), 0)
          / COUNT(DISTINCT vp.website_session_id), 2) AS ingreso_por_sesion
FROM vistas_pago vp
LEFT JOIN orders o
       ON o.website_session_id = vp.website_session_id
GROUP BY vp.pageview_url
ORDER BY vp.pageview_url;


/* ---------------------------------------------------------------------
   3b · Sesiones que vieron /billing-2 después de terminar la prueba,
        cuando ya era la única versión activa. Se usa para estimar el
        impacto: sesiones × diferencia de ingreso por sesión.
   --------------------------------------------------------------------- */
SELECT COUNT(DISTINCT website_session_id) AS sesiones_post_prueba
FROM website_pageviews
WHERE pageview_url = '/billing-2'
  AND created_at > (SELECT MAX(created_at)
                    FROM website_pageviews
                    WHERE pageview_url = '/billing');
