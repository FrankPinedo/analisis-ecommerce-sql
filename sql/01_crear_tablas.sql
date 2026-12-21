/* =====================================================================
   Proyecto : Análisis de marketing y conversión · Maven Fuzzy Factory
   Script   : 01_crear_tablas.sql
   Etapa    : Preparación · 1 de 3
   Objetivo : Crear el esquema relacional con claves primarias (PK),
              claves foráneas (FK) y restricciones de calidad.
   Nota     : Primero las tablas "padre" y luego las que dependen de ellas,
              porque una FK solo puede apuntar a una tabla que ya existe.
   Motor    : PostgreSQL
   ===================================================================== */

-- Permite volver a ejecutar el script desde cero (borra en orden inverso)
DROP TABLE IF EXISTS order_item_refunds;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS website_pageviews;
DROP TABLE IF EXISTS website_sessions;
DROP TABLE IF EXISTS products;


-- ---------------------------------------------------------------------
-- products: catálogo (4 peluches). created_at = fecha de lanzamiento.
-- ---------------------------------------------------------------------
CREATE TABLE products (
    product_id    INTEGER      PRIMARY KEY,
    created_at    TIMESTAMP    NOT NULL,
    product_name  VARCHAR(50)  NOT NULL
);


-- ---------------------------------------------------------------------
-- website_sessions: una fila por visita al sitio.
-- utm_* vacíos (NULL) = tráfico sin campaña pagada:
--   · con http_referer  -> búsqueda orgánica
--   · sin http_referer  -> tráfico directo (escriben la URL)
-- ---------------------------------------------------------------------
CREATE TABLE website_sessions (
    website_session_id  INTEGER      PRIMARY KEY,
    created_at          TIMESTAMP    NOT NULL,
    user_id             INTEGER      NOT NULL,
    is_repeat_session   SMALLINT     NOT NULL CHECK (is_repeat_session IN (0, 1)),
    utm_source          VARCHAR(30),
    utm_campaign        VARCHAR(30),
    utm_content         VARCHAR(30),
    device_type         VARCHAR(10)  NOT NULL CHECK (device_type IN ('desktop', 'mobile')),
    http_referer        VARCHAR(100)
);


-- ---------------------------------------------------------------------
-- website_pageviews: cada página vista dentro de una sesión.
-- Es la base del análisis de embudo (home/lander -> products -> cart...).
-- ---------------------------------------------------------------------
CREATE TABLE website_pageviews (
    website_pageview_id  INTEGER       PRIMARY KEY,
    created_at           TIMESTAMP     NOT NULL,
    website_session_id   INTEGER       NOT NULL REFERENCES website_sessions (website_session_id),
    pageview_url         VARCHAR(100)  NOT NULL
);


-- ---------------------------------------------------------------------
-- orders: un pedido por sesión que compró.
-- UNIQUE en website_session_id: una sesión genera como máximo un pedido.
-- user_id no es FK porque el dataset no incluye una tabla de usuarios.
-- ---------------------------------------------------------------------
CREATE TABLE orders (
    order_id            INTEGER        PRIMARY KEY,
    created_at          TIMESTAMP      NOT NULL,
    website_session_id  INTEGER        NOT NULL UNIQUE REFERENCES website_sessions (website_session_id),
    user_id             INTEGER        NOT NULL,
    primary_product_id  INTEGER        NOT NULL REFERENCES products (product_id),
    items_purchased     SMALLINT       NOT NULL CHECK (items_purchased > 0),
    price_usd           NUMERIC(10,2)  NOT NULL CHECK (price_usd >= 0),
    cogs_usd            NUMERIC(10,2)  NOT NULL CHECK (cogs_usd >= 0)
);


-- ---------------------------------------------------------------------
-- order_items: el detalle de cada pedido (un pedido puede tener
-- un producto principal + productos de venta cruzada).
-- ---------------------------------------------------------------------
CREATE TABLE order_items (
    order_item_id    INTEGER        PRIMARY KEY,
    created_at       TIMESTAMP      NOT NULL,
    order_id         INTEGER        NOT NULL REFERENCES orders (order_id),
    product_id       INTEGER        NOT NULL REFERENCES products (product_id),
    is_primary_item  SMALLINT       NOT NULL CHECK (is_primary_item IN (0, 1)),
    price_usd        NUMERIC(10,2)  NOT NULL CHECK (price_usd >= 0),
    cogs_usd         NUMERIC(10,2)  NOT NULL CHECK (cogs_usd >= 0)
);


-- ---------------------------------------------------------------------
-- order_item_refunds: devoluciones por producto vendido.
-- ---------------------------------------------------------------------
CREATE TABLE order_item_refunds (
    order_item_refund_id  INTEGER        PRIMARY KEY,
    created_at            TIMESTAMP      NOT NULL,
    order_item_id         INTEGER        NOT NULL REFERENCES order_items (order_item_id),
    order_id              INTEGER        NOT NULL REFERENCES orders (order_id),
    refund_amount_usd     NUMERIC(10,2)  NOT NULL CHECK (refund_amount_usd >= 0)
);


-- ---------------------------------------------------------------------
-- Índices en las FK más consultadas. PostgreSQL indexa las PK
-- automáticamente, pero NO las FK; sin estos índices los JOIN sobre
-- 1.2 millones de pageviews serían lentos.
-- ---------------------------------------------------------------------
CREATE INDEX idx_pageviews_session  ON website_pageviews (website_session_id);
CREATE INDEX idx_pageviews_url      ON website_pageviews (pageview_url);
CREATE INDEX idx_sessions_created   ON website_sessions (created_at);
CREATE INDEX idx_order_items_order  ON order_items (order_id);
