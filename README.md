# 🧸 Maven Fuzzy Factory · Análisis de marketing y conversión con SQL

**PostgreSQL · SQL avanzado (CTE, funciones de ventana, vistas) · Modelado relacional**

Análisis de **472,871 sesiones web, 1.2 millones de páginas vistas y 32,313 pedidos** de una tienda online de peluches (marzo 2012 – marzo 2015), para responder las preguntas que se hace cualquier equipo de marketing digital: **¿qué canales traen clientes rentables, dónde se pierden en la web y qué cambios funcionaron?**

---

## 📌 Resumen ejecutivo

| Indicador | Valor |
|---|---|
| Ingresos totales | **$1.94 M** |
| Margen bruto | **62.7 %** |
| Conversión del sitio | **4.1 % (2012) → 8.4 % (2015)** |
| Valor promedio del pedido | **$49.99 (2012) → $63.80 (2014)** |
| Ingreso adicional estimado por el rediseño de la página de pago | **≈ $397 K** |

**Conclusión:** la empresa creció de forma saludable. Duplicó su conversión, subió el valor de cada pedido con nuevos productos y venta cruzada, y cada vez depende menos de la publicidad pagada. Las oportunidades principales están en **dos pasos del embudo de compra** y en **retener más clientes**.

---

## ❓ Preguntas de negocio

1. ¿Qué canales de marketing traen más ventas y cuánto vale cada visita?
2. ¿En qué paso del proceso de compra se pierden los clientes?
3. ¿La nueva página de pago funcionó mejor que la original? ¿Cuánto dinero generó?
4. ¿Los lanzamientos de productos y la venta cruzada aumentaron el valor de cada pedido?
5. ¿Los clientes vuelven? ¿Por qué canal?

---

## 🗂️ Datos

