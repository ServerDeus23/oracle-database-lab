# Bitácora Lab 3 — Instalación y verificación del entorno base Oracle (`oralab-26ai`)

- **Rama:** `chore/3-install-oracle-environment` (Refs #3)
- **Sistema anfitrión:** Ubuntu 24.04.5 LTS sobre WSL 2 (`x86_64`)
- **Motor de contenedores:** Docker Engine 29.1.3
- **Imagen base:** `container-registry.oracle.com/database/free:latest` (`sha256:f988b0c04c4c386cd306a2a914c0d7a9702d83acc31b064a28ad8eb6278a8fba`)
- **Contenedor y volumen:** `oralab-26ai` / `oralab-26ai-data`
- **Servicios:** CDB `FREE`, PDB `FREEPDB1` (puerto `1521`), ORDS / SQL Developer Web (`http://localhost:8181/ords/alumno/_sdw/`)
- **Esquemas creados:** `ALUMNO`, `ADMIN_ACADEMIA`, `ADMIN_CLINICA`, `ADMIN_RETAIL`, `ADMIN_LOGISTICA`, `ADMIN_FINTECH`

## Resumen de evidencias registradas
- `docs/bitacora/evidencia/script/`: logs de requisitos (`01`), Docker (`02`, `03`), descarga de imagen (`04`), creación y arranque del contenedor (`05`, `06`), Java/SQLcl (`09`), instalación/arranque de ORDS (`12`) y verificación final (`13`).
- `docs/bitacora/evidencia/spool/`: pruebas de conexión `sqlplus` (`07`), migraciones `V000` y `V001` (`08`), primera conexión `SQLcl` (`10`) y habilitación de esquema `ALUMNO` en ORDS (`12`).
- `docs/bitacora/evidencia/capturas/`: captura de acceso a SQL Developer Web (`12`).
