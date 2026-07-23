-- =========================================================
-- Script: Creación de Tablas - Capa Silver
-- Proyecto: Data Warehouse
-- Descripción:
-- Este script elimina y recrea las tablas del esquema SILVER.
--
-- La capa SILVER contiene datos:
-- - Limpios (data cleansing)
-- - Estandarizados
-- - Con tipos de datos corregidos
-- - Listos para transformaciones analíticas posteriores
--
-- Mejora respecto a BRONZE:
-- - Conversión de tipos (ej: INT → DATE)
-- - Campos adicionales de auditoría (dwh_create_date)
-- =========================================================

-- Aseguramos contexto correcto
USE DataWarehouse;
GO

-- =========================================================
-- Tabla: silver.crm_cust_info
-- Descripción: Información de clientes depurada desde CRM
-- =========================================================

IF OBJECT_ID('silver.crm_cust_info', 'U') IS NOT NULL
    DROP TABLE silver.crm_cust_info;
GO

CREATE TABLE silver.crm_cust_info (
    cst_id             INT,             -- ID del cliente
    cst_key            NVARCHAR(50),    -- Clave de negocio del cliente
    cst_firstname      NVARCHAR(50),    -- Nombre
    cst_lastname       NVARCHAR(50),    -- Apellido
    cst_marital_status NVARCHAR(50),    -- Estado civil normalizado
    cst_gndr           NVARCHAR(50),    -- Género estandarizado
    cst_create_date    DATE,            -- Fecha de creación (tipo corregido)
    
    dwh_create_date    DATETIME2        -- Fecha de carga al DWH
        DEFAULT GETDATE()
);
GO

-- =========================================================
-- Tabla: silver.crm_prd_info
-- Descripción: Productos CRM con estructura mejorada
-- =========================================================

IF OBJECT_ID('silver.crm_prd_info', 'U') IS NOT NULL
    DROP TABLE silver.crm_prd_info;
GO

CREATE TABLE silver.crm_prd_info (
    prd_id          INT,             -- ID del producto
    cat_id          NVARCHAR(50),    -- ID de categoría (derivado o mapeado)
    prd_key         NVARCHAR(50),    -- Clave del producto
    prd_nm          NVARCHAR(50),    -- Nombre del producto
    prd_cost        INT,             -- Costo
    prd_line        NVARCHAR(50),    -- Línea de producto
    prd_start_dt    DATE,            -- Inicio de vigencia
    prd_end_dt      DATE,            -- Fin de vigencia

    dwh_create_date DATETIME2        -- Fecha de carga al DWH
        DEFAULT GETDATE()
);
GO

-- =========================================================
-- Tabla: silver.crm_sales_details
-- Descripción: Ventas con fechas ya convertidas correctamente
-- =========================================================

IF OBJECT_ID('silver.crm_sales_details', 'U') IS NOT NULL
    DROP TABLE silver.crm_sales_details;
GO

CREATE TABLE silver.crm_sales_details (
    sls_ord_num     NVARCHAR(50), -- Número de orden
    sls_prd_key     NVARCHAR(50), -- Clave de producto
    sls_cust_id     INT,          -- ID del cliente

    sls_order_dt    DATE,         -- Fecha de orden (antes INT en bronze)
    sls_ship_dt     DATE,         -- Fecha de envío
    sls_due_dt      DATE,         -- Fecha de vencimiento

    sls_sales       INT,          -- Monto total
    sls_quantity    INT,          -- Cantidad
    sls_price       INT,          -- Precio unitario

    dwh_create_date DATETIME2     -- Auditoría de carga
        DEFAULT GETDATE()
);
GO

-- =========================================================
-- Tabla: silver.erp_loc_a101
-- Descripción: Ubicación de clientes (ERP)
-- =========================================================

IF OBJECT_ID('silver.erp_loc_a101', 'U') IS NOT NULL
    DROP TABLE silver.erp_loc_a101;
GO

CREATE TABLE silver.erp_loc_a101 (
    cid             NVARCHAR(50), -- ID cliente ERP
    cntry           NVARCHAR(50), -- País estandarizado

    dwh_create_date DATETIME2     -- Fecha de carga
        DEFAULT GETDATE()
);
GO

-- =========================================================
-- Tabla: silver.erp_cust_az12
-- Descripción: Clientes ERP con datos limpios
-- =========================================================

IF OBJECT_ID('silver.erp_cust_az12', 'U') IS NOT NULL
    DROP TABLE silver.erp_cust_az12;
GO

CREATE TABLE silver.erp_cust_az12 (
    cid             NVARCHAR(50), -- ID cliente
    bdate           DATE,         -- Fecha de nacimiento
    gen             NVARCHAR(50), -- Género estandarizado

    dwh_create_date DATETIME2     -- Auditoría
        DEFAULT GETDATE()
);
GO

-- =========================================================
-- Tabla: silver.erp_px_cat_g1v2
-- Descripción: Categorías de productos (ERP)
-- =========================================================

IF OBJECT_ID('silver.erp_px_cat_g1v2', 'U') IS NOT NULL
    DROP TABLE silver.erp_px_cat_g1v2;
GO

CREATE TABLE silver.erp_px_cat_g1v2 (
    id              NVARCHAR(50), -- ID categoría/producto
    cat             NVARCHAR(50), -- Categoría principal
    subcat          NVARCHAR(50), -- Subcategoría
    maintenance     NVARCHAR(50), -- Estado / flag de mantenimiento

    dwh_create_date DATETIME2     -- Fecha de carga
        DEFAULT GETDATE()
);
GO

-- =========================================================
-- Fin del script
-- =========================================================