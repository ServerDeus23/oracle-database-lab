WHENEVER SQLERROR EXIT FAILURE
SET LINESIZE 180 PAGESIZE 100 FEEDBACK OFF VERIFY OFF TAB OFF
COLUMN member FORMAT A65
COLUMN status FORMAT A12

PROMPT ===== 1. Estado inicial de grupos y miembros de Online Redo Log =====
SELECT group#, thread#, sequence#, ROUND(bytes/1048576, 1) AS mb, members, archived, status, first_change#
FROM v$log
ORDER BY group#;

SELECT group#, status, type, member
FROM v$logfile
ORDER BY group#, member;

PROMPT ===== 2. Multiplexar cada grupo a 2 miembros en ruta separada =====
DECLARE
  v_cnt NUMBER;
BEGIN
  FOR r IN (SELECT group# FROM v$log ORDER BY group#) LOOP
    SELECT COUNT(*) INTO v_cnt FROM v$logfile WHERE group# = r.group#;
    IF v_cnt < 2 THEN
      EXECUTE IMMEDIATE 'ALTER DATABASE ADD LOGFILE MEMBER ''/opt/oracle/oradata/FREE/multiplex_redo/redo0' || r.group# || 'b.log'' TO GROUP ' || r.group#;
    END IF;
  END LOOP;
END;
/

ALTER SYSTEM SWITCH LOGFILE;
ALTER SYSTEM SWITCH LOGFILE;
ALTER SYSTEM SWITCH LOGFILE;
ALTER SYSTEM CHECKPOINT;

PROMPT ===== 3. Estado final tras switch logfile y checkpoint (2 miembros por grupo) =====
SELECT group#, thread#, sequence#, ROUND(bytes/1048576, 1) AS mb, members, archived, status, first_change#
FROM v$log
ORDER BY group#;

SELECT group#, status, type, member
FROM v$logfile
ORDER BY group#, member;
EXIT
