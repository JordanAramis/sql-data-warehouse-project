USE DataWarehouse;

-- ============================================================
-- ANÁLISIS DE ARMADO: gold.fact_sales
-- Objetivo: Validar los joins y la integridad referencial antes de
--           crear la vista definitiva
-- Fuentes: silver.crm_sales_details (sd)
--          + gold.dim_products (pr)  sobre sd.sls_prd_key  = pr.product_number
--          + gold.dim_customers (cu) sobre sd.sls_cust_id = cu.customer_id
-- Nota: fact_sales depende de que dim_products y dim_customers ya
--       existan como vistas (ver 1-inv_gold_dim_customers.sql y
--       2-inv_gold_dim_products.sql)
-- ============================================================

-- 1. Vista general de la tabla de hechos en silver
SELECT TOP 100 * FROM silver.crm_sales_details;

-- ============================================================
-- VALIDACIÓN DE CARDINALIDAD (evitar fan-out en el join)
-- El fact hace LEFT JOIN hacia los dims: si product_number o
-- customer_id se repiten en los dims, una venta se duplicaría.
-- ============================================================

-- 2. product_number debe ser único en gold.dim_products
SELECT
    product_number,
    COUNT(*) AS total_registros
FROM gold.dim_products
GROUP BY product_number
HAVING COUNT(*) > 1;

-- 3. customer_id debe ser único en gold.dim_customers
SELECT
    customer_id,
    COUNT(*) AS total_registros
FROM gold.dim_customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- ============================================================
-- INTEGRIDAD REFERENCIAL (LEFT JOIN → sin match, la venta se
-- conserva pero la clave del dim queda NULL)
-- ============================================================

-- 4. Ventas cuyo sls_prd_key no matchea contra dim_products.product_number
--    → product_key quedaría NULL en el fact
SELECT sd.sls_ord_num, sd.sls_prd_key
FROM silver.crm_sales_details sd
LEFT JOIN gold.dim_products pr
    ON sd.sls_prd_key = pr.product_number
WHERE pr.product_number IS NULL;

-- 5. Ventas cuyo sls_cust_id no matchea contra dim_customers.customer_id
--    → customer_key quedaría NULL en el fact
SELECT sd.sls_ord_num, sd.sls_cust_id
FROM silver.crm_sales_details sd
LEFT JOIN gold.dim_customers cu
    ON sd.sls_cust_id = cu.customer_id
WHERE cu.customer_id IS NULL;

-- ============================================================
-- VALIDACIÓN DE GRANO
-- El grano del fact es 1 fila = 1 línea de venta (sls_ord_num).
-- El total de filas del fact no debería superar al de silver.
-- ============================================================

-- 6. Comparar conteo de filas: silver.crm_sales_details vs. el resultado del join completo
SELECT COUNT(*) AS total_silver FROM silver.crm_sales_details;

SELECT COUNT(*) AS total_join
FROM silver.crm_sales_details sd
LEFT JOIN gold.dim_products pr
    ON sd.sls_prd_key = pr.product_number
LEFT JOIN gold.dim_customers cu
    ON sd.sls_cust_id = cu.customer_id;
-- Ambos totales deben coincidir; si total_join es mayor, algún join
-- está produciendo fan-out (ver validaciones de cardinalidad arriba)


-- ============================================================
-- SOLUCIÓN: Query que define gold.fact_sales
-- Reglas aplicadas:
--   - LEFT JOIN desde crm_sales_details (tabla base) hacia ambos dims
--   - Sin agregación: 1 fila de silver = 1 fila del fact
-- ============================================================

SELECT
    sd.sls_ord_num  AS order_number,
    pr.product_key  AS product_key,
    cu.customer_key AS customer_key,
    sd.sls_order_dt AS order_date,
    sd.sls_ship_dt  AS shipping_date,
    sd.sls_due_dt   AS due_date,
    sd.sls_sales    AS sales_amount,
    sd.sls_quantity AS quantity,
    sd.sls_price    AS price
FROM silver.crm_sales_details sd
LEFT JOIN gold.dim_products pr
    ON sd.sls_prd_key = pr.product_number
LEFT JOIN gold.dim_customers cu
    ON sd.sls_cust_id = cu.customer_id;
