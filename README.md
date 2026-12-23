# SGIR: Sistema de Gestión de Infraestructura y Respaldos

Repositorio de la **capa de datos, esquemas SQL y entorno de contenedores** de SGIR, diseñado para la administración y monitoreo SRE **agentless** (no invasivo) de infraestructura heterogénea (servidores Linux y motores RDBMS/NoSQL) mediante SSH y drivers nativos.

---

## 1. Stack Tecnológico

* **Base de Datos Core:** PostgreSQL 16 (`postgres:16-alpine`) — inventario CMDB, métricas, alertas, respaldos y bitácora de auditoría.
* **Backend (`sgir_backend`):** Python 3.14, FastAPI, SQLAlchemy, Alembic, UV, Paramiko (SSH/SFTP), PyMySQL, PyMongo, `python-oracledb`, Fernet (cifrado de credenciales) y WeasyPrint (reportes PDF).
* **Frontend (`sgir_frontend`):** React 19, TypeScript, Vite, Material UI, Zustand, Nginx unprivileged (reverse proxy `/api/` → backend).
* **Orquestación:** Podman / Podman Compose (compatible con Docker Compose y SELinux Enforcing mediante etiquetas `:Z` / `:z`).

---

## 2. Estructura de `bd/`

```text
bd/
├── docker-compose.yml            # Stack principal: PostgreSQL + Backend + Frontend
├── docker-compose.monitoreo.yml  # Laboratorio de simulación (servidores y BDs objetivo)
├── .env.example                  # Plantilla de variables de entorno
├── init/                         # Scripts SQL de inicialización de PostgreSQL Core
│   ├── 01_modelo_fisico.sql      # Esquema físico, índices y restricciones
│   ├── 02_seed.sql               # Catálogos base idempotentes
│   └── 03_init.sql               # Semilla opcional de inventario del laboratorio
├── monitoreo/                    # Scripts de inicialización de contenedores simulados
│   ├── mysql5/
│   ├── mysql8/
│   ├── oracle/
│   ├── mongodb/
│   ├── ubuntu_stable/
│   └── fedora_latest/
└── scripts/
    └── register_oracle_user.py   # Utilidad auxiliar para registro de usuario Oracle
```

---

## 3. Levantamiento del Stack (Podman / Docker Compose)

### A. Stack Principal (`bd/docker-compose.yml`)

```bash
cd bd
cp .env.example .env   # Ajustar contraseñas y SECRET_KEY si aplica
podman compose up -d --build
```

| Servicio | Contenedor | Imagen | Puerto | Propósito |
| :--- | :--- | :--- | :---: | :--- |
| **db** | `sgir_postgres` | `docker.io/library/postgres:16-alpine` | `5432` | Almacén maestro de SGIR (CMDB, métricas, alertas y auditoría). |
| **backend** | `sgir_backend` | `localhost/sgir-backend:latest` | `8000` | API REST FastAPI, scheduler de monitoreo y generación de reportes PDF/CSV. |
| **frontend** | `sgir_frontend` | `localhost/sgir-frontend:latest` | `8080` | SPA React servida por Nginx con proxy `/api/` hacia `backend:8000`. |

### B. Laboratorio de Simulación (`bd/docker-compose.monitoreo.yml`)

Conecta servidores y motores de prueba a la misma red `sgir_monitoreo_net` para validar monitoreo en vivo, descubrimiento de inventario y respaldos:

```bash
cd bd
# Levantar nodos ligeros (MySQL 5/8, MongoDB y nodos SSH Linux)
podman compose -f docker-compose.monitoreo.yml up -d mysql5 mysql8 mongodb ssh_server ubuntu_stable fedora_latest

# Opcional: levantar también Oracle XE 21c / 12c (imágenes pesadas)
podman compose -f docker-compose.monitoreo.yml up -d oracle21c
```

| Servicio | Contenedor | Imagen | Puerto Host | Propósito |
| :--- | :--- | :--- | :---: | :--- |
| **mysql5** | `sgir_mysql5` | `mysql:5.7` | `3305` | Pruebas de motor legacy (`sgir_db_5`). |
| **mysql8** | `sgir_mysql8` | `mysql:8.0` | `3308` | Motor moderno con Performance Schema (`sgir_db_8`). |
| **oracle21c** | `sgir_oracle21c` | `oracle/database/express:21.3.0-xe` | `1521` | Oracle 21c XE (`XEPDB1`). |
| **oracle12c** | `sgir_oracle12c` | `konnecteam/docker-oracle-12c:sequelize` | `1522` | Oracle 12c legacy. |
| **mongodb** | `sgir_mongodb` | `mongo:latest` | `27017` | NoSQL pre-cargado con 50 BDs (`mi_base_1`..`mi_base_50`). |
| **ssh_server** | `sgir_ssh_server` | `lscr.io/linuxserver/openssh-server:latest` | `2222` | Servidor OpenSSH genérico. |
| **ubuntu_stable** | `sgir_ubuntu_stable` | `ubuntu:22.04` | `2223` | Nodo Linux con SSH, `cron` y archivos de respaldo simulados. |
| **fedora_latest** | `sgir_fedora_latest` | `fedora:latest` | `2224` | Nodo Fedora con SSH, `cronie` y respaldos simulados (puerto `2224` para Podman rootless). |

---

## 4. Credenciales del Laboratorio de Simulación

Configuradas siguiendo el **Principio de Menor Privilegio** en `bd/monitoreo/`:

* **MySQL 5.7 (`3305`) y MySQL 8.0 (`3308`):** `sgir_monitoreo` / `123Nokia$` (`SELECT`, `PROCESS`, `SHOW DATABASES`, `performance_schema`).
* **MongoDB (`27017`, authSource `admin`):** `sgir_monitoreo` / `123Nokia$` (roles `clusterMonitor`, `readAnyDatabase`).
* **Oracle 21c XE (`1521`, PDB `XEPDB1`):** `sgir_monitoreo` / `12312300` (`CREATE SESSION`, `SELECT_CATALOG_ROLE`, vistas `v$_*` y `dba_*`).
* **Servidores SSH (`2222`, `2223`, `2224`):** `sgir_user` / `sgir_pass` (sobreescribible en `bd/.env`).

---

## 5. Matriz de Monitoreo SRE (Golden Signals)

* **Infraestructura Base (SSH):** Uso de CPU, Load Average, RAM/Swap, uso de particiones (`/`, `/var/backups`, etc.) y conectividad del host.
* **MySQL (5.7 / 8.0):** Uptime, conexiones activas vs. máximas, queries lentas/bloqueadas, Buffer Pool Hit Ratio y tamaño de bases de datos.
* **Oracle (12c / 21c XE):** Estado de instancia/PDB, uso de Tablespaces (%), sesiones activas y objetos inválidos.
* **MongoDB:** `serverStatus`, operaciones (insert/query/update), conexiones, eficiencia de cache/oplog y tamaño por base de datos.

---

**Nota de Seguridad:** Todas las contraseñas de infraestructura almacenadas en `Credencial_Acceso` se cifran con **Fernet** en el backend antes de persistirse en PostgreSQL, y los eventos operativos quedan registrados en la bitácora de auditoría.
