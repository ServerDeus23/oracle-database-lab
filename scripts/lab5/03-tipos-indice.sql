WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = FREEPDB1;
SET SERVEROUTPUT ON FORMAT WRAPPED LINESIZE 180

PROMPT ===== 1. Indice unico (INDEX UNIQUE SCAN) =====
EXEC lab_tools.medir.consulta('1_unique_email', q'[SELECT id_cliente, nombre, apellidos FROM tiendasur.cliente WHERE email = 'cliente4711@tiendasur.es']')

PROMPT ===== 2. Indice no unico selectivo (INDEX RANGE SCAN) =====
EXEC lab_tools.medir.consulta('2_range_ped_cli', q'[SELECT id_pedido, fecha_pedido, importe FROM tiendasur.pedido WHERE id_cliente = 4711]')

PROMPT ===== 3. Indice compuesto: prefijo completo vs salto de prefijo =====
EXEC lab_tools.medir.consulta('3a_comp_prefijo', q'[SELECT id_cliente, nombre FROM tiendasur.cliente WHERE pais = 'ES' AND ciudad = 'Lorca']')
EXEC lab_tools.medir.consulta('3b_comp_sin_pais', q'[SELECT id_cliente, nombre FROM tiendasur.cliente WHERE ciudad = 'Lorca']')

PROMPT ===== 4. Indice cubriente (sin acceso a tabla) =====
EXEC lab_tools.medir.consulta('4_cubriente_count', q'[SELECT COUNT(*) FROM tiendasur.cliente WHERE pais = 'ES' AND ciudad = 'Lorca']')

PROMPT ===== 5. Indice basado en funcion (LOWER(email)) =====
EXEC lab_tools.medir.consulta('5a_sin_fbi', q'[SELECT id_cliente, nombre FROM tiendasur.cliente WHERE LOWER(email) = 'cliente4711@tiendasur.es']')
CREATE INDEX tiendasur.ix_tmp_lower_email ON tiendasur.cliente (LOWER(email)) TABLESPACE tbs_tiendasur;
EXEC DBMS_STATS.GATHER_INDEX_STATS('TIENDASUR', 'IX_TMP_LOWER_EMAIL');
EXEC lab_tools.medir.consulta('5b_con_fbi', q'[SELECT id_cliente, nombre FROM tiendasur.cliente WHERE LOWER(email) = 'cliente4711@tiendasur.es']')
DROP INDEX tiendasur.ix_tmp_lower_email;

PROMPT ===== 6. Indice BITMAP para filtros combinados de baja cardinalidad =====
EXEC lab_tools.medir.consulta('6a_sin_bitmap', q'[SELECT COUNT(*) FROM tiendasur.pedido WHERE estado = 'P' AND canal = 'T']')
CREATE BITMAP INDEX tiendasur.bx_tmp_ped_est_can ON tiendasur.pedido (estado, canal) TABLESPACE tbs_tiendasur;
EXEC DBMS_STATS.GATHER_INDEX_STATS('TIENDASUR', 'BX_TMP_PED_EST_CAN');
EXEC lab_tools.medir.consulta('6b_con_bitmap', q'[SELECT COUNT(*) FROM tiendasur.pedido WHERE estado = 'P' AND canal = 'T']')
DROP INDEX tiendasur.bx_tmp_ped_est_can;
EXIT
