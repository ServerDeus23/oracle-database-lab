WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = FREEPDB1;
SET SERVEROUTPUT ON FORMAT WRAPPED LINESIZE 180
SET LINESIZE 180 PAGESIZE 100 FEEDBACK OFF

PROMPT ===== 1. Comparacion directa de Clustering Factor (IX_PED_FECHA vs IX_PED_IMPORTE) =====
SELECT i.index_name, i.leaf_blocks, i.distinct_keys, i.clustering_factor AS cf,
       t.blocks AS bloques_tabla, t.num_rows AS filas_tabla,
       ROUND((i.clustering_factor - t.blocks) / GREATEST(t.num_rows - t.blocks, 1), 4) AS cf_normalizado
FROM dba_indexes i
JOIN dba_tables t ON t.owner = i.table_owner AND t.table_name = i.table_name
WHERE i.owner = 'TIENDASUR' AND i.table_name = 'PEDIDO'
ORDER BY i.clustering_factor;

PROMPT ===== 2. Misma selectividad (~2% = 20.000 filas): buen CF (fecha) vs mal CF (importe) =====
EXEC lab_tools.medir.consulta('fecha_2pct_buen_cf', q'[SELECT SUM(importe) FROM tiendasur.pedido WHERE fecha_pedido >= TRUNC(SYSDATE) - 22]')
EXEC lab_tools.medir.consulta('importe_2pct_mal_cf', q'[SELECT SUM(id_cliente) FROM tiendasur.pedido WHERE importe BETWEEN 10.00 AND 19.79]')

PROMPT ===== 3. Barrido de selectividad sobre IX_PED_IMPORTE (mal CF) para hallar el break-even =====
EXEC lab_tools.medir.consulta('imp_0_1pct', q'[SELECT COUNT(id_cliente) FROM tiendasur.pedido WHERE importe BETWEEN 10.00 AND 10.48]')
EXEC lab_tools.medir.consulta('imp_0_5pct', q'[SELECT COUNT(id_cliente) FROM tiendasur.pedido WHERE importe BETWEEN 10.00 AND 12.44]')
EXEC lab_tools.medir.consulta('imp_1_0pct', q'[SELECT COUNT(id_cliente) FROM tiendasur.pedido WHERE importe BETWEEN 10.00 AND 14.89]')
EXEC lab_tools.medir.consulta('imp_5_0pct', q'[SELECT COUNT(id_cliente) FROM tiendasur.pedido WHERE importe BETWEEN 10.00 AND 34.49]')

PROMPT ===== 4. Barrido de selectividad sobre IX_PED_FECHA (buen CF) =====
EXEC lab_tools.medir.consulta('fec_1_0pct', q'[SELECT SUM(importe) FROM tiendasur.pedido WHERE fecha_pedido >= TRUNC(SYSDATE) - 11]')
EXEC lab_tools.medir.consulta('fec_5_0pct', q'[SELECT SUM(importe) FROM tiendasur.pedido WHERE fecha_pedido >= TRUNC(SYSDATE) - 55]')
EXEC lab_tools.medir.consulta('fec_20_pct', q'[SELECT SUM(importe) FROM tiendasur.pedido WHERE fecha_pedido >= TRUNC(SYSDATE) - 219]')
EXIT
