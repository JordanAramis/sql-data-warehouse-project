-- =========================================================
-- Script: Carga de Datos - Capa Bronze
-- Procedimiento: bronze.load_bronze
-- Proyecto: Data Warehouse
-- Autor: [Tu nombre]
-- Fecha: [Fecha]
-- Descripción:
-- Este procedimiento almacena la lógica de carga (ingestión)
-- de datos hacia la capa BRONZE desde archivos CSV.
--
-- Características:
-- - Carga completa (FULL LOAD) mediante TRUNCATE + BULK INSERT
-- - Separación por fuente (CRM / ERP)
-- - Medición de tiempos por tabla y total
-- - Manejo de errores con TRY/CATCH
--
-- Nota:
-- La capa BRONZE contiene datos crudos (raw), sin transformación.
-- =========================================================

CREATE OR ALTER PROCEDURE bronze.load_bronze 
AS
BEGIN
    -- =====================================================
    -- DECLARACIÓN DE VARIABLES
    -- =====================================================
    DECLARE 
        @start_time DATETIME,        -- Inicio de carga por tabla
        @end_time DATETIME,          -- Fin de carga por tabla
        @batch_start_time DATETIME,  -- Inicio total del proceso
        @batch_end_time DATETIME;    -- Fin total del proceso

    BEGIN TRY

        -- =================================================
        -- INICIO DEL PROCESO GENERAL
        -- =================================================
        SET @batch_start_time = GETDATE();

        PRINT '================================================';
        PRINT 'INICIO CARGA CAPA BRONZE';
        PRINT '================================================';

        -- =================================================
        -- CARGA DE DATOS - CRM
        -- =================================================
        PRINT '------------------------------------------------';
        PRINT 'CARGANDO TABLAS CRM';
        PRINT '------------------------------------------------';

        -- ================================================
        -- Tabla: bronze.crm_cust_info
        -- Descripción: Información de clientes desde CRM
        -- ================================================
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: bronze.crm_cust_info';
        -- TRUNCATE elimina todos los datos de forma rápida
        TRUNCATE TABLE bronze.crm_cust_info;

        PRINT '>> Inserting Data Into: bronze.crm_cust_info';
        -- BULK INSERT carga datos desde archivo CSV
        BULK INSERT bronze.crm_cust_info
        FROM 'aqui pegar la ruta de files\source_crm\cust_info.csv'
        WITH (
            FIRSTROW = 2,              -- Omite cabecera
            FIELDTERMINATOR = ',',     -- Separador de columnas
            TABLOCK                    -- Mejora rendimiento en carga masiva
        );

        SET @end_time = GETDATE();
        PRINT '>> Load Duration: ' 
              + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) 
              + ' seconds';
        PRINT '>> ------------------------------------------';


        -- ================================================
        -- Tabla: bronze.crm_prd_info
        -- Descripción: Información de productos CRM
        -- ================================================
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: bronze.crm_prd_info';
        TRUNCATE TABLE bronze.crm_prd_info;

        PRINT '>> Inserting Data Into: bronze.crm_prd_info';
        BULK INSERT bronze.crm_prd_info
        FROM 'aqui pegar la ruta de files\source_crm\prd_info.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @end_time = GETDATE();
        PRINT '>> Load Duration: ' 
              + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) 
              + ' seconds';
        PRINT '>> ------------------------------------------';


        -- ================================================
        -- Tabla: bronze.crm_sales_details
        -- Descripción: Detalle de ventas CRM
        -- ================================================
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: bronze.crm_sales_details';
        TRUNCATE TABLE bronze.crm_sales_details;

        PRINT '>> Inserting Data Into: bronze.crm_sales_details';
        BULK INSERT bronze.crm_sales_details
        FROM 'aqui pegar la ruta de files\source_crm\sales_details.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @end_time = GETDATE();
        PRINT '>> Load Duration: ' 
              + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) 
              + ' seconds';
        PRINT '>> ------------------------------------------';


        -- =================================================
        -- CARGA DE DATOS - ERP
        -- =================================================
        PRINT '------------------------------------------------';
        PRINT 'CARGANDO TABLAS ERP';
        PRINT '------------------------------------------------';

        -- ================================================
        -- Tabla: bronze.erp_loc_a101
        -- Descripción: Ubicación de clientes
        -- ================================================
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: bronze.erp_loc_a101';
        TRUNCATE TABLE bronze.erp_loc_a101;

        PRINT '>> Inserting Data Into: bronze.erp_loc_a101';
        BULK INSERT bronze.erp_loc_a101
        FROM 'aqui pegar la ruta de files\source_erp\loc_a101.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @end_time = GETDATE();
        PRINT '>> Load Duration: ' 
              + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) 
              + ' seconds';
        PRINT '>> ------------------------------------------';


        -- ================================================
        -- Tabla: bronze.erp_cust_az12
        -- Descripción: Clientes ERP
        -- ================================================
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: bronze.erp_cust_az12';
        TRUNCATE TABLE bronze.erp_cust_az12;

        PRINT '>> Inserting Data Into: bronze.erp_cust_az12';
        BULK INSERT bronze.erp_cust_az12
        FROM 'aqui pegar la ruta de files\source_erp\cust_az12.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @end_time = GETDATE();
        PRINT '>> Load Duration: ' 
              + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) 
              + ' seconds';
        PRINT '>> ------------------------------------------';


        -- ================================================
        -- Tabla: bronze.erp_px_cat_g1v2
        -- Descripción: Categorías de productos
        -- ================================================
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: bronze.erp_px_cat_g1v2';
        TRUNCATE TABLE bronze.erp_px_cat_g1v2;

        PRINT '>> Inserting Data Into: bronze.erp_px_cat_g1v2';
        BULK INSERT bronze.erp_px_cat_g1v2
        FROM 'aqui pegar la ruta de files\source_erp\px_cat_g1v2.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @end_time = GETDATE();
        PRINT '>> Load Duration: ' 
              + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) 
              + ' seconds';
        PRINT '>> ------------------------------------------';


        -- =================================================
        -- FIN DEL PROCESO
        -- =================================================
        SET @batch_end_time = GETDATE();

        PRINT '================================================';
        PRINT 'CARGA COMPLETADA - CAPA BRONZE';
        PRINT 'Duración total: ' 
              + CAST(DATEDIFF(SECOND, @batch_start_time, @batch_end_time) AS NVARCHAR) 
              + ' segundos';
        PRINT '================================================';

    END TRY
    BEGIN CATCH
        -- =================================================
        -- MANEJO DE ERRORES
        -- =================================================
        PRINT '================================================';
        PRINT 'ERROR DURANTE LA CARGA DE LA CAPA BRONZE';
        PRINT 'Mensaje: ' + ERROR_MESSAGE();
        PRINT 'Código: ' + CAST(ERROR_NUMBER() AS NVARCHAR);
        PRINT 'Estado: ' + CAST(ERROR_STATE() AS NVARCHAR);
        PRINT '================================================';
    END CATCH
END;

--exec bronze.load_bronze