USE DataWarehouse;

-- ============================================================
-- ANÁLISIS DE CALIDAD: bronze.crm_cust_info
-- Objetivo: Identificar problemas antes de cargar a Silver
-- ============================================================

-- 1. Duplicados por cst_id y registros con ID nulo
SELECT
    cst_id,
    COUNT(*) AS total_registros
FROM bronze.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) > 1 OR cst_id IS NULL;

-- 2. Espacios en blanco en cst_key

SELECT cst_key
FROM bronze.crm_cust_info
WHERE cst_key != TRIM(cst_key);

-- 3. Espacios en blanco en cst_firstname
SELECT cst_firstname
FROM bronze.crm_cust_info
WHERE cst_firstname != TRIM(cst_firstname);

-- 4. Espacios en blanco en cst_lastname
SELECT cst_lastname
FROM bronze.crm_cust_info
WHERE cst_lastname != TRIM(cst_lastname);

-- 5. Valores únicos de género (para mapear correctamente)
SELECT DISTINCT cst_gndr
FROM bronze.crm_cust_info;

-- 6. Valores únicos de estado civil (para mapear correctamente)
SELECT DISTINCT cst_marital_status
FROM bronze.crm_cust_info;


-- ============================================================
-- SOLUCIÓN: Query limpio y transformado para Silver
-- Acciones aplicadas:
--   - Deduplicación: se conserva el registro más reciente por cst_id
--   - Se excluyen registros sin cst_id
--   - TRIM + UPPER en campos de texto para normalizar
--   - Mapeo de cst_gndr:          'F' → 'Female', 'M' → 'Male', resto → 'n/a'
--   - Mapeo de cst_marital_status: 'S' → 'Single', 'M' → 'Married', resto → 'n/a'
-- ============================================================

SELECT
    cst_id,
    cst_key,
    UPPER(TRIM(cst_firstname))  AS cst_firstname,
    UPPER(TRIM(cst_lastname))   AS cst_lastname,

    -- Normalización de estado civil
    CASE
        WHEN UPPER(TRIM(cst_marital_status)) = 'S' THEN 'Single'
        WHEN UPPER(TRIM(cst_marital_status)) = 'M' THEN 'Married'
        ELSE 'n/a'
    END AS cst_marital_status,

    -- Normalización de género
    CASE
        WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'Female'
        WHEN UPPER(TRIM(cst_gndr)) = 'M' THEN 'Male'
        ELSE 'n/a'
    END AS cst_gndr,

    cst_create_date

FROM (
    -- Subquery: numera registros por cliente, el más reciente = 1
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY cst_id
            ORDER BY cst_create_date DESC
        ) AS flag_last
    FROM bronze.crm_cust_info
    WHERE cst_id IS NOT NULL   -- Excluye registros sin ID
) t
WHERE flag_last = 1;           -- Conserva solo el registro más reciente por cliente