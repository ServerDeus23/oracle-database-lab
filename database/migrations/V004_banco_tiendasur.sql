-- database/migrations/V004_banco_tiendasur.sql
-- Banco de pruebas reproducible TiendaSur (escala 1/10 clientes, 1/20 pedidos)
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET FEEDBACK ON
ALTER SESSION SET CONTAINER = FREEPDB1;

DECLARE
  n NUMBER;
BEGIN
  SELECT COUNT(*) INTO n FROM dba_tablespaces WHERE tablespace_name = 'TBS_TIENDASUR';
  IF n = 0 THEN
    EXECUTE IMMEDIATE q'[CREATE BIGFILE TABLESPACE tbs_tiendasur DATAFILE '/opt/oracle/oradata/FREE/FREEPDB1/tiendasur01.dbf' SIZE 256M AUTOEXTEND ON NEXT 64M MAXSIZE 2G]';
  END IF;

  SELECT COUNT(*) INTO n FROM dba_users WHERE username = 'TIENDASUR';
  IF n = 0 THEN
    EXECUTE IMMEDIATE 'CREATE USER tiendasur NO AUTHENTICATION DEFAULT TABLESPACE tbs_tiendasur QUOTA UNLIMITED ON tbs_tiendasur';
  END IF;
END;
/

DECLARE
  PROCEDURE drop_if_exists(p_sql VARCHAR2) IS BEGIN EXECUTE IMMEDIATE p_sql; EXCEPTION WHEN OTHERS THEN NULL; END;
BEGIN
  drop_if_exists('DROP TABLE tiendasur.pedido PURGE');
  drop_if_exists('DROP TABLE tiendasur.cliente PURGE');
END;
/

CREATE TABLE tiendasur.cliente (
  id_cliente    NUMBER(10)    CONSTRAINT pk_cliente PRIMARY KEY USING INDEX TABLESPACE tbs_tiendasur,
  dni           VARCHAR2(12)  NOT NULL,
  email         VARCHAR2(80)  NOT NULL,
  nombre        VARCHAR2(40)  NOT NULL,
  apellidos     VARCHAR2(60)  NOT NULL,
  telefono      VARCHAR2(15),
  pais          VARCHAR2(2)   NOT NULL,
  ciudad        VARCHAR2(40)  NOT NULL,
  fecha_alta    DATE          NOT NULL
) TABLESPACE tbs_tiendasur PCTFREE 10;

INSERT /*+ APPEND */ INTO tiendasur.cliente
WITH g AS (
  SELECT LEVEL AS n
  FROM dual
  CONNECT BY LEVEL <= 100000
)
SELECT
  n AS id_cliente,
  LPAD(TO_CHAR(n), 8, '0') || SUBSTR('TRWAGMYFPDXBNJZSQVHLCKE', MOD(n, 23) + 1, 1) AS dni,
  'cliente' || n || '@tiendasur.es' AS email,
  CASE MOD(ORA_HASH(n, 999999, 1), 10)
    WHEN 0 THEN 'Ana' WHEN 1 THEN 'Luis' WHEN 2 THEN 'Maria' WHEN 3 THEN 'Carlos'
    WHEN 4 THEN 'Elena' WHEN 5 THEN 'Javier' WHEN 6 THEN 'Lucia' WHEN 7 THEN 'Pablo'
    WHEN 8 THEN 'Sofia' ELSE 'David'
  END AS nombre,
  CASE
    WHEN MOD(ORA_HASH(n, 999999, 2), 1000) < 21 THEN
      CASE MOD(n, 2) WHEN 0 THEN 'Gonzalez Lopez' ELSE 'Gomez Ruiz' END
    ELSE
      CASE MOD(ORA_HASH(n, 999999, 3), 8)
        WHEN 0 THEN 'Martinez Perez' WHEN 1 THEN 'Sanchez Garcia'
        WHEN 2 THEN 'Fernandez Diaz' WHEN 3 THEN 'Lopez Moreno'
        WHEN 4 THEN 'Jimenez Navarro' WHEN 5 THEN 'Ruiz Torres'
        WHEN 6 THEN 'Hernandez Gil' ELSE 'Munoz Romero'
      END
  END AS apellidos,
  '6' || LPAD(TO_CHAR(MOD(ORA_HASH(n, 89999999, 4), 90000000) + 10000000), 8, '0') AS telefono,
  CASE
    WHEN MOD(ORA_HASH(n, 999999, 5), 1000) < 601 THEN 'ES'
    ELSE 'P' || LPAD(TO_CHAR(MOD(ORA_HASH(n, 999999, 6), 39) + 1), 1, '0')
  END AS pais,
  CASE
    WHEN MOD(ORA_HASH(n, 999999, 5), 1000) < 601 THEN
      CASE WHEN n <= 100 THEN 'Lorca'
      ELSE
        CASE MOD(ORA_HASH(n, 999999, 7), 8)
          WHEN 0 THEN 'Madrid' WHEN 1 THEN 'Barcelona' WHEN 2 THEN 'Valencia'
          WHEN 3 THEN 'Sevilla' WHEN 4 THEN 'Murcia' WHEN 5 THEN 'Bilbao'
          WHEN 6 THEN 'Malaga' ELSE 'Zaragoza'
        END
      END
    ELSE 'Ciudad_' || MOD(ORA_HASH(n, 999999, 8), 20)
  END AS ciudad,
  TRUNC(SYSDATE) - MOD(ORA_HASH(n, 1500, 9), 1500) AS fecha_alta
