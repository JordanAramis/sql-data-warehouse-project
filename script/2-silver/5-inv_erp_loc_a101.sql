USE DataWarehouse;

-- ============================================================
-- ANÁLISIS DE CALIDAD: bronze.erp_loc_a101
-- Objetivo: Identificar problemas antes de cargar a Silver
-- ============================================================

-- 1. Vista general de los datos
SELECT *
FROM bronze.erp_loc_a101;

-- 2. Referencia cruzada: revisar cst_key en crm_cust_info para validar el join
SELECT *
FROM bronze.crm_cust_info;

-- ============================================================
-- COLUMNA: cid
-- Problema: contiene guiones (ej: 'AW-12345') que impiden el join con cst_key
-- Solución: eliminar todos los guiones con REPLACE
-- ============================================================

-- 3. Valores únicos de cid para detectar el patrón del problema
SELECT DISTINCT cid
FROM bronze.erp_loc_a101;

-- 4. Confirmar el prefijo: los primeros 2 caracteres revelan si existe 'AW'
SELECT DISTINCT LEFT(cid, 2) AS prefijo
FROM bronze.erp_loc_a101;

-- ============================================================
-- COLUMNA: cntry (país)
-- Problema: valores inconsistentes y vacíos
-- Mapeo:
--   'DE'       → 'Germany'
--   'US','USA' → 'United States'
--   '' o NULL  → 'n/a'
--   resto      → se conserva con TRIM
-- ============================================================

-- 5. Valores únicos de cntry para definir el mapeo
SELECT DISTINCT cntry
FROM bronze.erp_loc_a101;


-- ============================================================
-- SOLUCIÓN: Query limpio y transformado para Silver
-- Acciones aplicadas:
--   - cid:   se eliminan los guiones para hacer el join con cst_key
--   - cntry: códigos y vacíos normalizados a valores descriptivos
-- ============================================================

SELECT
    -- Elimina guiones del cid para alinear con crm_cust_info.cst_key
    REPLACE(cid, '-', '') AS cid,

    -- Normalización de país
    CASE
        WHEN TRIM(cntry) = 'DE'            THEN 'Germany'
        WHEN TRIM(cntry) IN ('US', 'USA')  THEN 'United States'
        WHEN TRIM(cntry) = '' OR cntry IS NULL THEN 'n/a'
        ELSE TRIM(cntry)
    END AS cntry

FROM bronze.erp_loc_a101;