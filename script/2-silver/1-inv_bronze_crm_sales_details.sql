USE DataWarehouse;

-- ============================================================
-- ANÁLISIS DE CALIDAD: bronze.crm_sales_details
-- Objetivo: Identificar problemas antes de cargar a Silver
-- ============================================================

-- 1. Vista general de los datos
SELECT TOP 100 *
FROM bronze.crm_sales_details;

-- ============================================================
-- COLUMNAS CLAVE: sls_ord_num, sls_prd_key, sls_cust_id
-- ============================================================

-- 2. Distribución y frecuencia de sls_ord_num
SELECT sls_ord_num, COUNT(*) AS total
FROM bronze.crm_sales_details
GROUP BY sls_ord_num
ORDER BY total DESC;

-- Nulos en sls_ord_num (no hay)
SELECT * FROM bronze.crm_sales_details WHERE sls_ord_num IS NULL;

-- Largo de sls_ord_num (para detectar valores corruptos)
SELECT DISTINCT LEN(sls_ord_num) AS largo
FROM bronze.crm_sales_details;

-- 3. Distribución y frecuencia de sls_prd_key
SELECT sls_prd_key, COUNT(*) AS total
FROM bronze.crm_sales_details
GROUP BY sls_prd_key
ORDER BY total DESC;

-- Nulos en sls_prd_key (no hay)
SELECT * FROM bronze.crm_sales_details WHERE sls_prd_key IS NULL;

-- Largo de sls_prd_key
SELECT DISTINCT LEN(sls_prd_key) AS largo
FROM bronze.crm_sales_details;

-- 4. Distribución y frecuencia de sls_cust_id
SELECT sls_cust_id, COUNT(*) AS total
FROM bronze.crm_sales_details
GROUP BY sls_cust_id
ORDER BY total DESC;

-- Nulos en sls_cust_id (no hay)
SELECT * FROM bronze.crm_sales_details WHERE sls_cust_id IS NULL;

-- Largo de sls_cust_id
SELECT DISTINCT LEN(sls_cust_id) AS largo
FROM bronze.crm_sales_details;

-- ============================================================
-- COLUMNAS DE FECHA: sls_order_dt, sls_ship_dt, sls_due_dt
-- Problema: llegan como entero (ej: 20110122), no como DATE
-- Regla: si el valor es 0 o su largo != 8 → reemplazar con NULL
--        si es válido → castear a DATE (formato YYYYMMDD)
-- ============================================================

-- 5. Revisión de sls_order_dt
SELECT * FROM bronze.crm_sales_details WHERE sls_order_dt IS NULL;       -- no hay nulos
SELECT * FROM bronze.crm_sales_details WHERE sls_order_dt = 0;            -- sí hay → NULL
SELECT DISTINCT LEN(sls_order_dt) AS largo FROM bronze.crm_sales_details; -- largo != 8 → NULL

-- 6. Revisión de sls_ship_dt
SELECT * FROM bronze.crm_sales_details WHERE sls_ship_dt IS NULL;        -- no hay nulos
SELECT * FROM bronze.crm_sales_details WHERE sls_ship_dt = 0;             -- sí hay → NULL
SELECT DISTINCT LEN(sls_ship_dt) AS largo FROM bronze.crm_sales_details;  -- largo != 8 → NULL

-- 7. Revisión de sls_due_dt
SELECT * FROM bronze.crm_sales_details WHERE sls_due_dt IS NULL;         -- no hay nulos
SELECT * FROM bronze.crm_sales_details WHERE sls_due_dt = 0;              -- sí hay → NULL
SELECT DISTINCT LEN(sls_due_dt) AS largo FROM bronze.crm_sales_details;   -- largo != 8 → NULL

-- ============================================================
-- COLUMNAS NUMÉRICAS: sls_sales, sls_quantity, sls_price
-- ============================================================

-- 8. Revisión de sls_sales (sí hay nulos y negativos)
SELECT * FROM bronze.crm_sales_details WHERE sls_sales IS NULL;
SELECT * FROM bronze.crm_sales_details WHERE sls_sales <= 0;

-- 9. Revisión de sls_quantity (sí hay nulos)
SELECT * FROM bronze.crm_sales_details WHERE sls_quantity IS NULL;
SELECT * FROM bronze.crm_sales_details WHERE sls_quantity <= 0;

-- 10. Revisión de sls_price (sí hay nulos y negativos, no hay < 0 directamente)
SELECT * FROM bronze.crm_sales_details WHERE sls_price IS NULL;
SELECT * FROM bronze.crm_sales_details WHERE sls_price < 0;

-- 11. Validación de regla de negocio: sls_sales debe ser = sls_price * sls_quantity
--     Casos donde NO se cumple → hay inconsistencias en sales, price y quantity
SELECT DISTINCT
    sls_sales,
    sls_price,
    sls_quantity
FROM bronze.crm_sales_details
WHERE sls_sales != sls_price * sls_quantity
   OR sls_sales   IS NULL OR sls_sales   <= 0
   OR sls_quantity IS NULL OR sls_quantity <= 0
   OR sls_price    IS NULL OR sls_price   <= 0
ORDER BY sls_sales;
-- Reglas de corrección:
--   · Si sls_sales es negativo, cero o nulo  → recalcular como sls_quantity * ABS(sls_price)
--   · Si sls_price es cero o nulo            → derivar como sls_sales / sls_quantity
--   · Si sls_price es negativo               → convertir a positivo con ABS()


-- ============================================================
-- SOLUCIÓN: Query limpio y transformado para Silver
-- Acciones aplicadas:
--   - sls_order_dt / sls_ship_dt / sls_due_dt:
--       0 o largo != 8 → NULL, válidos → CAST a DATE
--   - sls_sales:  recalculado si es nulo, cero o no coincide con qty * price
--   - sls_price:  derivado si es nulo o <= 0; negativo → ABS()
--   - sls_quantity: se usa tal cual (ya validado arriba)
-- ============================================================

SELECT
    sls_ord_num,
    sls_prd_key,
    sls_cust_id,

    -- Fechas: de entero YYYYMMDD a DATE, invalidando 0 o largos incorrectos
    CASE
        WHEN sls_order_dt = 0 OR LEN(sls_order_dt) != 8 THEN NULL
        ELSE CAST(CAST(sls_order_dt AS VARCHAR) AS DATE)
    END AS sls_order_dt,

    CASE
        WHEN sls_ship_dt = 0 OR LEN(sls_ship_dt) != 8 THEN NULL
        ELSE CAST(CAST(sls_ship_dt AS VARCHAR) AS DATE)
    END AS sls_ship_dt,

    CASE
        WHEN sls_due_dt = 0 OR LEN(sls_due_dt) != 8 THEN NULL
        ELSE CAST(CAST(sls_due_dt AS VARCHAR) AS DATE)
    END AS sls_due_dt,

    -- sls_sales: si es inválido o no cuadra con qty * price → recalcular
    CASE
        WHEN sls_sales IS NULL OR sls_sales <= 0
          OR sls_sales != sls_quantity * ABS(sls_price)
            THEN sls_quantity * ABS(sls_price)
        ELSE sls_sales
    END AS sls_sales,

    sls_quantity,

    -- sls_price: si es inválido → derivar de sales / quantity; negativo → ABS()
    CASE
        WHEN sls_price IS NULL OR sls_price <= 0
            THEN sls_sales / NULLIF(sls_quantity, 0)
        ELSE ABS(sls_price)
    END AS sls_price

FROM bronze.crm_sales_details;