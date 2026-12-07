WHENEVER SQLERROR EXIT FAILURE
SET LINESIZE 180 PAGESIZE 200 FEEDBACK OFF VERIFY OFF TAB OFF
COLUMN table_name FORMAT A10
COLUMN index_name FORMAT A18
COLUMN payload FORMAT A145
ALTER SESSION SET CONTAINER = FREEPDB1;

PROMPT ===== 1. Estructura B+ en el diccionario =====
SELECT i.table_name, i.index_name, i.uniqueness,
       i.blevel + 1 AS altura, s.blocks AS bloques_seg, i.leaf_blocks AS hojas,
       GREATEST(s.blocks - i.leaf_blocks - 1, 0) AS ramas_aprox,
       i.num_rows AS entradas, ROUND(i.num_rows / GREATEST(i.leaf_blocks, 1)) AS ent_hoja,
       i.distinct_keys AS claves, i.clustering_factor AS cf
FROM dba_indexes i
JOIN dba_segments s ON s.owner = i.owner AND s.segment_name = i.index_name
WHERE i.owner = 'TIENDASUR'
ORDER BY i.table_name, i.index_name;

PROMPT ===== 2. Volcado fisico TREEDUMP de PK_PEDIDO =====
DECLARE
  v_id NUMBER;
BEGIN
  SELECT object_id INTO v_id FROM dba_objects
  WHERE owner = 'TIENDASUR' AND object_name = 'PK_PEDIDO' AND object_type = 'INDEX';
  EXECUTE IMMEDIATE 'ALTER SESSION SET TRACEFILE_IDENTIFIER = ''LAB5_TD_PK''';
  EXECUTE IMMEDIATE 'ALTER SESSION SET EVENTS ''immediate trace name treedump level ' || v_id || '''';
END;
/

SELECT line_number, SUBSTR(payload, 1, 145) AS payload
FROM v$diag_trace_file_contents
WHERE trace_filename LIKE '%LAB5_TD_PK%'
  AND (payload LIKE '----- begin tree dump%' OR payload LIKE 'branch:%'
       OR payload LIKE '   leaf:%' OR payload LIKE '----- end tree dump%')
  AND ROWNUM <= 30
ORDER BY line_number;

PROMPT ===== 3. Volcado fisico TREEDUMP de IX_PED_CLIENTE =====
DECLARE
  v_id NUMBER;
BEGIN
  SELECT object_id INTO v_id FROM dba_objects
  WHERE owner = 'TIENDASUR' AND object_name = 'IX_PED_CLIENTE' AND object_type = 'INDEX';
  EXECUTE IMMEDIATE 'ALTER SESSION SET TRACEFILE_IDENTIFIER = ''LAB5_TD_CLI''';
  EXECUTE IMMEDIATE 'ALTER SESSION SET EVENTS ''immediate trace name treedump level ' || v_id || '''';
END;
/

SELECT line_number, SUBSTR(payload, 1, 145) AS payload
FROM v$diag_trace_file_contents
WHERE trace_filename LIKE '%LAB5_TD_CLI%'
  AND (payload LIKE '----- begin tree dump%' OR payload LIKE 'branch:%'
       OR payload LIKE '   leaf:%' OR payload LIKE '----- end tree dump%')
  AND ROWNUM <= 30
ORDER BY line_number;
EXIT
