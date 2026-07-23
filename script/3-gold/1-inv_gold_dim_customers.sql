USE DataWarehouse;

-- ============================================================
-- ANÁLISIS DE ARMADO: gold.dim_customers
-- Objetivo: Validar los joins y reglas antes de crear la vista definitiva
-- Fuentes: silver.crm_cust_info (ci) + silver.erp_cust_az12 (ca)
--          + silver.erp_loc_a101 (la)
-- Join:    ci.cst_key = ca.cid  |  ci.cst_key = la.cid
-- ============================================================

-- 1. Vista general de las tres tablas fuente
SELECT TOP 100 * FROM silver.crm_cust_info;
SELECT TOP 100 * FROM silver.erp_cust_az12;
SELECT TOP 100 * FROM silver.erp_loc_a101;

-- ============================================================
-- VALIDACIÓN DE CARDINALIDAD (evitar fan-out en el join)
-- La vista usa LEFT JOIN sin agregación: si cst_key/cid se repiten
-- en alguna tabla, un cliente terminaría duplicado en el dim.
-- ============================================================

-- 2. cst_key debe ser único en silver.crm_cust_info (tabla base del join)
--    Si aparece algún total > 1, hay que revisar la deduplicación aplicada en silver
SELECT
    cst_key,
    COUNT(*) AS total_registros
FROM silver.crm_cust_info
GROUP BY cst_key
HAVING COUNT(*) > 1;

-- 3. cid debe ser único en silver.erp_cust_az12
SELECT
    cid,
    COUNT(*) AS total_registros
FROM silver.erp_cust_az12
GROUP BY cid
HAVING COUNT(*) > 1;

-- 4. cid debe ser único en silver.erp_loc_a101
SELECT
    cid,
    COUNT(*) AS total_registros
FROM silver.erp_loc_a101
GROUP BY cid
HAVING COUNT(*) > 1;

-- ============================================================
-- COBERTURA DEL JOIN (LEFT JOIN → huérfanos quedan en NULL, no se descartan)
-- ============================================================

-- 5. Clientes de CRM sin match en erp_cust_az12 → bdate y gen quedarían NULL
SELECT ci.cst_id, ci.cst_key
FROM silver.crm_cust_info ci
LEFT JOIN silver.erp_cust_az12 ca
    ON ci.cst_key = ca.cid
WHERE ca.cid IS NULL;

-- 6. Clientes de CRM sin match en erp_loc_a101 → country quedaría NULL
SELECT ci.cst_id, ci.cst_key
FROM silver.crm_cust_info ci
LEFT JOIN silver.erp_loc_a101 la
    ON ci.cst_key = la.cid
WHERE la.cid IS NULL;

-- ============================================================
-- COLUMNA: gender
-- Regla aplicada en la vista: CRM manda; si CRM = 'n/a', se usa ERP como respaldo
-- ============================================================

-- 7. Casos donde CRM no tiene género definido pero ERP sí lo tiene
--    (esto es lo que justifica el COALESCE(ca.gen, 'n/a') como respaldo)
SELECT
    ci.cst_id,
    ci.cst_gndr AS gen_crm,
    ca.gen      AS gen_erp
FROM silver.crm_cust_info ci
LEFT JOIN silver.erp_cust_az12 ca
    ON ci.cst_key = ca.cid
WHERE ci.cst_gndr = 'n/a' AND ca.gen IS NOT NULL AND ca.gen != 'n/a';

-- 8. Casos donde CRM y ERP tienen género definido pero distinto entre sí
--    (confirma que la regla "CRM gana" no está perdiendo información relevante)
SELECT
    ci.cst_id,
    ci.cst_gndr AS gen_crm,
    ca.gen      AS gen_erp
FROM silver.crm_cust_info ci
LEFT JOIN silver.erp_cust_az12 ca
    ON ci.cst_key = ca.cid
WHERE ci.cst_gndr != 'n/a' AND ca.gen != 'n/a' AND ci.cst_gndr != ca.gen;

-- ============================================================
-- SURROGATE KEY
-- ============================================================

-- 9. Confirmar que ROW_NUMBER() OVER (ORDER BY cst_id) no genera colisiones
--    (el conteo de claves distintas debe ser igual al total de filas)
SELECT
    COUNT(*) AS total_filas,
    COUNT(DISTINCT cst_id) AS clientes_distintos
FROM silver.crm_cust_info;


-- ============================================================
-- SOLUCIÓN: Query que define gold.dim_customers
-- Reglas aplicadas:
--   - LEFT JOIN desde crm_cust_info (tabla base, 1 fila por cliente)
--   - country viene de erp_loc_a101 (huérfano → NULL)
--   - gender: CRM manda; si CRM = 'n/a' se usa el respaldo de ERP
--   - customer_key: surrogate key con ROW_NUMBER() ORDER BY cst_id
-- ============================================================

SELECT
    ROW_NUMBER() OVER (ORDER BY cst_id) AS customer_key, -- Clave sustituta (Surrogate Key)
    ci.cst_id                          AS customer_id,
    ci.cst_key                         AS customer_number,
    ci.cst_firstname                   AS first_name,
    ci.cst_lastname                    AS last_name,
    la.cntry                           AS country,
    ci.cst_marital_status              AS marital_status,
    CASE
        WHEN ci.cst_gndr != 'n/a' THEN ci.cst_gndr -- CRM es la fuente principal para el género
        ELSE COALESCE(ca.gen, 'n/a')               -- Respaldo desde el ERP en caso de ser necesario
    END                                AS gender,
    ca.bdate                           AS birthdate,
    ci.cst_create_date                 AS create_date
FROM silver.crm_cust_info ci
LEFT JOIN silver.erp_cust_az12 ca
    ON ci.cst_key = ca.cid
LEFT JOIN silver.erp_loc_a101 la
    ON ci.cst_key = la.cid;
