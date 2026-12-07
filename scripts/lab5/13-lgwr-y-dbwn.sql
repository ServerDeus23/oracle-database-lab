WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = FREEPDB1;
SET SERVEROUTPUT ON FORMAT WRAPPED LINESIZE 180
SET LINESIZE 180 PAGESIZE 100 FEEDBACK OFF VERIFY OFF TAB OFF
COLUMN event FORMAT A35
COLUMN name FORMAT A45

PROMPT ===== 1. Estadisticas acumuladas de LGWR y DBWn =====
SELECT name, value
FROM v$sysstat
WHERE name IN (
  'redo writes', 'redo blocks written', 'redo synch writes',
  'physical writes', 'DBWR checkpoint buffers written', 'dirty buffers inspected'
)
ORDER BY name;

SELECT event, total_waits, ROUND(time_waited_micro/1000, 1) AS total_ms,
       ROUND(average_wait * 10, 2) AS avg_ms
FROM v$system_event
WHERE event IN ('log file sync', 'log file parallel write', 'db file parallel write', 'db file async I/O submit')
ORDER BY event;

PROMPT ===== 2. Demostracion medida: COMMIT escribe REDO (LGWR) y deja bloques sucios en RAM (DBWn diferido) =====
ALTER SYSTEM CHECKPOINT;

DECLARE
  v_objd     NUMBER;
  v_dirty_0  NUMBER;
  v_dirty_1  NUMBER;
  v_dirty_2  NUMBER;
  v_synch_0  NUMBER;
  v_synch_1  NUMBER;
  v_ckpt_w_0 NUMBER;
  v_ckpt_w_1 NUMBER;
BEGIN
  SELECT data_object_id INTO v_objd FROM dba_objects WHERE owner = 'TIENDASUR' AND object_name = 'PEDIDO';

  SELECT COUNT(*) INTO v_dirty_0 FROM v$bh WHERE objd = v_objd AND dirty = 'Y';
  SELECT value INTO v_synch_0 FROM v$sysstat WHERE name = 'redo synch writes';
  SELECT value INTO v_ckpt_w_0 FROM v$sysstat WHERE name = 'DBWR checkpoint buffers written';

  UPDATE tiendasur.pedido SET canal = canal WHERE id_pedido <= 2000;
  COMMIT;

  SELECT COUNT(*) INTO v_dirty_1 FROM v$bh WHERE objd = v_objd AND dirty = 'Y';
  SELECT value INTO v_synch_1 FROM v$sysstat WHERE name = 'redo synch writes';

  EXECUTE IMMEDIATE 'ALTER SYSTEM CHECKPOINT';

  SELECT COUNT(*) INTO v_dirty_2 FROM v$bh WHERE objd = v_objd AND dirty = 'Y';
  SELECT value INTO v_ckpt_w_1 FROM v$sysstat WHERE name = 'DBWR checkpoint buffers written';

  DBMS_OUTPUT.PUT_LINE('Bloques sucios PEDIDO: inicial=' || v_dirty_0
    || ' -> tras UPDATE+COMMIT=' || v_dirty_1
    || ' -> tras CHECKPOINT (DBWn)=' || v_dirty_2);
  DBMS_OUTPUT.PUT_LINE('LGWR redo synch writes delta=' || (v_synch_1 - v_synch_0)
    || ' | DBWR checkpoint buffers written delta=' || (v_ckpt_w_1 - v_ckpt_w_0));
END;
/
EXIT
