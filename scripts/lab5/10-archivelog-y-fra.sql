WHENEVER SQLERROR EXIT FAILURE
SET LINESIZE 180 PAGESIZE 100 FEEDBACK OFF VERIFY OFF TAB OFF
COLUMN name FORMAT A65
COLUMN value FORMAT A80

PROMPT ===== 1. Estado de ARCHIVELOG y Fast Recovery Area (FRA) =====
SELECT log_mode, flashback_on, force_logging
FROM v$database;

SELECT name, value
FROM v$parameter
WHERE name IN ('db_recovery_file_dest', 'db_recovery_file_dest_size', 'log_archive_dest_1')
ORDER BY name;

SELECT name,
       ROUND(space_limit/1048576) AS limit_mb,
       ROUND(space_used/1048576, 1) AS used_mb,
       ROUND(space_reclaimable/1048576, 1) AS reclaimable_mb,
       number_of_files
FROM v$recovery_file_dest;

SELECT file_type, percent_space_used, percent_space_reclaimable, number_of_files
FROM v$recovery_area_usage
ORDER BY file_type;

PROMPT ===== 2. Forzar archivado y comprobar archived redo logs generados =====
ALTER SYSTEM ARCHIVE LOG CURRENT;

SELECT sequence#, name, ROUND(blocks * block_size / 1048576, 1) AS mb, first_change#, next_change#, archived, status
FROM v$archived_log
WHERE standby_dest = 'NO'
ORDER BY sequence# DESC
FETCH FIRST 5 ROWS ONLY;
EXIT
