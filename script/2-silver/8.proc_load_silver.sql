/*
===============================================================================
Procedimiento Almacenado: Cargar Capa Silver (Bronze -> Silver)
===============================================================================
Propósito del Script:
    Este procedimiento almacenado realiza el proceso ETL (Extraer, Transformar, Cargar) para 
    poblar las tablas del esquema 'silver' a partir del esquema 'bronze'.

    Acciones Realizadas:
        - Trunca las tablas Silver.
        - Inserta datos transformados y depurados desde Bronze hacia Silver.
		
Parámetros:
    Ninguno. 
    Este procedimiento almacenado no acepta parámetros ni devuelve valores.

Ejemplo de Uso:
    EXEC Silver.load_silver;
===============================================================================
*/

CREATE OR ALTER PROCEDURE silver.load_silver AS
BEGIN
    DECLARE @start_time DATETIME, @end_time DATETIME, @batch_start_time DATETIME, @batch_end_time DATETIME; 
    BEGIN TRY
        SET @batch_start_time = GETDATE();
        PRINT '================================================';
        PRINT 'Loading Silver Layer';
        PRINT '================================================';

        -- ============================================================
        -- TABLAS CRM
        -- ============================================================
        PRINT '------------------------------------------------';
        PRINT 'Loading CRM Tables';
        PRINT '------------------------------------------------';

        -- ------------------------------------------------------------
        -- silver.crm_cust_info
        -- Transformaciones:
        --   - Deduplicación: se conserva el registro más reciente por cst_id
        --   - Se excluyen registros sin cst_id
        --   - TRIM + UPPER en nombres para normalizar espacios y capitalización
        --   - cst_marital_status: 'S' → 'Single' | 'M' → 'Married' | resto → 'n/a'
        --   - cst_gndr:           'F' → 'Female' | 'M' → 'Male'    | resto → 'n/a'
        -- ------------------------------------------------------------
        SET @start_time = GETDATE();
        PRINT '>> Truncating Table: silver.crm_cust_info';
        TRUNCATE TABLE silver.crm_cust_info;
        PRINT '>> Inserting Data Into: silver.crm_cust_info';
        INSERT INTO silver.crm_cust_info (
            cst_id, 
            cst_key, 
            cst_firstname, 
            cst_lastname, 
            cst_marital_status, 
            cst_gndr,
            cst_create_date
        )
        SELECT
            cst_id,
            cst_key,
            UPPER(TRIM(cst_firstname)) AS cst_firstname,
            UPPER(TRIM(cst_lastname))  AS cst_lastname,
            CASE 
                WHEN UPPER(TRIM(cst_marital_status)) = 'S' THEN 'Single'
                WHEN UPPER(TRIM(cst_marital_status)) = 'M' THEN 'Married'
                ELSE 'n/a'
            END AS cst_marital_status,
            CASE 
                WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'Female'
                WHEN UPPER(TRIM(cst_gndr)) = 'M' THEN 'Male'
                ELSE 'n/a'
            END AS cst_gndr,
            cst_create_date
        FROM (
            -- Numera registros por cliente; el más reciente recibe flag_last = 1
            SELECT
                *,
                ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC) AS flag_last
            FROM bronze.crm_cust_info
            WHERE cst_id IS NOT NULL  -- Excluye registros sin ID
        ) t
        WHERE flag_last = 1;          -- Conserva solo el registro más reciente por cliente
        SET @end_time = GETDATE();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + ' seconds';
        PRINT '>> -------------';

        -- ------------------------------------------------------------
        -- silver.crm_prd_info
        -- Transformaciones:
        --   - cat_id:      extraído de los primeros 5 caracteres de prd_key, '-' → '_'
        --   - prd_key:     extraído desde el carácter 7 en adelante
        --   - prd_cost:    nulos reemplazados por 0
        --   - prd_line:    'M' → 'Mountain' | 'R' → 'Road' | 'S' → 'Other Sales'
        --                  'T' → 'Touring'  | resto → 'n/a'
        --   - prd_start_dt: casteada a DATE
        --   - prd_end_dt:   derivada con LEAD (día anterior al siguiente inicio del mismo producto)
        -- ------------------------------------------------------------
        SET @start_time = GETDATE();
        PRINT '>> Truncating Table: silver.crm_prd_info';
        TRUNCATE TABLE silver.crm_prd_info;
        PRINT '>> Inserting Data Into: silver.crm_prd_info';
        INSERT INTO silver.crm_prd_info (
            prd_id,
            cat_id,
            prd_key,
            prd_nm,
            prd_cost,
            prd_line,
            prd_start_dt,
            prd_end_dt
        )
        SELECT
            prd_id,
            REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_')  AS cat_id,      -- cat_id normalizado
            SUBSTRING(prd_key, 7, LEN(prd_key))           AS prd_key,     -- clave real del producto
            prd_nm,
            ISNULL(prd_cost, 0)                           AS prd_cost,    -- costo sin nulos
            CASE 
                WHEN UPPER(TRIM(prd_line)) = 'M' THEN 'Mountain'
                WHEN UPPER(TRIM(prd_line)) = 'R' THEN 'Road'
                WHEN UPPER(TRIM(prd_line)) = 'S' THEN 'Other Sales'
                WHEN UPPER(TRIM(prd_line)) = 'T' THEN 'Touring'
                ELSE 'n/a'
            END                                           AS prd_line,
            CAST(prd_start_dt AS DATE)                    AS prd_start_dt,
            -- Fecha fin: día anterior al siguiente prd_start_dt del mismo producto
            CAST(
                DATEADD(DAY, -1,
                    LEAD(prd_start_dt) OVER (PARTITION BY prd_key ORDER BY prd_start_dt)
                )
            AS DATE)                                      AS prd_end_dt
        FROM bronze.crm_prd_info;
        SET @end_time = GETDATE();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + ' seconds';
        PRINT '>> -------------';

        -- ------------------------------------------------------------
        -- silver.crm_sales_details
        -- Transformaciones:
        --   - sls_order_dt / sls_ship_dt / sls_due_dt:
        --       valor = 0 o largo != 8 → NULL | válido → CAST a DATE (formato YYYYMMDD)
        --   - sls_sales:    nulo, <= 0 o != qty * price → recalcular como qty * ABS(price)
        --   - sls_price:    nulo o <= 0 → derivar como sales / qty | negativo → ABS()
        --   - sls_quantity: se usa tal cual (sin problemas detectados)
        -- ------------------------------------------------------------
        SET @start_time = GETDATE();
        PRINT '>> Truncating Table: silver.crm_sales_details';
        TRUNCATE TABLE silver.crm_sales_details;
        PRINT '>> Inserting Data Into: silver.crm_sales_details';
        INSERT INTO silver.crm_sales_details (
            sls_ord_num,
            sls_prd_key,
            sls_cust_id,
            sls_order_dt,
            sls_ship_dt,
            sls_due_dt,
            sls_sales,
            sls_quantity,
            sls_price
        )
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
            -- sls_sales: recalcular si es inválido o no cuadra con qty * price
            CASE 
                WHEN sls_sales IS NULL OR sls_sales <= 0
                  OR sls_sales != sls_quantity * ABS(sls_price) 
                    THEN sls_quantity * ABS(sls_price)
                ELSE sls_sales
            END AS sls_sales,
            sls_quantity,
            -- sls_price: derivar si es inválido; garantizar positivo con ABS()
            CASE 
                WHEN sls_price IS NULL OR sls_price <= 0 
                    THEN sls_sales / NULLIF(sls_quantity, 0)
                ELSE ABS(sls_price)  -- precios negativos se convierten a positivo
            END AS sls_price
        FROM bronze.crm_sales_details;
        SET @end_time = GETDATE();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + ' seconds';
        PRINT '>> -------------';

        -- ============================================================
        -- TABLAS ERP
        -- ============================================================
        PRINT '------------------------------------------------';
        PRINT 'Loading ERP Tables';
        PRINT '------------------------------------------------';

        -- ------------------------------------------------------------
        -- silver.erp_cust_az12
        -- Transformaciones:
        --   - cid:   se elimina el prefijo 'NAS' (registros antiguos) para
        --            alinear el join con crm_cust_info.cst_key
        --   - bdate: fechas futuras → NULL (imposibles biológicamente)
        --            fechas muy antiguas se conservan hasta confirmación del negocio
        --   - gen:   'F'/'FEMALE' → 'Female' | 'M'/'MALE' → 'Male' | resto → 'n/a'
        -- ------------------------------------------------------------
        SET @start_time = GETDATE();
        PRINT '>> Truncating Table: silver.erp_cust_az12';
        TRUNCATE TABLE silver.erp_cust_az12;
        PRINT '>> Inserting Data Into: silver.erp_cust_az12';
        INSERT INTO silver.erp_cust_az12 (
            cid,
            bdate,
            gen
        )
        SELECT
            -- Elimina prefijo 'NAS' de registros antiguos
            CASE
                WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, LEN(cid))
                ELSE cid
            END AS cid,
            -- Fechas futuras son imposibles → NULL
            CASE
                WHEN bdate > GETDATE() THEN NULL
                ELSE bdate
            END AS bdate,
            CASE
                WHEN UPPER(TRIM(gen)) IN ('F', 'FEMALE') THEN 'Female'
                WHEN UPPER(TRIM(gen)) IN ('M', 'MALE')   THEN 'Male'
                ELSE 'n/a'
            END AS gen
        FROM bronze.erp_cust_az12;
        SET @end_time = GETDATE();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + ' seconds';
        PRINT '>> -------------';

        -- ------------------------------------------------------------
        -- silver.erp_loc_a101
        -- Transformaciones:
        --   - cid:   se eliminan los guiones para alinear el join con cst_key
        --   - cntry: 'DE' → 'Germany' | 'US'/'USA' → 'United States'
        --            vacío o NULL → 'n/a' | resto → TRIM(cntry)
        -- ------------------------------------------------------------
        SET @start_time = GETDATE();
        PRINT '>> Truncating Table: silver.erp_loc_a101';
        TRUNCATE TABLE silver.erp_loc_a101;
        PRINT '>> Inserting Data Into: silver.erp_loc_a101';
        INSERT INTO silver.erp_loc_a101 (
            cid,
            cntry
        )
        SELECT
            REPLACE(cid, '-', '') AS cid,  -- elimina guiones para join con cst_key
            CASE
                WHEN TRIM(cntry) = 'DE'           THEN 'Germany'
                WHEN TRIM(cntry) IN ('US', 'USA') THEN 'United States'
                WHEN TRIM(cntry) = '' OR cntry IS NULL THEN 'n/a'
                ELSE TRIM(cntry)
            END AS cntry
        FROM bronze.erp_loc_a101;
        SET @end_time = GETDATE();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + ' seconds';
        PRINT '>> -------------';

        -- ------------------------------------------------------------
        -- silver.erp_px_cat_g1v2
        -- Transformaciones:
        --   - Ninguna: todas las columnas están limpias en Bronze
        --   - Se carga directamente sin modificaciones
        -- ------------------------------------------------------------
        SET @start_time = GETDATE();
        PRINT '>> Truncating Table: silver.erp_px_cat_g1v2';
        TRUNCATE TABLE silver.erp_px_cat_g1v2;
        PRINT '>> Inserting Data Into: silver.erp_px_cat_g1v2';
        INSERT INTO silver.erp_px_cat_g1v2 (
            id,
            cat,
            subcat,
            maintenance
        )
        SELECT
            id,
            cat,
            subcat,
            maintenance
        FROM bronze.erp_px_cat_g1v2;
        SET @end_time = GETDATE();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + ' seconds';
        PRINT '>> -------------';

        SET @batch_end_time = GETDATE();
        PRINT '=========================================='
        PRINT 'Loading Silver Layer is Completed';
        PRINT '   - Total Load Duration: ' + CAST(DATEDIFF(SECOND, @batch_start_time, @batch_end_time) AS NVARCHAR) + ' seconds';
        PRINT '=========================================='

    END TRY
    BEGIN CATCH
        PRINT '=========================================='
        PRINT 'ERROR OCCURRED DURING LOADING SILVER LAYER'
        PRINT 'Error Message: ' + ERROR_MESSAGE();
        PRINT 'Error Number:  ' + CAST(ERROR_NUMBER() AS NVARCHAR);
        PRINT 'Error State:   ' + CAST(ERROR_STATE()  AS NVARCHAR);
        PRINT '=========================================='
    END CATCH
END