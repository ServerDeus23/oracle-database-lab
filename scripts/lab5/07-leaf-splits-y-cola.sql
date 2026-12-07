WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = FREEPDB1;
SET SERVEROUTPUT ON FORMAT WRAPPED LINESIZE 180
SET LINESIZE 180 PAGESIZE 100 FEEDBACK OFF
COLUMN caso FORMAT A30

PROMPT ===== 1. Division de hojas (90-10 monotono vs 50-50 aleatorio) =====
DECLARE
  PROCEDURE drop_if_exists(p_sql VARCHAR2) IS BEGIN EXECUTE IMMEDIATE p_sql; EXCEPTION WHEN OTHERS THEN NULL; END;
BEGIN
  drop_if_exists('DROP TABLE tiendasur.t_split_mono PURGE');
  drop_if_exists('DROP TABLE tiendasur.t_split_rand PURGE');
  drop_if_exists('DROP TABLE tiendasur.t_cola PURGE');
END;
/

CREATE TABLE tiendasur.t_split_mono (id NUMBER PRIMARY KEY USING INDEX TABLESPACE tbs_tiendasur, relleno VARCHAR2(100)) TABLESPACE tbs_tiendasur;
CREATE TABLE tiendasur.t_split_rand (id NUMBER PRIMARY KEY USING INDEX TABLESPACE tbs_tiendasur, relleno VARCHAR2(100)) TABLESPACE tbs_tiendasur;

INSERT INTO tiendasur.t_split_mono SELECT LEVEL, RPAD('X', 100, 'X') FROM dual CONNECT BY LEVEL <= 20000;
INSERT INTO tiendasur.t_split_rand SELECT ORA_HASH(LEVEL, 999999999, 77) * 100000 + LEVEL, RPAD('X', 100, 'X') FROM dual CONNECT BY LEVEL <= 20000;
COMMIT;

EXEC DBMS_STATS.GATHER_TABLE_STATS('TIENDASUR', 'T_SPLIT_MONO', cascade => TRUE);
EXEC DBMS_STATS.GATHER_TABLE_STATS('TIENDASUR', 'T_SPLIT_RAND', cascade => TRUE);

SELECT i.table_name AS caso, i.leaf_blocks AS hojas, i.blevel + 1 AS altura,
       ROUND(i.num_rows / GREATEST(i.leaf_blocks, 1)) AS entradas_hoja,
       ROUND((i.num_rows * 22) / GREATEST(i.leaf_blocks * 8000, 1) * 100, 1) AS densidad_aprox_pct
FROM dba_indexes i
WHERE i.owner = 'TIENDASUR' AND i.table_name IN ('T_SPLIT_MONO', 'T_SPLIT_RAND')
ORDER BY i.table_name;

PROMPT ===== 2. Patron cola (queue pattern): inserciones al final + borrado de procesados =====
CREATE TABLE tiendasur.t_cola (
  id_mensaje NUMBER CONSTRAINT pk_t_cola PRIMARY KEY USING INDEX TABLESPACE tbs_tiendasur,
  estado     VARCHAR2(10) NOT NULL,
  carga      VARCHAR2(120)
) TABLESPACE tbs_tiendasur;

INSERT INTO tiendasur.t_cola SELECT LEVEL, 'PROCESADO', RPAD('M', 120, 'M') FROM dual CONNECT BY LEVEL <= 30000;
INSERT INTO tiendasur.t_cola SELECT 30000 + LEVEL, 'PENDIENTE', RPAD('M', 120, 'M') FROM dual CONNECT BY LEVEL <= 50;
COMMIT;
EXEC DBMS_STATS.GATHER_INDEX_STATS('TIENDASUR', 'PK_T_COLA');

SELECT 'cola_llena_30050' AS caso, leaf_blocks AS hojas, num_rows AS entradas
FROM dba_indexes WHERE owner='TIENDASUR' AND index_name='PK_T_COLA';

DELETE FROM tiendasur.t_cola WHERE estado = 'PROCESADO';
COMMIT;
EXEC DBMS_STATS.GATHER_INDEX_STATS('TIENDASUR', 'PK_T_COLA');

SELECT 'cola_tras_delete_50' AS caso, leaf_blocks AS hojas, num_rows AS entradas
FROM dba_indexes WHERE owner='TIENDASUR' AND index_name='PK_T_COLA';

EXEC lab_tools.medir.consulta('cola_degradada_min', q'[SELECT MIN(id_mensaje) FROM tiendasur.t_cola]')

PROMPT ===== 3. Remedios: COALESCE / SHRINK SPACE / REBUILD =====
ALTER INDEX tiendasur.pk_t_cola COALESCE;
EXEC DBMS_STATS.GATHER_INDEX_STATS('TIENDASUR', 'PK_T_COLA');

SELECT 'cola_tras_coalesce' AS caso, leaf_blocks AS hojas, num_rows AS entradas
FROM dba_indexes WHERE owner='TIENDASUR' AND index_name='PK_T_COLA';

EXEC lab_tools.medir.consulta('cola_sana_min', q'[SELECT MIN(id_mensaje) FROM tiendasur.t_cola]')

DROP TABLE tiendasur.t_split_mono PURGE;
DROP TABLE tiendasur.t_split_rand PURGE;
DROP TABLE tiendasur.t_cola PURGE;
EXIT
