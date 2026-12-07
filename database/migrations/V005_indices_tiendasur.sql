-- database/migrations/V005_indices_tiendasur.sql
-- Protocolo de diseño de índices (5 preguntas) + coste de escritura medido
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET FEEDBACK ON
ALTER SESSION SET CONTAINER = FREEPDB1;

DECLARE
  PROCEDURE drop_if_exists(p_sql VARCHAR2) IS BEGIN EXECUTE IMMEDIATE p_sql; EXCEPTION WHEN OTHERS THEN NULL; END;
BEGIN
  drop_if_exists('DROP INDEX tiendasur.ix_ped_estado_fecha_imp');
  drop_if_exists('DROP INDEX tiendasur.ix_cli_apellidos');
  drop_if_exists('DROP INDEX tiendasur.ix_ped_cli_fecha_cub');
END;
/

-- 1. Pedidos pendientes/enviados por rango de fecha e importe (cubriente + prefijo selectivo)
CREATE INDEX tiendasur.ix_ped_estado_fecha_imp
  ON tiendasur.pedido (estado, fecha_pedido, importe)
  TABLESPACE tbs_tiendasur;

-- 2. Búsqueda de clientes por prefijo de apellidos (LIKE 'Gonz%')
CREATE INDEX tiendasur.ix_cli_apellidos
  ON tiendasur.cliente (apellidos)
  TABLESPACE tbs_tiendasur;

-- 3. Historial de pedidos de un cliente ordenado por fecha con importe cubierto (evita sort + table access)
CREATE INDEX tiendasur.ix_ped_cli_fecha_cub
  ON tiendasur.pedido (id_cliente, fecha_pedido DESC, importe, estado)
  TABLESPACE tbs_tiendasur;

BEGIN
  DBMS_STATS.GATHER_INDEX_STATS('TIENDASUR', 'IX_PED_ESTADO_FECHA_IMP');
  DBMS_STATS.GATHER_INDEX_STATS('TIENDASUR', 'IX_CLI_APELLIDOS');
  DBMS_STATS.GATHER_INDEX_STATS('TIENDASUR', 'IX_PED_CLI_FECHA_CUB');
END;
/
