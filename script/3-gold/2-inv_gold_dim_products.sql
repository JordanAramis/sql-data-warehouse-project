USE DataWarehouse;

-- ============================================================
-- ANÁLISIS DE ARMADO: gold.dim_products
-- Objetivo: Validar los joins y reglas antes de crear la vista definitiva
-- Fuentes: silver.crm_prd_info (pn) + silver.erp_px_cat_g1v2 (pc)
-- Join:    pn.cat_id = pc.id
-- Filtro:  pn.prd_end_dt IS NULL (solo productos vigentes)
-- ============================================================

-- 1. Vista general de las dos tablas fuente
SELECT TOP 100 * FROM silver.crm_prd_info;
SELECT TOP 100 * FROM silver.erp_px_cat_g1v2;

-- ============================================================
-- VALIDACIÓN DE CARDINALIDAD (evitar fan-out en el join)
-- ============================================================

-- 2. id debe ser único en silver.erp_px_cat_g1v2 (tabla de categorías)
--    Si se repite, el join duplicaría productos
SELECT
    id,
    COUNT(*) AS total_registros
FROM silver.erp_px_cat_g1v2
GROUP BY id
HAVING COUNT(*) > 1;

-- ============================================================
-- COBERTURA DEL JOIN (LEFT JOIN → huérfanos quedan en NULL, no se descartan)
-- ============================================================

-- 3. Productos cuyo cat_id no tiene match en erp_px_cat_g1v2
--    → category, subcategory y maintenance quedarían NULL
SELECT DISTINCT pn.cat_id
FROM silver.crm_prd_info pn
LEFT JOIN silver.erp_px_cat_g1v2 pc
    ON pn.cat_id = pc.id
WHERE pc.id IS NULL;

-- ============================================================
-- FILTRO: solo productos vigentes (prd_end_dt IS NULL)
-- La vista descarta todo el historial de precios/líneas anteriores
-- de un mismo prd_key, quedándose solo con la versión activa
-- ============================================================

-- 4. Cuántos registros totales hay vs. cuántos quedan vigentes tras el filtro
SELECT
    COUNT(*)                                            AS total_registros,
    SUM(CASE WHEN prd_end_dt IS NULL THEN 1 ELSE 0 END) AS vigentes,
    SUM(CASE WHEN prd_end_dt IS NOT NULL THEN 1 ELSE 0 END) AS historicos
FROM silver.crm_prd_info;

-- 5. Tras aplicar el filtro, prd_key debe quedar único
--    (si no, el dim tendría más de una fila "vigente" para el mismo producto,
--     lo cual duplicaría el join con fact_sales)
SELECT
    prd_key,
    COUNT(*) AS total_registros
FROM silver.crm_prd_info
WHERE prd_end_dt IS NULL
GROUP BY prd_key
HAVING COUNT(*) > 1;

-- ============================================================
-- SURROGATE KEY
-- ============================================================

-- 6. Confirmar que ROW_NUMBER() OVER (ORDER BY prd_start_dt, prd_key) no colisiona
--    sobre el conjunto ya filtrado por prd_end_dt IS NULL
SELECT
    COUNT(*) AS total_filas,
    COUNT(DISTINCT prd_key) AS productos_distintos
FROM silver.crm_prd_info
WHERE prd_end_dt IS NULL;


-- ============================================================
-- SOLUCIÓN: Query que define gold.dim_products
-- Reglas aplicadas:
--   - LEFT JOIN desde crm_prd_info (tabla base) hacia erp_px_cat_g1v2
--   - Filtro WHERE prd_end_dt IS NULL: se descartan versiones históricas
--   - product_key: surrogate key con ROW_NUMBER() ORDER BY prd_start_dt, prd_key
-- ============================================================

SELECT
    ROW_NUMBER() OVER (ORDER BY pn.prd_start_dt, pn.prd_key) AS product_key, -- Clave sustituta (Surrogate Key)
    pn.prd_id       AS product_id,
    pn.prd_key      AS product_number,
    pn.prd_nm       AS product_name,
    pn.cat_id       AS category_id,
    pc.cat          AS category,
    pc.subcat       AS subcategory,
    pc.maintenance  AS maintenance,
    pn.prd_cost     AS cost,
    pn.prd_line     AS product_line,
    pn.prd_start_dt AS start_date
FROM silver.crm_prd_info pn
LEFT JOIN silver.erp_px_cat_g1v2 pc
    ON pn.cat_id = pc.id
WHERE pn.prd_end_dt IS NULL; -- Se filtran todos los registros históricos
