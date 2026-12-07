# Autopsia de la Arquitectura Oracle Database 26ai (`oralab-26ai`)

## 1. Identidad de la Instancia y Arquitectura Multitenant
- **Instancia:** `FREE` (`STATUS = OPEN`, `DATABASE_STATUS = ACTIVE`, `LOG_MODE = ARCHIVELOG`).
- **Contenedores (`CDB`):**
  - `CON_ID = 1`: `CDB$ROOT` (`READ WRITE`, 4 datafiles, 5 tablespaces).
  - `CON_ID = 2`: `PDB$SEED` (`READ ONLY`, 3 datafiles, 810 MB).
  - `CON_ID = 3`: `FREEPDB1` (`READ WRITE` con `SAVE STATE`, 5 datafiles, 6 tablespaces, 1.076 MB).
- **Seguridad y Observabilidad:**
  - Usuario común `C##OPS_RO` con `SELECT_CATALOG_ROLE`, `CONTAINER_DATA = ALL` y `SELECT ON V_$DIAG_ALERT_EXT`.
  - Esquemas propietarios de negocio (`ADMIN_ACADEMIA`, `ADMIN_CLINICA`, `ADMIN_COMERCIO`, `ADMIN_RRHH`, `ADMIN_FINANZAS`) convertidos a *Schema-Only Accounts* (`NO AUTHENTICATION`).
  - Red endurecida: contenedor `oralab-26ai` publicando exclusivamente `1521/tcp` (puerto `8181` eliminado).

## 2. Memoria (`SGA` / `PGA`) y Rendimiento de Caché / Parse
- **SGA Total:** `1.603.398.928 bytes` (~1,49 GB) repartidos en `Database Buffers` (`855,6 MB`), `Variable Size / Shared Pool` (`738,2 MB`), `Fixed Size` (`5,0 MB`) y `Redo Buffers` (`4,5 MB`).
- **Impacto de Bind Variables (`08-parse-y-pga.sql`):**
  - 1.000 consultas con literales: `1.000 hard parses`, `5.950 ms` de CPU de análisis y `38.891 KB` consumidos en el *Shared Pool*.
  - 1.000 consultas con variable de enlace (`:id`): `1 hard parse`, `0–10 ms` de CPU de análisis y `39 KB` en el *Shared Pool*.
- **PGA (`PGA_AGGREGATE_TARGET = 512 MB`):**
  - Ordenación de 60.000 filas en modo `AUTO`: `OPTIMAL` en memoria (`1.810 KB` usados, `0 KB` en `TEMP`, `340 ms`).
  - Ordenación forzada a `64 KB` manual: `5 PASSES` volcando `2.048 KB` a disco en `TEMP` (`1.340 ms`).

## 3. Procesos en Segundo Plano (`V$BGPROCESS` / Linux)
- Procesos obligatorios verificados en ejecución: `PMON` (`SPID 1475`), `DBW0` (`SPID 1521`), `LGWR` (`SPID 1523`), `CKPT` (`SPID 1525`), `SMON` (`SPID 1527`), `RECO` (`SPID 1533`), `LREG` (`SPID 1535`), `MMON` (`SPID 1541`) y `ARC0` (`SPID 1664`).
- Arquitectura de servidor dedicado (`oracleFREE` / `TNS V1-V3`) con procesos locales *Bequeath* (`LOCAL=YES`) y remotos por *Listener* (`LOCAL=NO`).

## 4. Almacenamiento Físico, Bloques de 8 KB y Filas Migradas
- **Persistencia en volumen `/opt/oracle/oradata`:** 12 datafiles (`3.569 MB`), 2 controlfiles multiplexados (`36 MB`), 3 grupos de online redo logs (`600 MB`) y 3 tempfiles (`124 MB`, excluidos de backups físicos). El ADR (`/opt/oracle/diag`) reside en la capa efímera del contenedor.
- **Anatomía del bloque de `8.192 bytes` (`ACA_ESTUDIANTES`, 20.000 filas):**
  - Factor de bloqueo calculado: `108 filas/bloque` (`186 bloques` teóricos) frente a `244 bloques` reales bajo la *High Water Mark* (media medida de `101 filas/bloque`).
  - Latencias medidas: `12,35 µs` por lectura lógica, `160,1 µs` por lectura física aleatoria (`db file sequential read`) y `381 MB/s` en lectura secuencial multibloque (`db file scattered read`), situando el umbral de rentabilidad de índice frente a *Full Table Scan* en `k/r < 0,15%`.
- **Filas Migradas (`MIGRA` con `PCTFREE 0`):**
  - Tras ampliar el 20% de las filas (1.000 de 5.000), `ANALYZE ... LIST CHAINED ROWS` detectó `1.000` filas migradas (`CHAIN_CNT = 1000`), incrementando `table fetch continued row` en `+200` lecturas lógicas extra y dejando la cabecera original (`fb: --H-----`) apuntando al nuevo bloque (`nrid`).
