-- =========================================================
-- Script: Creación de Tablas en Esquema BRONZE
-- Proyecto: Data Warehouse
-- Descripción:
-- Este script elimina y recrea las tablas del esquema bronze.
-- Estas tablas almacenan datos crudos (raw) provenientes de
-- diferentes fuentes (CRM y ERP) sin transformaciones.
-- =========================================================

-- Nos aseguramos de estar en la base de datos correcta
USE DataWarehouse;
GO

-- =========================================================
-- Tabla: crm_cust_info (Información de clientes - CRM)
-- =========================================================

-- Eliminamos la tabla si ya existe
IF OBJECT_ID('bronze.crm_cust_info', 'U') IS NOT NULL
    DROP TABLE bronze.crm_cust_info;
GO

-- Creamos la tabla de clientes
CREATE TABLE bronze.crm_cust_info (
    cst_id             INT,             -- ID del cliente
    cst_key            NVARCHAR(50),    -- Clave única del cliente (sistema origen)
    cst_firstname      NVARCHAR(50),    -- Nombre
    cst_lastname       NVARCHAR(50),    -- Apellido
    cst_marital_status NVARCHAR(50),    -- Estado civil
    cst_gndr           NVARCHAR(50),    -- Género
    cst_create_date    DATE             -- Fecha de creación del cliente
);
GO

-- =========================================================
-- Tabla: crm_prd_info (Información de productos - CRM)
-- =========================================================

-- Eliminamos la tabla si ya existe
IF OBJECT_ID('bronze.crm_prd_info', 'U') IS NOT NULL
    DROP TABLE bronze.crm_prd_info;
GO

-- Creamos la tabla de productos
CREATE TABLE bronze.crm_prd_info (
    prd_id        INT,              -- ID del producto
    prd_key       NVARCHAR(50),     -- Clave del producto (sistema origen)
    prd_nm        NVARCHAR(50),     -- Nombre del producto
    prd_cost      INT,              -- Costo del producto
    prd_line      NVARCHAR(50),     -- Línea o categoría del producto
    prd_start_dt  DATE,             -- Fecha de inicio de vigencia
    prd_end_dt    DATE              -- Fecha de fin de vigencia
);
GO

-- =========================================================
-- Tabla: crm_sales_details (Detalle de ventas - CRM)
-- =========================================================

-- Eliminamos la tabla si ya existe
IF OBJECT_ID('bronze.crm_sales_details', 'U') IS NOT NULL
    DROP TABLE bronze.crm_sales_details;
GO

-- Creamos la tabla de ventas
CREATE TABLE bronze.crm_sales_details (
    sls_ord_num   NVARCHAR(50), -- Número de orden
    sls_prd_key   NVARCHAR(50), -- Clave del producto
    sls_cust_id   INT,          -- ID del cliente
    sls_order_dt  INT,          -- Fecha de orden (formato entero, probablemente YYYYMMDD)
    sls_ship_dt   INT,          -- Fecha de envío (formato entero)
    sls_due_dt    INT,          -- Fecha de vencimiento (formato entero)
    sls_sales     INT,          -- Monto total de venta
    sls_quantity  INT,          -- Cantidad vendida
    sls_price     INT           -- Precio unitario
);
GO

-- =========================================================
-- Tabla: erp_cust_az12 (Clientes - ERP)
-- =========================================================

-- Eliminamos la tabla si ya existe
IF OBJECT_ID('bronze.erp_cust_az12', 'U') IS NOT NULL
    DROP TABLE bronze.erp_cust_az12;
GO

-- Creamos tabla de clientes provenientes de ERP
CREATE TABLE bronze.erp_cust_az12(
    cid   NVARCHAR(50), -- ID del cliente en ERP
    bdate DATE,         -- Fecha de nacimiento
    gen   NVARCHAR(50)  -- Género
);
GO

-- =========================================================
-- Tabla: loc_a101 (Ubicación de clientes)
-- =========================================================

-- Eliminamos la tabla si ya existe
IF OBJECT_ID('bronze.erp_loc_a101', 'U') IS NOT NULL
    DROP TABLE bronze.erp_loc_a101;
GO

-- Creamos tabla de localización
CREATE TABLE bronze.erp_loc_a101(
    cid   NVARCHAR(50), -- ID del cliente
    cntry NVARCHAR(50)  -- País
);
GO

-- =========================================================
-- Tabla: px_cat_g1v2 (Categoría de productos)
-- =========================================================

-- Eliminamos la tabla si ya existe
IF OBJECT_ID('bronze.erp_px_cat_g1v2', 'U') IS NOT NULL
    DROP TABLE bronze.erp_px_cat_g1v2;
GO

-- Creamos tabla de categorías
CREATE TABLE bronze.erp_px_cat_g1v2(
    id          NVARCHAR(50), -- ID del producto o categoría
    cat         NVARCHAR(50), -- Categoría principal
    subcat      NVARCHAR(50), -- Subcategoría
    maintenance NVARCHAR(50)  -- Indicador de mantenimiento / estado
);
GO

-- =========================================================
-- Fin del script
-- =========================================================