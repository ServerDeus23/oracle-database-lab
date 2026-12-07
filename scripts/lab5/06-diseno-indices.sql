WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = FREEPDB1;
SET SERVEROUTPUT ON FORMAT WRAPPED LINESIZE 180

PROMPT ===== 1. Carga de lectura objetivo (3 consultas del protocolo) =====
EXEC lab_tools.medir.consulta('q_ped_estado_fec', q'[SELECT SUM(importe) FROM tiendasur.pedido WHERE estado = 'P' AND fecha_pedido >= TRUNC(SYSDATE) - 15]')
EXEC lab_tools.medir.consulta('q_cli_apellidos', q'[SELECT id_cliente, nombre, apellidos, email FROM tiendasur.cliente WHERE apellidos LIKE 'Gonz%']')
EXEC lab_tools.medir.consulta('q_hist_cli_ord', q'[SELECT * FROM (SELECT id_pedido, fecha_pedido, importe, estado FROM tiendasur.pedido WHERE id_cliente = 4711 ORDER BY fecha_pedido DESC) WHERE ROWNUM <= 5]')

PROMPT ===== 2. Coste de escritura DML (1.000 INSERT en PEDIDO y 1.000 INSERT en CLIENTE) =====
EXEC lab_tools.medir.dml('dml_ins_1000_ped', q'[INSERT INTO tiendasur.pedido SELECT 2000000 + LEVEL, MOD(LEVEL, 100000) + 1, SYSTIMESTAMP, 'P', 99.95, 'W', '28001' FROM dual CONNECT BY LEVEL <= 1000]')
EXEC lab_tools.medir.dml('dml_ins_1000_cli', q'[INSERT INTO tiendasur.cliente SELECT 200000 + LEVEL, LPAD(TO_CHAR(200000 + LEVEL), 8, '0') || 'A', 'nuevo' || LEVEL || '@tiendasur.es', 'Ana', 'Gonzalez Test', '600000000', 'ES', 'Madrid', TRUNC(SYSDATE) FROM dual CONNECT BY LEVEL <= 1000]')
EXIT
