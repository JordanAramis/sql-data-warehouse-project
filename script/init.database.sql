-- =========================================================
-- Script: Creación de Base de Datos y Esquemas
-- Proyecto: Data Warehouse
-- Descripción:
-- Este script elimina la base de datos si existe, la recrea
-- y define los esquemas bajo la arquitectura Medallion
-- (bronze, silver, gold).
-- =========================================================

-- Cambiamos el contexto a la base de datos 'master'
-- ya que no se puede eliminar una BD estando conectado a ella
USE master;
GO

-- Validamos si existe la base de datos 'DataWarehouse'
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'DataWarehouse')
BEGIN
    -- Forzamos la BD a modo SINGLE_USER:
    -- solo permite una conexión activa
    -- necesario para poder eliminarla
    ALTER DATABASE DataWarehouse 
    SET SINGLE_USER 
    WITH ROLLBACK IMMEDIATE; 
    -- ROLLBACK IMMEDIATE:
    -- cierra todas las conexiones activas
    -- y cancela transacciones en curso inmediatamente

    -- Eliminamos la base de datos
    DROP DATABASE DataWarehouse;
END;
GO

-- Creamos una nueva base de datos desde cero
CREATE DATABASE DataWarehouse;
GO

-- Cambiamos el contexto a la nueva base de datos
USE DataWarehouse;
GO

-- =========================================================
-- Creación de esquemas (Arquitectura Medallion)
-- =========================================================

-- Esquema BRONZE:
-- Contiene datos crudos (raw) tal como llegan de la fuente
-- No se aplican transformaciones significativas
CREATE SCHEMA bronze;
GO

-- Esquema SILVER:
-- Contiene datos limpios y transformados
-- Se aplican reglas de negocio, validaciones y estandarización
CREATE SCHEMA silver;
GO

-- Esquema GOLD:
-- Contiene datos listos para análisis y consumo
-- Incluye modelos dimensionales, agregaciones y métricas
CREATE SCHEMA gold;
GO

-- =========================================================
-- Fin del script
-- =========================================================