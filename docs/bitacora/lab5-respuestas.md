# Bitácora Técnica y Resultados Medidos — Laboratorio 5 (`TiendaSur`)

- **Instancia / PDB:** `FREE` / `FREEPDB1` (Oracle Database 26ai, contenedor `oralab-26ai`)
- **Banco de pruebas:** `TIENDASUR.CLIENTE` (`100.000` filas) y `TIENDASUR.PEDIDO` (`1.000.000` filas, `5.284` bloques de 8 KB)
- **Baseline previo:** Backup físico en frío `backups/20261207T151048Z_lab4-final` (evidencia `00`)

---

## 1. Anatomía Física de Índices B-Tree y Volcados `TREEDUMP` (Partes C–H)

1. **Estructura física de `PK_PEDIDO` e `IX_PED_CLIENTE` (evidencia `02`):**
   - `PK_PEDIDO`: `BLEVEL = 2` (altura 3: raíz + rama + hojas), `1.875` bloques hoja (`LEAF_BLOCKS`), `1.000.000` claves distintas; en `TREEDUMP`, la raíz (`branch: 0xc93 3219`) tiene `nrow: 3, level: 2`.
   - `IX_PED_CLIENTE`: `BLEVEL = 2`, `2.216` bloques hoja, `100.816` claves distintas; raíz (`branch: 0xf8b 3979`) con `nrow: 5, level: 2`.
2. **Clustering Factor (CF) y Punto de Equilibrio (*Break-Even*) (evidencia `04`):**
   - `PK_PEDIDO` e `IX_PED_FECHA` tienen `CF = 5.204` frente a `5.284` bloques de tabla (`CF_NORMALIZADO ≈ 0`).
   - `IX_PED_IMPORTE` (`CF = 998.027`) e `IX_PED_CLIENTE` (`CF = 999.043`) tienen `CF_NORMALIZADO ≈ 1`.
   - A igual selectividad (~2% = 20.000 filas): `IX_PED_FECHA` lee `161` bloques (`4,5 ms`, `INDEX RANGE SCAN`), mientras `IX_PED_IMPORTE` obliga al optimizador a elegir `TABLE ACCESS FULL PEDIDO` (`5.234` lecturas lógicas, `33,8 ms`).
3. **Sargabilidad y Reescritura de Predicados (evidencia `05`):**
   - Envolver columnas indexadas en funciones (`TRUNC(fecha_pedido)`, `UPPER(email)`) impide `INDEX RANGE SCAN` salvo índice basado en función (*FBI*) o reescritura a rango semiabierto.
4. **Protocolo de Diseño `V005_indices_tiendasur.sql` y Coste de Escritura (evidencia `06`):**
   - Antes de `V005` (`1.000` `INSERT` en `PEDIDO`): `2.211` lecturas lógicas, `147` bloques modificados, `170 KB` de redo (`174 bytes/fila`).
   - Después de `V005` (`1.000` `INSERT` en `PEDIDO`): `2.393` lecturas lógicas, `267` bloques modificados, `288 KB` de redo (`295 bytes/fila`).
5. **Divisiones de Hojas (*Leaf Splits*) y Patrón Cola (evidencia `07`):**
   - Inserción monótona (`T_SPLIT_MONO`, *split* 90-10): `37` hojas (`541` entradas/hoja) frente a aleatoria (`T_SPLIT_RAND`, *split* 50-50): `65` hojas (`308` entradas/hoja).
   - Patrón cola tras borrar `30.000` filas dejando `50`: `57` lecturas lógicas en `INDEX FULL SCAN (MIN/MAX)` reducidas a **`2`** (`0,3 ms`) tras `ALTER INDEX ... COALESCE`.

---

## 2. Durabilidad, Arquitectura Redo/Undo y `LGWR` vs `DBWn` (Partes I–M)

