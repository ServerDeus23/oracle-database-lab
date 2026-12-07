WHENEVER SQLERROR EXIT FAILURE
SET LINESIZE 180 PAGESIZE 100 FEEDBACK OFF VERIFY OFF TAB OFF
COLUMN name FORMAT A55
COLUMN value FORMAT A40
COLUMN status FORMAT A15

PROMPT ===== 1. Estado de CDB, PDBs y modo ARCHIVELOG =====
SELECT name, open_mode, log_mode, flashback_on, current_scn
FROM v$database;

SELECT name, open_mode, restricted
FROM v$pdbs
ORDER BY name;

PROMPT ===== 2. Salud de Control Files y Online Redo Logs multiplexados =====
SELECT COUNT(*) AS controlfiles_activos
FROM v$controlfile
WHERE status IS NULL;

SELECT l.group#, l.members, l.status, ROUND(l.bytes/1048576) AS mb,
       COUNT(CASE WHEN f.status IS NULL THEN 1 END) AS miembros_ok
FROM v$log l JOIN v$logfile f ON l.group# = f.group#
GROUP BY l.group#, l.members, l.status, l.bytes
ORDER BY l.group#;

PROMPT ===== 3. Ocupacion de Fast Recovery Area (FRA) =====
SELECT name,
       ROUND(space_limit/1048576) AS limit_mb,
       ROUND(space_used/1048576, 1) AS used_mb,
       ROUND((space_used/space_limit)*100, 1) AS pct_used,
       ROUND(space_reclaimable/1048576, 1) AS reclaimable_mb
FROM v$recovery_file_dest;

PROMPT ===== 4. Integridad de Datafiles, Tablespaces e Indices de TIENDASUR =====
ALTER SESSION SET CONTAINER = FREEPDB1;
SELECT tablespace_name, status, contents
FROM dba_tablespaces
WHERE tablespace_name IN ('SYSTEM', 'SYSAUX', 'UNDOTBS1', 'TEMP', 'USERS', 'TBS_TIENDASUR')
ORDER BY tablespace_name;

SELECT COUNT(*) AS datafiles_offline_o_recover
FROM v$recover_file;

SELECT status, COUNT(*) AS total_indices
FROM dba_indexes
WHERE owner = 'TIENDASUR'
GROUP BY status;

SELECT (SELECT COUNT(*) FROM tiendasur.cliente) AS clientes,
       (SELECT COUNT(*) FROM tiendasur.pedido) AS pedidos
FROM dual;
EXIT
