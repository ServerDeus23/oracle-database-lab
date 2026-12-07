# Runbook Operativo: Pérdida o Corrupción Física de un Datafile de Negocio (`FREEPDB1`)

- **Severidad:** Alta (SEV-2 — indisponibilidad del tablespace de negocio afectado; CDB y resto de PDBs siguen operativas).
- **Objetivo de Recuperación:** `RPO = 0` (cero pérdida de transacciones confirmadas gracias a `ARCHIVELOG` + *Online Redo Logs*), `RTO` estimado `< 60 s` (medido en Game Day Escenario A: `51 s` para `TBS_TIENDASUR`).
- **Precondiciones verificadas:** Base de datos en modo `ARCHIVELOG`, backup completo válido en la *Fast Recovery Area* (`FRA`) y cadena íntegra de *archived* + *online redo logs*.

---

## 1. Detección y Diagnóstico Inicial

1. **Identificar errores de E/S en el Alert Log o sesión SQL:**
   - Códigos típicos: `ORA-01116` (error al abrir datafile), `ORA-01110` (ruta y número de datafile), `ORA-27041` (`No such file or directory`).
2. **Consultar vistas de recuperación desde `CDB$ROOT` o `FREEPDB1`:**

       SELECT file#, error, online_status, change#, time
       FROM v$recover_file;

       ALTER SESSION SET CONTAINER = FREEPDB1;
       SELECT file_id, file_name, tablespace_name, status, online_status
       FROM dba_data_files
       ORDER BY file_id;

3. **Verificar presencia física en el contenedor (`oralab-26ai`):**

       docker exec oralab-26ai ls -lh /opt/oracle/oradata/FREE/FREEPDB1/

---

## 2. Procedimiento de Contención y Recuperación Online (Sin Caída de la PDB)

> **Nota crítica:** Si el datafile perdido pertenece a un tablespace de usuario/negocio (como `TBS_TIENDASUR`), **no** ejecutes `CLOSE IMMEDIATE` sobre la PDB (fallará al intentar hacer *checkpoint* del archivo ausente). Pon el tablespace afectado en `OFFLINE IMMEDIATE` y recupéralo en caliente.

1. **Aislar el tablespace afectado en `FREEPDB1`:**

       ALTER SESSION SET CONTAINER = FREEPDB1;
       ALTER TABLESPACE tbs_tiendasur OFFLINE IMMEDIATE;

2. **Restaurar el datafile desde RMAN y aplicar *redo* hasta el último SCN:**

       docker exec -i oralab-26ai rman target / <<'RMAN'
       RESTORE TABLESPACE FREEPDB1:TBS_TIENDASUR;
       RECOVER TABLESPACE FREEPDB1:TBS_TIENDASUR;
       EXIT;
       RMAN

3. **Devolver el tablespace a servicio (`ONLINE`):**

       ALTER SESSION SET CONTAINER = FREEPDB1;
       ALTER TABLESPACE tbs_tiendasur ONLINE;

---

## 3. Verificación Post-Recuperación (Checklist de Cierre)

- [ ] `SELECT COUNT(*) FROM v$recover_file;` devuelve `0`.
- [ ] `DBA_TABLESPACES` muestra `TBS_TIENDASUR` en estado `ONLINE`.
- [ ] `DBA_INDEXES` muestra todos los índices de `TIENDASUR` en estado `VALID` (`0` `UNUSABLE`).
- [ ] Las transacciones confirmadas inmediatamente antes del fallo están presentes (`RPO = 0`).
- [ ] Ejecutar `bash scripts/lab5/15-health-check.sh` y registrar el incidente en la bitácora operativa.
