USE DataWarehouse;

-- ============================================================
-- ANÁLISIS DE CALIDAD: bronze.erp_px_cat_g1v2
-- Objetivo: Identificar problemas antes de cargar a Silver
-- ============================================================

-- 1. Vista general de los datos
SELECT *
FROM bronze.erp_px_cat_g1v2;

-- ============================================================
-- VALIDACIÓN DE JOIN: erp_px_cat_g1v2.id ↔ crm_prd_info.cat_id
-- Usamos la query ya desarrollada de crm_prd_info para verificar
-- que el cat_id derivado (formato 'AC_BR') coincide con el id de esta tabla
-- ============================================================

-- 2. Referencia cruzada con crm_prd_info (ya transformada)
--    El cat_id resultante tiene formato: 2 caracteres + '_' + 2 caracteres (ej: 'AC_BR')
--    que debe coincidir con la columna id de esta tabla
--    puedes consultarlo en la solución  "2-inv_bronze_crm_prd_info.sq"

-- ============================================================
-- COLUMNAS: cat, subcat, maintenance
-- Resultado: sin problemas en ninguna de las tres
--   - cat:         sin nulos, sin espacios en blanco
--   - subcat:      sin nulos, sin espacios en blanco
--   - maintenance: solo dos valores válidos, sin inconsistencias
-- ============================================================

-- 3. Valores únicos de cat
SELECT DISTINCT cat
FROM bronze.erp_px_cat_g1v2;

-- 4. Valores únicos de subcat
SELECT DISTINCT subcat
FROM bronze.erp_px_cat_g1v2;

-- 5. Valores únicos de maintenance
SELECT DISTINCT maintenance
FROM bronze.erp_px_cat_g1v2;


-- ============================================================
-- SOLUCIÓN: Query limpio y transformado para Silver
-- Acciones aplicadas:
--   - Ninguna transformación necesaria: todas las columnas están limpias
--   - Se carga directamente desde Bronze sin modificaciones
-- ============================================================

SELECT
    id,
    cat,
    subcat,
    maintenance
FROM bronze.erp_px_cat_g1v2;