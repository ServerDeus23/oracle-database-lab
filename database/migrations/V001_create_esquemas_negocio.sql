WHENEVER SQLERROR CONTINUE
CREATE USER admin_academia  IDENTIFIED BY LabNegocio26 DEFAULT TABLESPACE tbs_negocio QUOTA UNLIMITED ON tbs_negocio;
CREATE USER admin_clinica   IDENTIFIED BY LabNegocio26 DEFAULT TABLESPACE tbs_negocio QUOTA UNLIMITED ON tbs_negocio;
CREATE USER admin_retail    IDENTIFIED BY LabNegocio26 DEFAULT TABLESPACE tbs_negocio QUOTA UNLIMITED ON tbs_negocio;
CREATE USER admin_logistica IDENTIFIED BY LabNegocio26 DEFAULT TABLESPACE tbs_negocio QUOTA UNLIMITED ON tbs_negocio;
CREATE USER admin_fintech   IDENTIFIED BY LabNegocio26 DEFAULT TABLESPACE tbs_negocio QUOTA UNLIMITED ON tbs_negocio;

GRANT CONNECT, RESOURCE, CREATE VIEW, CREATE SYNONYM TO admin_academia, admin_clinica, admin_retail, admin_logistica, admin_fintech;

SELECT username, account_status, default_tablespace
FROM dba_users
WHERE username LIKE 'ADMIN\_%' ESCAPE '\'
ORDER BY username;
EXIT
