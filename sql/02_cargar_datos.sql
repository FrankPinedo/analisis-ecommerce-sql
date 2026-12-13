/* =====================================================================
   Script   : 02_cargar_datos.sql
   Objetivo : Cargar los 6 CSV en las tablas.
   Ejecución: con psql, desde la carpeta raíz del proyecto
              (\copy es un comando de psql: lee el archivo desde TU PC,
               así se evitan los errores de permisos del COPY del servidor).
   Orden    : padres antes que hijos, para que las FK encuentren su fila.
   ===================================================================== */

\copy products           FROM 'data/raw/products.csv'           WITH (FORMAT csv, HEADER true)
-- En website_sessions los vacíos vienen escritos como el texto 'NULL'.
-- La opción NULL 'NULL' los convierte en NULL reales; sin ella, 'NULL'
-- quedaría como un canal de marketing más y distorsionaría el análisis.
\copy website_sessions   FROM 'data/raw/website_sessions.csv'   WITH (FORMAT csv, HEADER true, NULL 'NULL')
\copy website_pageviews  FROM 'data/raw/website_pageviews.csv'  WITH (FORMAT csv, HEADER true)
\copy orders             FROM 'data/raw/orders.csv'             WITH (FORMAT csv, HEADER true)
\copy order_items        FROM 'data/raw/order_items.csv'        WITH (FORMAT csv, HEADER true)
\copy order_item_refunds FROM 'data/raw/order_item_refunds.csv' WITH (FORMAT csv, HEADER true)

-- Actualiza las estadísticas para que el planificador use bien los índices
ANALYZE;
