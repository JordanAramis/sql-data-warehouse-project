USE DataWarehouse;

-- ============================================================
-- ANÁLISIS DE CALIDAD: bronze.erp_cust_az12
-- Objetivo: Identificar problemas antes de cargar a Silver
-- ============================================================

-- 1. Vista general de los datos
SELECT TOP 100 *
FROM bronze.erp_cust_az12;

-- ============================================================
-- COLUMNA: cid
-- Problema: algunos registros tienen prefijo 'NAS' (registros antiguos)
--           que impide el join con crm_cust_info.cst_key
-- Solución: eliminar el prefijo 'NAS' donde exista
-- ============================================================

-- 2. Espacios en blanco en cid (no hay)
SELECT cid
FROM bronze.erp_cust_az12
WHERE cid != TRIM(cid);

-- 3. Nulos en cid (no hay)
SELECT cid
FROM bronze.erp_cust_az12
WHERE cid IS NULL;

-- 4. Duplicados en cid (no hay)
SELECT
    cid,
    COUNT(*) AS total_registros
FROM bronze.erp_cust_az12
GROUP BY cid
HAVING COUNT(*) > 1 OR cid IS NULL;

-- ============================================================
-- COLUMNA: bdate (fecha de nacimiento)
-- ============================================================

-- 5. Vista de valores distintos de bdate
SELECT DISTINCT cid, bdate
FROM bronze.erp_cust_az12
ORDER BY cid;

-- 6. Nulos en bdate (no hay)
SELECT bdate
FROM bronze.erp_cust_az12
WHERE bdate IS NULL;

-- 7. Fechas imposibles: anteriores a 1924 o en el futuro
--    Resultado: sí hay ambos casos
--    Regla: solo las fechas futuras se reemplazan con NULL
--           las muy antiguas se dejan hasta que el negocio confirme
SELECT bdate
FROM bronze.erp_cust_az12
WHERE bdate < '1924-01-01' OR bdate > GETDATE();

-- ============================================================
-- COLUMNA: gen (género)
-- Mapeo: 'F'/'FEMALE' → 'Female' | 'M'/'MALE' → 'Male' | resto → 'n/a'
-- ============================================================

-- 8. Valores únicos de gen para definir el mapeo
SELECT DISTINCT gen
FROM bronze.erp_cust_az12;


-- ============================================================
-- SOLUCIÓN: Query limpio y transformado para Silver
-- Acciones aplicadas:
--   - cid:   se elimina el prefijo 'NAS' si existe
--   - bdate: fechas futuras → NULL (las antiguas se conservan)
--   - gen:   códigos mapeados a valores descriptivos
-- ============================================================

SELECT
    -- Elimina prefijo 'NAS' de registros antiguos para permitir el join con crm_cust_info
    CASE
        WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, LEN(cid))
        ELSE cid
    END AS cid,

    -- Fechas futuras son imposibles → NULL; antiguas se conservan hasta confirmación
    CASE
        WHEN bdate > GETDATE() THEN NULL
        ELSE bdate
    END AS bdate,

    -- Normalización de género
    CASE
        WHEN UPPER(TRIM(gen)) IN ('F', 'FEMALE') THEN 'Female'
        WHEN UPPER(TRIM(gen)) IN ('M', 'MALE')   THEN 'Male'
        ELSE 'n/a'
    END AS gen

FROM bronze.erp_cust_az12;