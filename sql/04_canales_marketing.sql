/* =====================================================================
   Proyecto : Análisis de marketing y conversión · Maven Fuzzy Factory
   Script   : 04_canales_marketing.sql
   Etapa    : Análisis 1 · Canales de marketing
   Pregunta : ¿Qué canales de marketing traen más ventas y cuánto
              vale cada visita según su origen?
   Técnicas : VIEW, CASE, LEFT JOIN, COUNT(*) FILTER
   Motor    : PostgreSQL
   ===================================================================== */


/* ---------------------------------------------------------------------
   Vista: regla de negocio única para clasificar los canales.
   Todos los análisis usan esta vista, así la definición de "canal"
   es la misma en todos los informes.
   --------------------------------------------------------------------- */
CREATE OR REPLACE VIEW v_sesiones_canal AS
SELECT website_session_id,
       created_at,
       user_id,
       is_repeat_session,
       device_type,
       CASE
           WHEN utm_campaign = 'nonbrand'                        THEN 'pagado_sin_marca'
           WHEN utm_campaign = 'brand'                           THEN 'pagado_con_marca'
           WHEN utm_source   = 'socialbook'                      THEN 'pagado_redes'
           WHEN utm_source IS NULL AND http_referer IS NOT NULL  THEN 'organico'
           WHEN utm_source IS NULL AND http_referer IS NULL      THEN 'directo'
           ELSE 'sin_clasificar'
       END AS canal
FROM website_sessions;


/* ---------------------------------------------------------------------
   Pregunta 1a: rendimiento de cada canal
   (sesiones, pedidos, conversión, ingresos e ingreso por sesión)
   --------------------------------------------------------------------- */
SELECT sc.canal,
       COUNT(*)                                             AS sesiones,
       COUNT(o.order_id)                                    AS pedidos,
       ROUND(100.0 * COUNT(o.order_id) / COUNT(*), 2)       AS tasa_conversion,
       COALESCE(SUM(o.price_usd), 0)                        AS ingresos,
       ROUND(COALESCE(SUM(o.price_usd), 0) / COUNT(*), 2)   AS ingreso_por_sesion
FROM v_sesiones_canal sc
LEFT JOIN orders o
       ON o.website_session_id = sc.website_session_id
GROUP BY sc.canal
ORDER BY sesiones DESC;


/* ---------------------------------------------------------------------
   Pregunta 1b: ¿el tráfico de marca, orgánico y directo crece frente
   al pagado sin marca? (indicador de fortaleza de la marca)
   --------------------------------------------------------------------- */
SELECT EXTRACT(YEAR FROM created_at)                           AS anio,
       COUNT(*) FILTER (WHERE canal = 'pagado_sin_marca')      AS pagado_sin_marca,
       COUNT(*) FILTER (WHERE canal = 'pagado_con_marca')      AS pagado_con_marca,
       COUNT(*) FILTER (WHERE canal = 'organico')              AS organico,
       COUNT(*) FILTER (WHERE canal = 'directo')               AS directo,
       ROUND(100.0
             * COUNT(*) FILTER (WHERE canal IN ('pagado_con_marca', 'organico', 'directo'))
             / COUNT(*) FILTER (WHERE canal = 'pagado_sin_marca'), 1) AS pct_gratis_vs_pagado
FROM v_sesiones_canal
GROUP BY anio
ORDER BY anio;
