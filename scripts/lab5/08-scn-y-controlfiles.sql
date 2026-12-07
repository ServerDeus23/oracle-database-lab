WHENEVER SQLERROR EXIT FAILURE
SET LINESIZE 180 PAGESIZE 100 FEEDBACK OFF VERIFY OFF TAB OFF
COLUMN name FORMAT A65
COLUMN value FORMAT A90
COLUMN status FORMAT A12

PROMPT ===== 1. Reloj logico interno: SCN actual, checkpoint de BD y de ficheros de datos =====
SELECT d.current_scn,
       d.checkpoint_change# AS db_ckpt_scn,
       d.archivelog_change#,
       d.log_mode,
       d.open_mode
FROM v$database d;

SELECT file#, name, checkpoint_change#, checkpoint_time, status
FROM v$datafile_header
ORDER BY con_id, file#;

PROMPT ===== 2. Control files actuales (V$CONTROLFILE y parametro control_files) =====
SELECT status, name, is_recovery_dest_file, block_size, file_size_blks
FROM v$controlfile;

SELECT name, value
FROM v$parameter
WHERE name = 'control_files';

PROMPT ===== 3. Avance del SCN tras una transaccion con COMMIT en FREEPDB1 =====
ALTER SESSION SET CONTAINER = FREEPDB1;
SET SERVEROUTPUT ON FORMAT WRAPPED LINESIZE 180
DECLARE
  v_scn1 NUMBER;
  v_scn2 NUMBER;
BEGIN
  SELECT current_scn INTO v_scn1 FROM v$database;
  INSERT INTO tiendasur.cliente (id_cliente, dni, email, nombre, apellidos, pais, ciudad, fecha_alta)
  VALUES (999999, '00999999Z', 'scn_test@tiendasur.es', 'Test', 'SCN', 'ES', 'Lorca', TRUNC(SYSDATE));
  COMMIT;
  SELECT current_scn INTO v_scn2 FROM v$database;
  DELETE FROM tiendasur.cliente WHERE id_cliente = 999999;
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('SCN antes COMMIT=' || v_scn1 || ' | SCN despues COMMIT=' || v_scn2 || ' | delta=' || (v_scn2 - v_scn1));
END;
/
EXIT
