-- scripts/lab5/01-perfil-tiendasur.sql -- perfil numérico del banco de pruebas TiendaSur
WHENEVER SQLERROR EXIT FAILURE
SET LINESIZE 170 PAGESIZE 100 FEEDBACK OFF VERIFY OFF TAB OFF
COLUMN table_name FORMAT A12
COLUMN index_name FORMAT A20
COLUMN dato FORMAT A34
ALTER SESSION SET CONTAINER = FREEPDB1;

PROMPT
PROMPT ===== 1. Tablas: r filas, b bloques, R bytes por fila y bfr =====
SELECT t.table_name,
       t.num_rows AS r,
       t.blocks AS b,
       t.avg_row_len AS r_bytes,
       ROUND(t.num_rows / t.blocks) AS bfr,
       ROUND(s.bytes / 1048576, 1) AS mb,
       TO_CHAR(t.last_analyzed, 'YYYY-MM-DD HH24:MI') AS last_analyzed
FROM dba_tables t
JOIN dba_segments s ON s.owner = t.owner AND s.segment_name = t.table_name
WHERE t.owner = 'TIENDASUR'
ORDER BY t.table_name;

PROMPT
PROMPT ===== 2. Índices heredados =====
SELECT table_name, index_name, uniqueness, blevel + 1 AS altura, leaf_blocks AS hojas,
       distinct_keys AS claves, clustering_factor AS cf
FROM dba_indexes
WHERE owner = 'TIENDASUR'
ORDER BY table_name, index_name;

PROMPT
PROMPT ===== 3. Los sesgos que dan juego a las consultas Q1-Q16 =====
SELECT 'cliente pais = ES' AS dato, ROUND(100 * AVG(CASE WHEN pais = 'ES' THEN 1 ELSE 0 END), 1) AS pct FROM tiendasur.cliente
UNION ALL
SELECT 'cliente ciudad = Lorca', ROUND(100 * AVG(CASE WHEN ciudad = 'Lorca' THEN 1 ELSE 0 END), 2) FROM tiendasur.cliente
UNION ALL
SELECT 'cliente apellidos LIKE Gonz%', ROUND(100 * AVG(CASE WHEN apellidos LIKE 'Gonz%' THEN 1 ELSE 0 END), 1) FROM tiendasur.cliente
UNION ALL
SELECT 'pedido estado = P', ROUND(100 * AVG(CASE WHEN estado = 'P' THEN 1 ELSE 0 END), 1) FROM tiendasur.pedido
UNION ALL
SELECT 'pedido estado = E', ROUND(100 * AVG(CASE WHEN estado = 'E' THEN 1 ELSE 0 END), 1) FROM tiendasur.pedido
UNION ALL
SELECT 'pedido estado = C', ROUND(100 * AVG(CASE WHEN estado = 'C' THEN 1 ELSE 0 END), 1) FROM tiendasur.pedido
UNION ALL
SELECT 'pedido estado = D', ROUND(100 * AVG(CASE WHEN estado = 'D' THEN 1 ELSE 0 END), 1) FROM tiendasur.pedido;
EXIT
