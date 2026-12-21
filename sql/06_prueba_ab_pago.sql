
-- ============================================================
-- ANALISIS 3: PRUEBA A/B - PAGINA DE PAGO
-- Archivo: sql/06_prueba_ab_pago.sql
-- Objetivo: Comparar la conversion de /billing y /billing-2
-- ============================================================

WITH periodo_prueba AS (
    SELECT
        (
            SELECT MIN(created_at)
            FROM website_pageviews
            WHERE pageview_url = '/billing-2'
        ) AS fecha_inicio,

        (
            SELECT MAX(created_at)
            FROM website_pageviews
            WHERE pageview_url = '/billing'
        ) AS fecha_fin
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
    vp.pageview_url AS version,
    COUNT(DISTINCT vp.website_session_id) AS sesiones,
    COUNT(DISTINCT o.order_id) AS pedidos, 

    ROUND(
        COUNT(o.order_id) * 100.0 /
        COUNT(DISTINCT vp.website_session_id),
        1
    ) AS conversion_pct, 
	ROUND(COALESCE(SUM(o.price_usd), 0) / COUNT(DISTINCT vp.website_session_id), 2) AS ingreso_por_sesion

FROM vistas_pago vp

LEFT JOIN orders o
    ON vp.website_session_id = o.website_session_id

GROUP BY vp.pageview_url
ORDER BY vp.pageview_url;


/* ---------------------------------------------------------------------
   Sesiones que vieron /billing-2 después de terminar la prueba
   (cuando ya era la única versión activa)
   --------------------------------------------------------------------- */
SELECT COUNT(DISTINCT website_session_id) AS sesiones_post_prueba
FROM website_pageviews
WHERE pageview_url = '/billing-2'
  AND created_at > (SELECT MAX(created_at)
                    FROM website_pageviews
                    WHERE pageview_url = '/billing');