FROM g
ORDER BY n;
COMMIT;

CREATE UNIQUE INDEX tiendasur.ux_cli_email ON tiendasur.cliente (email) TABLESPACE tbs_tiendasur;
CREATE INDEX tiendasur.ix_cli_pais_ciudad ON tiendasur.cliente (pais, ciudad) TABLESPACE tbs_tiendasur;

CREATE TABLE tiendasur.pedido (
  id_pedido     NUMBER(12)    CONSTRAINT pk_pedido PRIMARY KEY USING INDEX TABLESPACE tbs_tiendasur,
  id_cliente    NUMBER(10)    NOT NULL CONSTRAINT fk_ped_cliente REFERENCES tiendasur.cliente (id_cliente),
  fecha_pedido  TIMESTAMP(0)  NOT NULL,
  estado        VARCHAR2(1)   NOT NULL,
  importe       NUMBER(10,2)  NOT NULL,
  canal         VARCHAR2(1)   NOT NULL,
  codigo_postal VARCHAR2(10)  NOT NULL
) TABLESPACE tbs_tiendasur PCTFREE 10;

INSERT /*+ APPEND */ INTO tiendasur.pedido
WITH g1 AS (SELECT LEVEL AS a FROM dual CONNECT BY LEVEL <= 1000),
     g2 AS (SELECT LEVEL AS b FROM dual CONNECT BY LEVEL <= 1000),
     g AS (SELECT (g1.a - 1) * 1000 + g2.b AS n FROM g1 CROSS JOIN g2)
SELECT
  n AS id_pedido,
  MOD(ORA_HASH(n, 9999999, 11), 100000) + 1 AS id_cliente,
  CAST(TRUNC(SYSDATE) - 1095 + (n / 1000000) * 1095 AS TIMESTAMP(0)) AS fecha_pedido,
  CASE
    WHEN n > 980000 THEN 'P'
    WHEN n > 930000 THEN 'E'
    WHEN MOD(ORA_HASH(n, 999999, 12), 1000) < 30 THEN 'D'
    ELSE 'C'
  END AS estado,
  ROUND(10 + MOD(ORA_HASH(n, 999999, 13), 49000) / 100, 2) AS importe,
  CASE MOD(ORA_HASH(n, 999999, 14), 10)
    WHEN 0 THEN 'T' WHEN 1 THEN 'T'
    WHEN 2 THEN 'A' WHEN 3 THEN 'A' WHEN 4 THEN 'A'
    ELSE 'W'
  END AS canal,
  LPAD(TO_CHAR(25000 + MOD(ORA_HASH(n, 999999, 15), 10000)), 5, '0') AS codigo_postal
FROM g
ORDER BY n;
COMMIT;

CREATE INDEX tiendasur.ix_ped_cliente ON tiendasur.pedido (id_cliente) TABLESPACE tbs_tiendasur;
CREATE INDEX tiendasur.ix_ped_fecha ON tiendasur.pedido (fecha_pedido) TABLESPACE tbs_tiendasur;
CREATE INDEX tiendasur.ix_ped_importe ON tiendasur.pedido (importe) TABLESPACE tbs_tiendasur;

BEGIN
  DBMS_STATS.GATHER_TABLE_STATS(
    ownname => 'TIENDASUR',
    tabname => 'CLIENTE',
    method_opt => 'FOR ALL COLUMNS SIZE 1 FOR COLUMNS SIZE 254 pais ciudad',
    cascade => TRUE
  );
  DBMS_STATS.GATHER_TABLE_STATS(
    ownname => 'TIENDASUR',
    tabname => 'PEDIDO',
    method_opt => 'FOR ALL COLUMNS SIZE 1 FOR COLUMNS SIZE 254 estado canal',
    cascade => TRUE
  );
END;
/
