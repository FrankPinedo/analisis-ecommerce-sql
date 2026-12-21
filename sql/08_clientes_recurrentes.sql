/* =====================================================================
   Proyecto : Análisis de marketing y conversión · Maven Fuzzy Factory
   Script   : 08_clientes_recurrentes.sql
   Etapa    : Análisis 5 · Clientes recurrentes
   Pregunta : ¿Los visitantes que regresan valen más? ¿Por qué canal
              vuelven? ¿Qué porcentaje de usuarios regresa?
   Técnicas : vista v_sesiones_canal (script 04), COUNT(*) FILTER,
              COUNT(DISTINCT user_id), NULLIF
   Motor    : PostgreSQL
   ===================================================================== */


/* ---------------------------------------------------------------------
   5a · Conversión e ingreso por sesión: sesiones nuevas vs. recurrentes.
   --------------------------------------------------------------------- */
SELECT
    CASE s.is_repeat_session
        WHEN 0 THEN 'nueva'
        WHEN 1 THEN 'recurrente'
    END                                                  AS tipo,
    COUNT(*)                                             AS sesiones,
    COUNT(o.order_id)                                    AS pedidos,
    ROUND(100.0 * COUNT(o.order_id) / COUNT(*), 2)       AS conversion_pct,
    ROUND(COALESCE(SUM(o.price_usd), 0) / COUNT(*), 2)   AS ingreso_por_sesion
FROM v_sesiones_canal s
LEFT JOIN orders o
       ON o.website_session_id = s.website_session_id
GROUP BY s.is_repeat_session
ORDER BY s.is_repeat_session;


/* ---------------------------------------------------------------------
   5b · Sesiones nuevas y recurrentes por canal de marketing.
   --------------------------------------------------------------------- */
SELECT
    s.canal,
    COUNT(*) FILTER (WHERE s.is_repeat_session = 0)       AS nuevas,
    COUNT(*) FILTER (WHERE s.is_repeat_session = 1)       AS recurrentes,
    ROUND(100.0 * COUNT(*) FILTER (WHERE s.is_repeat_session = 1)
          / NULLIF(COUNT(*), 0), 1)                       AS pct_recurrentes
FROM v_sesiones_canal s
GROUP BY s.canal
ORDER BY recurrentes DESC;


/* ---------------------------------------------------------------------
   5c · Porcentaje de usuarios que vuelven al menos una vez.
   --------------------------------------------------------------------- */
SELECT
    COUNT(DISTINCT user_id)                                          AS total_usuarios,
    COUNT(DISTINCT user_id) FILTER (WHERE is_repeat_session = 1)     AS usuarios_recurrentes,
    ROUND(100.0 * COUNT(DISTINCT user_id) FILTER (WHERE is_repeat_session = 1)
          / NULLIF(COUNT(DISTINCT user_id), 0), 1)                   AS pct_usuarios_recurrentes
FROM v_sesiones_canal;
