WHENEVER SQLERROR CONTINUE
CREATE USER alumno IDENTIFIED BY "&app_pwd" DEFAULT TABLESPACE users QUOTA UNLIMITED ON users;
ALTER USER alumno IDENTIFIED BY "&app_pwd" ACCOUNT UNLOCK;
GRANT CONNECT, RESOURCE, CREATE VIEW, CREATE SYNONYM TO alumno;
GRANT INHERIT PRIVILEGES ON USER sys TO ords_metadata;

BEGIN
  ORDS.ENABLE_SCHEMA(
    p_enabled             => TRUE,
    p_schema              => 'ALUMNO',
    p_url_mapping_type    => 'BASE_PATH',
    p_url_mapping_pattern => 'alumno',
    p_auto_rest_auth      => FALSE
  );
  COMMIT;
END;
/
SELECT parsing_schema, type, status
FROM dba_ords_schemas
WHERE parsing_schema = 'ALUMNO';
EXIT
