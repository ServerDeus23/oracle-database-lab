WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = FREEPDB1;
SET SERVEROUTPUT ON FORMAT WRAPPED LINESIZE 180
SET LINESIZE 180 PAGESIZE 100 FEEDBACK OFF VERIFY OFF TAB OFF
COLUMN name FORMAT A45
COLUMN value FORMAT A40

PROMPT ===== 1. Configuracion de UNDO y estadisticas de retencion =====
SELECT name, value
FROM v$parameter
WHERE name IN ('undo_management', 'undo_tablespace', 'undo_retention')
ORDER BY name;

SELECT tablespace_name, status, ROUND(SUM(bytes)/1048576, 1) AS mb
FROM dba_undo_extents
GROUP BY tablespace_name, status
ORDER BY status;

PROMPT ===== 2. Consistencia de lectura multiversion (MVCC sin bloqueos de lectura) =====
DECLARE
  v_scn_inicio NUMBER;
  v_imp_orig   NUMBER;
  v_imp_cursor NUMBER;
  v_imp_actual NUMBER;
  SYS_REF      SYS_REFCURSOR;

  PROCEDURE actualizar_autonomo IS
    PRAGMA AUTONOMOUS_TRANSACTION;
  BEGIN
    UPDATE tiendasur.pedido SET importe = 999.99 WHERE id_pedido = 1;
    COMMIT;
  END;
BEGIN
  SELECT importe INTO v_imp_orig FROM tiendasur.pedido WHERE id_pedido = 1;
  UPDATE tiendasur.pedido SET importe = 100.00 WHERE id_pedido = 1;
  COMMIT;

  SELECT current_scn INTO v_scn_inicio FROM v$database;
  OPEN SYS_REF FOR SELECT importe FROM tiendasur.pedido WHERE id_pedido = 1;

  actualizar_autonomo;

  FETCH SYS_REF INTO v_imp_cursor;
  CLOSE SYS_REF;

  SELECT importe INTO v_imp_actual FROM tiendasur.pedido WHERE id_pedido = 1;

  UPDATE tiendasur.pedido SET importe = v_imp_orig WHERE id_pedido = 1;
  COMMIT;

  DBMS_OUTPUT.PUT_LINE('SCN apertura cursor=' || v_scn_inicio
    || ' | valor visto por cursor antiguo (MVCC)=' || v_imp_cursor
    || ' | valor actual tras COMMIT autonomo=' || v_imp_actual);
END;
/

PROMPT ===== 3. Prueba medida: UNDO genera REDO (durante DML y durante ROLLBACK) =====
DECLARE
  r0 NUMBER; r1 NUMBER; r2 NUMBER;
  FUNCTION redo_actual RETURN NUMBER IS v NUMBER;
  BEGIN
    SELECT m.value INTO v FROM v$mystat m JOIN v$statname s ON s.statistic# = m.statistic# WHERE s.name = 'redo size';
    RETURN v;
  END;
BEGIN
  r0 := redo_actual;
  UPDATE tiendasur.pedido SET importe = importe + 1 WHERE id_pedido <= 500;
  r1 := redo_actual;
  ROLLBACK;
  r2 := redo_actual;
  DBMS_OUTPUT.PUT_LINE('Redo generado en UPDATE (500 filas, datos+undo)=' || (r1 - r0)
    || ' bytes | Redo generado en ROLLBACK=' || (r2 - r1) || ' bytes');
END;
/
EXIT