- **Fuente:** [Maven Analytics – Toy Store E-Commerce Database](https://mavenanalytics.io/data-playground) (dominio público)
- **Tablas:** `website_sessions` (472K), `website_pageviews` (1.2M), `orders` (32K), `order_items` (40K), `order_item_refunds` (1.7K) y `products` (4)

> Los CSV originales no se incluyen en el repositorio por su tamaño.

### Modelo de datos

```mermaid
erDiagram
    website_sessions ||--o{ website_pageviews : "tiene"
    website_sessions ||--o| orders : "genera"
    products ||--o{ orders : "producto principal"
    orders ||--|{ order_items : "contiene"
    products ||--o{ order_items : "vendido como"
    order_items ||--o| order_item_refunds : "puede devolverse"
```

---

## 🔧 Proceso

| Script | Etapa | Qué hace |
|---|---|---|
| [`01_crear_tablas.sql`](sql/01_crear_tablas.sql) | Preparación | Esquema con claves primarias y foráneas, restricciones `CHECK` e índices en las FK |
| [`02_cargar_datos.sql`](sql/02_cargar_datos.sql) | Preparación | Carga de los CSV con `\copy` |
| [`03_validar_carga.sql`](sql/03_validar_carga.sql) | Preparación | Validación de volumen, fechas, nulos y consistencia entre pedidos y su detalle |
| [`04_canales_marketing.sql`](sql/04_canales_marketing.sql) | Análisis 1 | Vista con la regla de canales, rendimiento por canal y evolución anual |
| [`05_embudo_conversion.sql`](sql/05_embudo_conversion.sql) | Análisis 2 | Embudo de compra con `MAX(CASE)` y funciones de ventana `LAG()` |
| [`06_prueba_ab_pago.sql`](sql/06_prueba_ab_pago.sql) | Análisis 3 | Prueba A/B de la página de pago e impacto en ingresos |
| [`07_productos.sql`](sql/07_productos.sql) | Análisis 4 | Valor del pedido, matriz de venta cruzada y devoluciones |
| [`08_clientes_recurrentes.sql`](sql/08_clientes_recurrentes.sql) | Análisis 5 | Valor y canal de los clientes recurrentes |

**Calidad de datos:** en `website_sessions`, los campos vacíos venían escritos como el texto `"NULL"`. Cargados tal cual, habrían creado un falso canal de marketing con 83,328 sesiones sin dar ningún error. Se corrigió en la carga con la opción `NULL 'NULL'`.

**Buenas prácticas aplicadas:** la regla de negocio de los canales vive en **una sola vista** (`v_sesiones_canal`) que usan todos los análisis; las fechas de la prueba A/B y de los lanzamientos **se calculan con SQL**, no se escriben a mano; y todos los scripts son reejecutables de principio a fin.

---

## 💡 Hallazgos

### 1. Canales de marketing

| Canal | Sesiones | Conversión | Ingreso por sesión |
|---|---:|---:|---:|
| Pagado sin marca | 337,615 | 6.71 % | $4.00 |
| Orgánico | 43,411 | 7.51 % | $4.53 |
| Pagado con marca | 41,243 | **7.79 %** | **$4.72** |
| Directo | 39,917 | 7.15 % | $4.37 |
| Pagado en redes | 10,685 | **3.21 %** | **$2.08** |

- **Las redes sociales rinden la mitad** que los demás canales. Fueron campañas de prueba (`pilot`) y no conviene escalarlas sin conocer su costo por clic.
- **La marca se fortalece:** por cada 100 visitas pagadas sin marca, las visitas de marca, orgánicas y directas pasaron de **16 en 2012 a 53 en 2015**. La empresa depende cada vez menos de pagar por cada visita.

### 2. Embudo de conversión

| Paso | Avance desde el paso anterior |
|---|---:|
| Entrada → Catálogo | 55.2 % |
| Catálogo → Página de producto | 80.5 % |
| **Producto → Carrito** | **45.2 %** |
| Carrito → Envío | 67.9 % |
| Envío → Pago | 80.7 % |
| Pago → Compra | 62.1 % |

Los dos puntos más débiles son **la página de producto** (más de la mitad no agrega al carrito) y **la página de entrada** (casi la mitad se va sin ver el catálogo).

### 3. Prueba A/B de la página de pago

| Versión | Sesiones | Conversión | Ingreso por sesión |
|---|---:|---:|---:|
| `/billing` (original) | 1,663 | 45.1 % | $22.55 |
| `/billing-2` (nueva) | 1,657 | **62.1 %** | **$31.04** |

Con el tráfico repartido 50/50 en el mismo período, la nueva página **subió la conversión 17 puntos**. Aplicada a las 46,784 sesiones posteriores a la prueba, se estima que generó **unos $397 K de ingresos adicionales** (suponiendo que la mejora se mantuvo).

### 4. Productos y venta cruzada

- Gracias a los nuevos productos y a la venta cruzada, los **productos por pedido** pasaron de 1.00 a 1.34 y el **valor del pedido subió de $49.99 a $63.80 (+28 %)**.
- **El Mini Bear es el complemento estrella:** se agrega en el 22 % de los pedidos de Mr. Fuzzy, tiene 68 % de margen y la menor tasa de devolución (1.3 %).
- **Sugar Panda (6.0 %) y Mr. Fuzzy (5.1 %)** tienen las tasas de devolución más altas: posible problema de calidad o de proveedor.

### 5. Clientes recurrentes

| Tipo de sesión | Conversión | Ingreso por sesión |
|---|---:|---:|
| Nueva | 6.64 % | $3.97 |
| Recurrente | **7.83 %** | **$4.74** |

- Los clientes que regresan **compran más y no cuestan publicidad**: el 100 % vuelve por orgánico, búsqueda de marca o directo, nunca por anuncios pagados sin marca.
- Pero solo **el 13 % de los usuarios vuelve** al menos una vez.

---

## ✅ Recomendaciones

1. **Optimizar la página de producto**, el paso con más abandono (fotos, precio visible, costo de envío, botón de compra), y probar los cambios con una prueba A/B como la de la página de pago.
2. **Valorar a cada cliente por todas sus compras, no solo por la primera.** Como las visitas de regreso salen casi gratis, la empresa puede pagar más por adquirir un cliente nuevo de lo que sugiere su primer pedido.
3. **Invertir en retención** (correo, programa de fidelidad): pasar del 13 % de clientes que vuelven a un porcentaje mayor genera ventas de alta conversión sin costo de publicidad.
4. **No escalar las campañas en redes sociales** hasta conocer su costo por clic.
5. **Investigar la calidad de Sugar Panda y Mr. Fuzzy** para reducir devoluciones.

---

## ⚠️ Limitaciones

- No hay datos de **costo de publicidad**, así que no se puede calcular la rentabilidad de cada canal, solo cuánto vale cada visita.
- El impacto de la página de pago es una **estimación** que supone que la mejora se mantuvo después de la prueba.
- 2012 y 2015 son **años incompletos**; por eso se comparan proporciones y tasas, no totales.

---

## ▶️ Cómo reproducirlo

1. Descarga el dataset desde [Maven Analytics](https://mavenanalytics.io/data-playground) y coloca los CSV en `data/raw/`.
2. Crea una base de datos `fuzzy_factory` en PostgreSQL.
3. Desde la carpeta del proyecto, ejecuta los scripts en orden:
```bash
psql -U postgres -d fuzzy_factory -f sql/01_crear_tablas.sql
psql -U postgres -d fuzzy_factory -f sql/02_cargar_datos.sql
# ... y así hasta 08
```

---

## 👤 Autor

**Jhors Frank Pinedo Cabañas** · Estudiante de Ingeniería de Sistemas · Análisis de datos

[LinkedIn](https://www.linkedin.com/in/jhors-pinedo) · [Kaggle](https://www.kaggle.com/jhorsfrank) · [GitHub](https://github.com/FrankPinedo)
