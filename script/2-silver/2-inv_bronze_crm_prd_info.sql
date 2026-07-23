USE DataWarehouse;

-- ============================================================
-- ANÁLISIS DE CALIDAD: bronze.crm_prd_info
-- Objetivo: Identificar problemas antes de cargar a Silver
-- ============================================================

-- 1. Vista general de los datos (ordenado por prd_key para ver patrones)
SELECT TOP 100 *
FROM bronze.crm_prd_info
ORDER BY prd_key;

-- 2. Duplicados por prd_id y registros con ID nulo
--    Resultado: no hay duplicados ni nulos
SELECT
    prd_id,
    COUNT(*) AS total_registros
FROM bronze.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL;

-- 3. Espacios en blanco en prd_key
--    Resultado: no hay
SELECT prd_key
FROM bronze.crm_prd_info
WHERE prd_key != TRIM(prd_key);

-- 4. Exploración de prd_key:
--    - Los primeros 5 caracteres contienen el cat_id (ej: 'AC-BC' → 'AC_BC')
--    - Desde el carácter 7 en adelante viene la clave real del producto (ej: 'FR-R92B-58')
SELECT TOP 100
    prd_key,
    REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id,   -- extrae y normaliza el cat_id
    SUBSTRING(prd_key, 7, LEN(prd_key))          AS prd_key_clean -- extrae la clave del producto
FROM bronze.crm_prd_info;

-- 5. Espacios en blanco en prd_nm
--    Resultado: no hay
SELECT prd_nm
FROM bronze.crm_prd_info
WHERE prd_nm != TRIM(prd_nm);

-- 6. Costos nulos o negativos
--    Resultado: sí hay → se reemplazarán con 0
SELECT *
FROM bronze.crm_prd_info
WHERE prd_cost IS NULL OR prd_cost < 0;

-- 7. Valores únicos de prd_line para definir el mapeo
--    M → Mountain | R → Road | S → Other Sales | T → Touring | resto → n/a
SELECT DISTINCT prd_line
FROM bronze.crm_prd_info;

-- 8. Registros con prd_line nulo (sí hay → entrarán al ELSE como 'n/a')
SELECT *
FROM bronze.crm_prd_info
WHERE prd_line IS NULL;

-- 9. Espacios en blanco en prd_line
--    Resultado: no hay
SELECT prd_line
FROM bronze.crm_prd_info
WHERE prd_line != TRIM(prd_line);

-- 10. Revisión de fechas: el problema es que prd_end_dt llega nulo o inconsistente
--     Solución: derivar prd_end_dt como el día anterior al siguiente prd_start_dt
--     del mismo producto (ventana LEAD). Se valida con ejemplos específicos:
SELECT
    prd_id,
    prd_key,
    prd_nm,
    prd_start_dt,
    prd_end_dt,
    DATEADD(DAY, -1,
        LEAD(prd_start_dt) OVER (PARTITION BY prd_key ORDER BY prd_start_dt)
    ) AS prd_end_dt_derivada
FROM bronze.crm_prd_info
WHERE prd_key IN ('AC-HE-HL-U509', 'AC-HE-HL-U509-R')
ORDER BY prd_key, prd_start_dt;

-- 11. Verificar si hay prd_start_dt nulos (no hay)
SELECT * FROM bronze.crm_prd_info WHERE prd_start_dt IS NULL;

-- 12. Verificar si hay prd_end_dt nulos (sí hay → se resuelve con LEAD)
SELECT * FROM bronze.crm_prd_info WHERE prd_end_dt IS NULL;


-- ============================================================
-- SOLUCIÓN: Query limpio y transformado para Silver
-- Acciones aplicadas:
--   - cat_id:    extraído de los primeros 5 caracteres de prd_key, '-' → '_'
--   - prd_key:   extraído desde el carácter 7 en adelante
--   - prd_cost:  nulos reemplazados por 0
--   - prd_line:  códigos mapeados a valores descriptivos
--   - prd_start_dt: casteada a DATE
--   - prd_end_dt:   derivada con LEAD (día anterior al siguiente inicio del mismo producto)
-- ============================================================

SELECT
    prd_id,
    REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_')        AS cat_id,       -- cat_id normalizado
    SUBSTRING(prd_key, 7, LEN(prd_key))                AS prd_key,      -- clave real del producto
    prd_nm,
    ISNULL(prd_cost, 0)                                AS prd_cost,     -- costo sin nulos

    -- Mapeo de línea de producto
    CASE
        WHEN UPPER(TRIM(prd_line)) = 'M' THEN 'Mountain'
        WHEN UPPER(TRIM(prd_line)) = 'R' THEN 'Road'
        WHEN UPPER(TRIM(prd_line)) = 'S' THEN 'Other Sales'
        WHEN UPPER(TRIM(prd_line)) = 'T' THEN 'Touring'
        ELSE 'n/a'
    END                                                AS prd_line,

    CAST(prd_start_dt AS DATE)                         AS prd_start_dt, -- fecha inicio como DATE

    -- Fecha fin derivada: día anterior al siguiente inicio del mismo producto
    CAST(
        DATEADD(DAY, -1,
            LEAD(prd_start_dt) OVER (PARTITION BY prd_key ORDER BY prd_start_dt)
        )
    AS DATE)                                           AS prd_end_dt

FROM bronze.crm_prd_info;