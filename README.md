# 📌 Data Warehouse & Proyecto de Analítica – SQL Server

Bienvenido a mi Proyecto de Data Warehouse y Analítica 🚀  

Este proyecto demuestra el diseño e implementación de un Data Warehouse moderno utilizando SQL Server, siguiendo los principios de la Arquitectura Medallion (capas Bronze, Silver y Gold).

El objetivo de este proyecto de portafolio es evidenciar mi transición de Data Analyst a Data Engineer, aplicando procesos ETL, modelado de datos y generación de reportes analíticos orientados al negocio.

---

## 🏗 Arquitectura de Datos

El diagrama de arquitectura y el flujo de datos completo están documentados en
[`1-Arquitectura_Project.drawio`](1-Arquitectura_Project.drawio) y
[`2-DATA FLOW DIAGRAM.drawio`](2-DATA%20FLOW%20DIAGRAM.drawio) (abrir con [draw.io](https://app.diagrams.net/)).

El proyecto sigue el enfoque de Arquitectura Medallion:

### 🟤 Capa Bronze
Almacena datos crudos provenientes de sistemas ERP y CRM (archivos CSV), cargados en SQL Server sin transformaciones estructurales complejas, mediante un stored procedure T-SQL (`TRUNCATE` + `BULK INSERT`).

### ⚪ Capa Silver
Aplica procesos de limpieza, estandarización y transformación (deduplicación, normalización de texto, mapeo de códigos, corrección de fechas y montos) para garantizar calidad, consistencia e integridad de los datos, mediante un stored procedure T-SQL.

### 🟡 Capa Gold
Contiene datos listos para el negocio, modelados bajo un esquema dimensional (Star Schema) mediante vistas SQL (no tablas) que combinan las tablas ya limpias de Silver — optimizado para consultas analíticas y reporting desde Power BI.

### 🧭 Orquestación
El notebook [`orquestador_dwh.ipynb`](orquestador_dwh.ipynb) ejecuta en orden los `EXEC` de Bronze y Silver (Gold no necesita carga: son vistas que se recalculan solas al consultarlas).

---

## 🔀 Diagrama de Flujo

```mermaid
flowchart LR
    subgraph Fuentes["Fuentes de datos"]
        CRM[("CSVs CRM")]
        ERP[("CSVs ERP")]
    end

    subgraph Bronze["🟤 BRONZE"]
        BP["bronze.load_bronze\n(TRUNCATE + BULK INSERT)"]
        BT[("bronze.*")]
    end

    subgraph Silver["⚪ SILVER"]
        SP["silver.load_silver"]
        ST[("silver.*")]
    end

    subgraph Gold["🟡 GOLD (vistas)"]
        GV[("gold.dim_customers\ngold.dim_products\ngold.fact_sales")]
    end

    PBI[["Power BI"]]
    ORCH["orquestador_dwh.ipynb"]

    CRM --> BP
    ERP --> BP
    BP --> BT
    BT --> SP
    SP --> ST
    ST --> GV
    GV --> PBI

    ORCH -.EXEC.-> BP
    ORCH -.EXEC.-> SP
```

---

## 📖 Descripción General del Proyecto

Este proyecto incluye:

- Diseño de una arquitectura de Data Warehouse escalable  
- Desarrollo de pipelines ETL en SQL  
- Implementación de validaciones de calidad de datos  
- Construcción de modelos dimensionales (Star Schema)  
- Desarrollo de reportes analíticos basados en SQL  

---

## 🎯 Enfoque Profesional

Este repositorio refleja mi experiencia y dirección profesional hacia:

- Desarrollo avanzado en SQL  
- Fundamentos sólidos en Data Engineering  
- Diseño y automatización de procesos ETL  
- Modelado dimensional (Star Schema)  
- Analítica orientada a la toma de decisiones  

---

## 🚀 Alcance del Proyecto

### Construcción del Data Warehouse

**Objetivo:**  
Desarrollar un Data Warehouse estructurado que consolide información de ventas y permita análisis estratégicos.

**Alcance funcional:**

- Ingesta de datos desde sistemas ERP y CRM (archivos CSV)  
- Limpieza y transformación de datos  
- Integración en un modelo analítico unificado  
- Enfoque en el dataset más reciente (sin historización)  
- Documentación clara para perfiles técnicos y de negocio  

---

### Analítica y Reportes

Se desarrollan análisis en SQL para generar insights sobre:

- Comportamiento de clientes  
- Desempeño de productos  
- Tendencias de ventas  

Estos análisis permiten respaldar decisiones basadas en datos dentro del área comercial.

---

## 📂 Estructura del Repositorio

```bash
02-PROYECTO DWH/
│
├── files/
│   ├── source_crm/                   # CSVs de origen CRM (cust_info, prd_info, sales_details)
│   └── source_erp/                   # CSVs de origen ERP (CUST_AZ12, LOC_A101, PX_CAT_G1V2)
│
├── script/
│   ├── init.database.sql             # Crea la base de datos y los esquemas bronze/silver/gold
│   ├── 1-bronze/
│   │   ├── ddl_bronze.sql            # Crea las tablas bronze
│   │   └── proc_load_bronze.sql      # Stored procedure de carga bronze (BULK INSERT)
│   ├── 2-silver/                     # Exploración (inv_), DDL y stored procedure de carga transformada
│   └── 3-gold/                       # Exploración (inv_) y vistas del modelo dimensional
│
├── orquestador_dwh.ipynb             # Notebook: ejecuta bronze.load_bronze y silver.load_silver en orden
├── 1-Arquitectura_Project.drawio     # Diagrama de arquitectura
├── 2-DATA FLOW DIAGRAM.drawio        # Diagrama de flujo de datos
├── PROYECTO DWH.pbix                 # Dashboard Power BI (consume la capa gold)
├── contexto del proyecto .txt        # Notas de contexto y metodología de trabajo
└── README.md
```

---

## ⚙️ Requisitos previos

- SQL Server (local o remoto) con acceso para crear bases de datos.
- [Driver ODBC 18 para SQL Server](https://learn.microsoft.com/sql/connect/odbc/download-odbc-driver-for-sql-server) instalado (lo usa `orquestador_dwh.ipynb`).
- Python 3.10+ con `pyodbc` instalado (`pip install pyodbc`) — solo si vas a usar el notebook orquestador.

---

## ▶️ Cómo ejecutar

Orden de ejecución sobre tu instancia de SQL Server:

1. `script/init.database.sql` — crea la base `DataWarehouse` y los esquemas.
2. `script/1-bronze/ddl_bronze.sql` — crea las tablas bronze.
3. `script/1-bronze/proc_load_bronze.sql` — **antes de ejecutarlo**, reemplazá en cada
   `BULK INSERT ... FROM 'aqui pegar la ruta de files\...'` la ruta de ejemplo por la ruta
   real a la carpeta `files/` en tu máquina (BULK INSERT lee el archivo desde el disco del
   servidor SQL Server, por eso necesita una ruta absoluta válida en ese servidor). Después
   ejecutá el script para crear el procedimiento y corré `EXEC bronze.load_bronze;`.
4. `script/2-silver/7-ddl_silver.sql` — crea las tablas silver.
5. `script/2-silver/8.proc_load_silver.sql` — crea el procedimiento; ejecutalo con
   `script/2-silver/9.exec.sql` (`EXEC silver.load_silver;`).
6. `script/3-gold/ddl_gold.sql` — crea las vistas gold (star schema), listas para Power BI.

**Alternativa:** una vez creados los objetos (pasos 1, 2, 4 y 6, que solo se corren una vez),
podés repetir las cargas de datos (pasos 3 y 5 juntos) abriendo
[`orquestador_dwh.ipynb`](orquestador_dwh.ipynb): ajustá `SERVER` y `DRIVER` en la primera
celda de código según tu instancia, y corré las celdas en orden — ejecuta
`bronze.load_bronze` y `silver.load_silver` y muestra los mensajes de SQL Server.

---

## 👤 Sobre mí

Soy **Jordan Aramis**, Data Analyst con experiencia en diseño y automatización de procesos ETL, desarrollo en SQL y modelado de datos orientado a la toma de decisiones estratégicas.

Me especializo en estructuración de datos, optimización de consultas y construcción de soluciones analíticas robustas que garantizan calidad, consistencia e integridad de la información.

Actualmente me encuentro evolucionando hacia el rol de **Data Engineer**, enfocándome en:

- Diseño e implementación de Data Warehouses
- Modelado dimensional (Star Schema)
- Arquitecturas de datos escalables (Medallion Architecture)
- Orquestación y automatización de pipelines ETL
- Soluciones en la nube con Azure

📫 Email: jordanaramis97@gmail.com  
🔗 LinkedIn: https://www.linkedin.com/in/jordanaramis-data/  

---

## 🛡 Licencia

Este proyecto está bajo la licencia MIT.
