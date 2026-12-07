WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = FREEPDB1;
SET SERVEROUTPUT ON FORMAT WRAPPED LINESIZE 180

PROMPT ===== 1. Funcion sobre columna indexada (TRUNC(fecha_pedido) vs rango semiabierto) =====
EXEC lab_tools.medir.consulta('1a_no_sarg_trunc', q'[SELECT COUNT(*) FROM tiendasur.pedido WHERE TRUNC(fecha_pedido) = TRUNC(SYSDATE) - 5]')
EXEC lab_tools.medir.consulta('1b_sarg_rango', q'[SELECT COUNT(*) FROM tiendasur.pedido WHERE fecha_pedido >= CAST(TRUNC(SYSDATE) - 5 AS TIMESTAMP(0)) AND fecha_pedido < CAST(TRUNC(SYSDATE) - 4 AS TIMESTAMP(0))]')

PROMPT ===== 2. Operacion aritmetica sobre columna indexada (importe * 1.21 vs importe > X / 1.21) =====
EXEC lab_tools.medir.consulta('2a_no_sarg_arit', q'[SELECT COUNT(*) FROM tiendasur.pedido WHERE importe * 1.21 > 604]')
EXEC lab_tools.medir.consulta('2b_sarg_arit', q'[SELECT COUNT(*) FROM tiendasur.pedido WHERE importe > 604 / 1.21]')

PROMPT ===== 3. Conversion implicita de tipos (id_cliente como texto vs numero) =====
EXEC lab_tools.medir.consulta('3a_no_sarg_tipo', q'[SELECT COUNT(*) FROM tiendasur.pedido WHERE TO_CHAR(id_cliente) = '4711']')
EXEC lab_tools.medir.consulta('3b_sarg_tipo', q'[SELECT COUNT(*) FROM tiendasur.pedido WHERE id_cliente = 4711]')

PROMPT ===== 4. Comodin a la izquierda en LIKE (%cliente4711% vs cliente4711%) =====
EXEC lab_tools.medir.consulta('4a_no_sarg_like', q'[SELECT id_cliente, nombre FROM tiendasur.cliente WHERE email LIKE '%cliente4711@tiendasur.es']')
EXEC lab_tools.medir.consulta('4b_sarg_like', q'[SELECT id_cliente, nombre FROM tiendasur.cliente WHERE email LIKE 'cliente4711@tiendasur.es%']')

PROMPT ===== 5. Predicado OR entre columnas distintas vs UNION ALL =====
EXEC lab_tools.medir.consulta('5a_or_columnas', q'[SELECT id_cliente, nombre FROM tiendasur.cliente WHERE email = 'cliente4711@tiendasur.es' OR (pais = 'ES' AND ciudad = 'Lorca' AND id_cliente = 50)]')
EXEC lab_tools.medir.consulta('5b_union_all', q'[SELECT id_cliente, nombre FROM tiendasur.cliente WHERE email = 'cliente4711@tiendasur.es' UNION ALL SELECT id_cliente, nombre FROM tiendasur.cliente WHERE pais = 'ES' AND ciudad = 'Lorca' AND id_cliente = 50 AND email <> 'cliente4711@tiendasur.es']')
EXIT