1. **SCN, Multiplexación y `ARCHIVELOG` + FRA (evidencias `08`–`11`):**
   - **Control Files:** 3 copias multiplexadas activas (`control01.ctl`, `control02.ctl` y `multiplex_ctl/control03.ctl`).
   - **Online Redo Logs:** 3 grupos (`50 MB` c/u) con 2 miembros multiplexados por grupo (6 archivos).
   - **ARCHIVELOG y FRA:** modo `ARCHIVELOG` con `db_recovery_file_dest = /opt/oracle/oradata/FREE/fra` (`4.096 MB`), retención RMAN `RECOVERY WINDOW OF 7 DAYS` y `CONTROLFILE AUTOBACKUP ON`.
2. **Consistencia de Lectura Multiversión (MVCC) y *Undo genera Redo* (evidencia `12`):**
   - Un cursor abierto en el SCN `5315949` sobre `PEDIDO.id_pedido = 1` (`importe = 100`) sigue leyendo `100` tras un `UPDATE ... SET importe = 999.99` confirmado mediante transacción autónoma, reconstruyendo el bloque consistente sin bloqueos de lectura.
   - **Undo genera Redo:** un `UPDATE` de `500` filas sin `COMMIT` generó `720.296 bytes` de *redo*, y su posterior `ROLLBACK` generó `430.848 bytes` adicionales de *redo* al aplicar los registros de *Undo*.
3. **Asimetría `LGWR` frente a `DBWn` (*Write-Ahead Logging* y *Fast Commit*) (evidencia `13`):**
   - Tras `UPDATE` + `COMMIT`, `LGWR` vuelca síncronamente el *Redo Log Buffer* a disco (`log file sync`), mientras `DBWn` mantiene los bloques sucios (`DIRTY = 'Y'` en `V$BH`) en caché y los escribe de forma diferida al ejecutarse `CHECKPOINT`.

---

## 3. Game Day: Tabla de RTO y RPO Medidos (Parte N — Evidencias `14a`–`14d`)

| Escenario | Fallo Simulado | Mecanismo de Recuperación | RTO Medido | RPO Medido | Evidencia |
| :--- | :--- | :--- | :---: | :---: | :--- |
| **A** | Pérdida de datafile de negocio (`tiendasur01.dbf`) | `ALTER TABLESPACE ... OFFLINE IMMEDIATE` + RMAN `RESTORE`/`RECOVER TABLESPACE` en caliente | **`51 s`** | **`0`** (transacción testigo post-backup recuperada) | `14a` |
| **B** | Pérdida de copia multiplexada de *Control File* (`control03.ctl`) | Copia en frío desde `control01.ctl` + `STARTUP` sin `RESETLOGS` | **`19 s`** | **`0`** | `14b` |
| **C** | Pérdida de miembro multiplexado de *Online Redo Log* | Instancia permanece arriba; `CHECKPOINT` + `ALTER DATABASE CLEAR LOGFILE GROUP` | **`2 s`** | **`0`** (cero indisponibilidad de servicio) | `14c` |
| **D** | Error humano (`DROP TABLE ... PURGE`) | RMAN `PDB Point-In-Time Recovery` (`SET UNTIL SCN 5324087`) en FRA + `OPEN RESETLOGS` | **`80 s`** | **Controlado (`> 0`)** hasta SCN `5324087` | `14d` |

---

## 4. Retrospectiva sin Culpables (*Blameless Postmortem*): Espacio en FRA

- **Síntoma en producción:** Si la FRA (`4 GB`) se llena por *archived logs* o *backups* sin purga, `ARCn` se detiene y la base de datos bloquea escrituras en espera `log file switch (archiving needed)`.
- **Causa raíz sistémica:** Ausencia de purga automatizada tras backup (`BACKUP ARCHIVELOG ALL DELETE INPUT`) y falta de alertas tempranas sobre `V$RECOVERY_FILE_DEST`.
- **Acciones preventivas:** Monitorizar `V$RECOVERY_FILE_DEST` en `scripts/lab5/15-health-check.sh`, programar `DELETE NOPROMPT OBSOLETE` en RMAN conforme a `RECOVERY WINDOW OF 7 DAYS` y aplicar el runbook `docs/runbooks/perdida-datafile.md` ante incidentes de almacenamiento.
