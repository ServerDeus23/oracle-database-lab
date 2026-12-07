# Laboratorio 4: Oracle DBA Workflow I · Autopsia de la arquitectura — Respuestas y Bitácora

- **Estudiante:** Francisco de Borja Nguema
- **Repositorio:** `ServerDeus23/oracle-database-lab`
- **Rama:** `chore/7-dba-workflow-architecture` (Refs #7)

---

## Parte A — Punto de partida, línea base y control de versiones

1. **¿Por qué se crea una etiqueta anotada (`git tag -a lab3-final`) antes de iniciar el Laboratorio 4?**
   Porque establece un punto de restauración auditado y firmado en el historial de Git que marca la infraestructura base operativa del Lab 3. Si durante las pruebas de recuperación ante desastres o la inspección interna del Lab 4 se corrompe algún script o configuración, permite auditar diferencias (`git diff lab3-final`) o revertir el repositorio al estado exacto previo al laboratorio.

2. **¿Qué riesgo operativo previene trabajar en una rama dedicada (`chore/7-dba-workflow-architecture`) vinculada a un Issue?**
   Evita introducir scripts de diagnóstico o simulación de fallos sin revisar directamente en la rama principal (`main`), garantiza la trazabilidad entre el ticket de trabajo (`#7`), los commits y las evidencias (`script` y `spool`), y obliga a superar un control de calidad y seguridad (Pull Request) antes de integrar los cambios.

---

## Parte B — Caja de herramientas operativa (`scripts/ops/`) y backup físico en frío

3. **¿Qué función cumplen `sysdba.sh` y `ro.sh` dentro de `scripts/ops/`?**
   - `sysdba.sh` encapsula la conexión privilegiada (`AS SYSDBA`) contra el contenedor `oralab-26ai` leyendo las credenciales desde `config/.env` y `00-config.sh`, permitiendo ejecutar tareas administrativas y consultas sobre vistas dinámicas (`V$`) sin exponer contraseñas en el historial ni en los logs.
   - `ro.sh` ejecuta conexiones usando la cuenta dedicada de solo lectura (`OPS_RO` con rol `SELECT_CATALOG_ROLE`), aplicando el principio de mínimo privilegio para tareas de monitorización y autopsia sin riesgo de modificar datos o parámetros por error.

4. **¿Por qué un DBA toma un backup físico en frío (`backup-estado.sh`) antes de realizar pruebas de arquitectura o reubicación de archivos?**
   Porque garantiza una copia consistente a nivel de bloque de todos los *datafiles*, *controlfiles* y *online redo logs* (todos con el mismo SCN de cabecera al cerrarse la instancia limpiamente). Ante cualquier corrupción o fallo durante las prácticas de arranque por etapas, parámetros o movimiento de archivos, `restaurar-estado.sh` permite recuperar la instancia completa en segundos.


## Parte C — Diagnóstico inicial (`01-diagnostico-inicial.sh`) y cuenta de observabilidad (`OPS_RO`)

5. **¿Qué problema de persistencia detecta `01-diagnostico-inicial.sh` en los datafiles creados durante el Lab 3?**
   Cuando en Oracle se ejecuta `CREATE TABLESPACE ... DATAFILE 'archivo.dbf'` con una ruta relativa (sin ruta absoluta ni `DB_CREATE_FILE_DEST` apuntando al volumen persistente), Oracle crea el datafile dentro de `$ORACLE_HOME/dbs`. En un entorno Dockerizado como `oralab-26ai`, `$ORACLE_HOME/dbs` forma parte de la capa efímera del contenedor y no del volumen persistente `/opt/oracle/oradata`, por lo que esos datos desaparecerían si se elimina o recrea el contenedor.

6. **¿Por qué se crea la cuenta `OPS_RO` con `SELECT_CATALOG_ROLE` y se encapsula en `scripts/ops/ro.sh`?**
   Para aplicar el **principio de mínimo privilegio**: separa las tareas de diagnóstico, auditoría y observabilidad (que solo necesitan leer vistas del diccionario de datos `DBA_*` y vistas dinámicas de rendimiento `V$*`) de las operaciones administrativas destructivas (`SYSDBA`), reduciendo el riesgo de errores humanos o exposición de privilegios máximos en scripts de monitorización.


## Parte D — Backup físico en frío (`backup-estado.sh`) y prueba de persistencia (`03-prueba-persistencia.sh`)

7. **¿Por qué `backup-estado.sh` detiene la base de datos (`SHUTDOWN IMMEDIATE`) antes de empaquetar el volumen `oralab-26ai-data` con `HELPER_IMG`?**
   Para obtener una copia física en frío **consistente a nivel de bloque**: al cerrar la instancia limpiamente mediante `SHUTDOWN IMMEDIATE`, el proceso `DBWn` vuelca todos los bloques sucios del *Database Buffer Cache* a los *datafiles* y `CKPT` sincroniza el mismo *System Change Number* (SCN) en las cabeceras de todos los *datafiles* y *controlfiles*. Si se copiara el volumen en caliente sin modo `BACKUP` ni `ARCHIVELOG`, los archivos quedarían incoherentes (*fuzzy*) y no arrancarían al restaurar.

8. **¿Qué demuestra la prueba de persistencia (`03-prueba-persistencia.sh`) al eliminar el contenedor `oralab-26ai` y recrearlo con `05-crear-contenedor.sh` v2?**
   Demuestra el desacoplamiento total entre el **cómputo efímero** (el contenedor Docker) y el **almacenamiento persistente** (el volumen `oralab-26ai-data` montado en `/opt/oracle/oradata`). Al recrear el contenedor sin variables de contraseña ni creación inicial de base de datos, Oracle detecta los *controlfiles*, *datafiles* y *redo logs* existentes en el volumen y monta/abre la instancia con todos los usuarios y datos intactos, eliminando además superficie de ataque al dejar cerrado el puerto `8181`.


## Parte D — Migraciones `V002`/`V003`, backup físico en frío y prueba de persistencia

7. **¿Qué función cumplen las migraciones `V002__datos_demo_academia.sql` y `V003__cuentas_esquema_sin_password.sql`?**
   - `V002` crea y carga datos de referencia en el esquema `ADMIN_ACADEMIA` (`aca_estudiantes`, etc.) para disponer de objetos y bloques reales sobre los que realizar la autopsia y comprobar la persistencia tras recrear el contenedor.
   - `V003` convierte los esquemas propietarios de negocio en *Schema-Only Accounts* (`ALTER USER ... NO AUTHENTICATION`), impidiendo que nadie pueda iniciar sesión directamente con el usuario dueño de las tablas y reduciendo la superficie de ataque.

8. **¿Por qué `backup-estado.sh` detiene la base de datos (`SHUTDOWN IMMEDIATE`) antes de empaquetar el volumen `oralab-26ai-data`?**
   Para obtener una copia física en frío consistente a nivel de bloque: `DBWn` vuelca todos los bloques sucios del *Database Buffer Cache* a los *datafiles* y `CKPT` fija exactamente el mismo SCN en las cabeceras de todos los *datafiles* y *controlfiles*.

9. **¿Qué demuestra `03-prueba-persistencia.sh` al eliminar el contenedor `oralab-26ai` y recrearlo con `05-crear-contenedor.sh` v2?**
   Demuestra que el contenedor Docker es cómputo efímero y desechable mientras el almacenamiento persistente (`oralab-26ai-data` en `/opt/oracle/oradata`) conserva intactos los esquemas, datos (`ADMIN_ACADEMIA.ACA_ESTUDIANTES`) y usuarios comunes (`C##OPS_RO`), cerrando además el puerto innecesario `8181`.


## Parte D — Migraciones `V002`/`V003`, backup físico en frío y prueba de persistencia

7. **¿Qué función cumplen las migraciones `V002__datos_demo_academia.sql` y `V003__cuentas_esquema_sin_password.sql`?**
   - `V002` crea y carga datos de referencia en el esquema `ADMIN_ACADEMIA` (`aca_estudiantes`, etc.) para disponer de objetos y bloques reales sobre los que realizar la autopsia y comprobar la persistencia tras recrear el contenedor.
   - `V003` convierte los esquemas propietarios de negocio en *Schema-Only Accounts* (`ALTER USER ... NO AUTHENTICATION`), impidiendo que nadie pueda iniciar sesión directamente con el usuario dueño de las tablas y reduciendo la superficie de ataque.

8. **¿Por qué `backup-estado.sh` detiene la base de datos (`SHUTDOWN IMMEDIATE`) antes de empaquetar el volumen `oralab-26ai-data`?**
   Para obtener una copia física en frío consistente a nivel de bloque: `DBWn` vuelca todos los bloques sucios del *Database Buffer Cache* a los *datafiles* y `CKPT` fija exactamente el mismo SCN en las cabeceras de todos los *datafiles* y *controlfiles*.

9. **¿Qué demuestra `03-prueba-persistencia.sh` al eliminar el contenedor `oralab-26ai` y recrearlo con `05-crear-contenedor.sh` v2?**
   Demuestra que el contenedor Docker es cómputo efímero y desechable mientras el almacenamiento persistente (`oralab-26ai-data` en `/opt/oracle/oradata`) conserva intactos los esquemas, datos (`ADMIN_ACADEMIA.ACA_ESTUDIANTES`) y usuarios comunes (`C##OPS_RO`), cerrando además el puerto innecesario `8181`.


## Parte D — Migraciones `V002`/`V003`, backup físico en frío y prueba de persistencia

7. **¿Qué función cumplen las migraciones `V002__datos_demo_academia.sql` y `V003__cuentas_esquema_sin_password.sql`?**
   - `V002` carga 20.000 estudiantes, 40 asignaturas y 60.000 matrículas en `ADMIN_ACADEMIA` (tablespace `TBS_NEGOCIO`) y recolecta estadísticas (`DBMS_STATS`) para disponer de segmentos y bloques reales sobre los que realizar la autopsia.
   - `V003` convierte los 5 esquemas propietarios de negocio en *Schema-Only Accounts* (`ALTER USER ... NO AUTHENTICATION`), impidiendo inicios de sesión directos con los dueños de las tablas y reduciendo la superficie de ataque.

8. **¿Por qué `backup-estado.sh` detiene la base de datos (`SHUTDOWN IMMEDIATE`) antes de empaquetar el volumen `oralab-26ai-data`?**
   Para obtener una copia física en frío consistente a nivel de bloque: `DBWn` vuelca todos los bloques sucios del *Database Buffer Cache* a los *datafiles* y `CKPT` sincroniza exactamente el mismo SCN en las cabeceras de todos los *datafiles* y *controlfiles*.

9. **¿Qué demuestra `03-prueba-persistencia.sh` al eliminar el contenedor `oralab-26ai` y recrearlo con `05-crear-contenedor.sh` v2?**
   Demuestra que el contenedor Docker es cómputo efímero y desechable mientras el almacenamiento persistente (`oralab-26ai-data` en `/opt/oracle/oradata`) conserva intactos los esquemas, los 20.000 estudiantes y la cuenta común `C##OPS_RO`, cerrando además el puerto innecesario `8181`.

---

## Parte E — Arquitectura de la instancia (`05-*`) y arranque por etapas (`06-*`)

10. **¿Cuál es la diferencia fundamental entre la *Instancia Oracle* y la *Base de Datos Oracle*?**
    - La **Instancia** es el componente volátil en memoria RAM y CPU: está formada por las áreas de memoria compartida (**SGA** — *System Global Area*) y los **procesos en segundo plano** (`PMON`, `SMON`, `DBWn`, `LGWR`, `CKPT`, `RECO`). Solo existe mientras el servicio está arrancado.
    - La **Base de Datos** es el conjunto persistente de archivos físicos almacenados en disco dentro del volumen `/opt/oracle/oradata`: **datafiles** (`.dbf`), **controlfiles** (`.ctl`) y **online redo logs** (`.log`).

11. **¿Qué recursos lee y abre Oracle exactamente en cada etapa de arranque (`NOMOUNT`, `MOUNT`, `OPEN`)?**
    - **`NOMOUNT`:** Lee únicamente el archivo de parámetros (`SPFILEFREE.ora` o `PFILE`), reserva la SGA en memoria RAM y arranca los procesos en segundo plano (`ora_*_FREE`). En esta fase aún no sabe dónde están los *datafiles*.
    - **`MOUNT`:** Abre y lee los *controlfiles* (`control01.ctl`, `control02.ctl`) indicados en el parámetro `CONTROL_FILES`. Conoce la estructura física de la base de datos (nombres y rutas de *datafiles* y *redo logs*), pero aún no abre los datos al usuario; es la fase empleada para tareas de recuperación, cambio de modo `ARCHIVELOG` o renombrado de *datafiles*.
    - **`OPEN`:** Abre todos los *datafiles* y *online redo logs* de `CDB$ROOT`, comprueba la coherencia de los SCN de cabecera (ejecutando *Crash Recovery* con `SMON` si fuera necesario) y deja la base disponible para conexiones normales (abriendo posteriormente la PDB `FREEPDB1` en modo `READ WRITE`).


## Parte F — Parámetros (`SPFILE`/`PFILE`), Memoria (`SGA`/`PGA`) y Caché

12. **¿Qué diferencia existe entre `SPFILE` y `PFILE`, y qué significa cada opción de `SCOPE` en `ALTER SYSTEM SET`?**
    - **`SPFILE` (*Server Parameter File*):** Archivo binario persistente en el servidor (`spfileFREE.ora`) que Oracle lee al arrancar en `NOMOUNT` y puede modificar en caliente mediante `ALTER SYSTEM`. Nunca debe editarse con un editor de texto porque se corrompe.
    - **`PFILE` (*Parameter File*):** Archivo de texto plano (`initFREE.ora`) legible por humanos, generado mediante `CREATE PFILE FROM SPFILE`, útil como respaldo documentado o para arrancar la instancia si el `SPFILE` se daña.
    - **`SCOPE = MEMORY`:** Aplica el cambio solo en la instancia en ejecución; se pierde al reiniciar.
    - **`SCOPE = SPFILE`:** Escribe el cambio solo en el archivo binario para el próximo arranque; obligatorio para parámetros estáticos (`ISSYS_MODIFIABLE = FALSE`, como `PROCESSES` o `CONTROL_FILES`).
    - **`SCOPE = BOTH`:** Aplica el cambio inmediatamente en memoria y lo persiste en el `SPFILE` (solo válido para parámetros dinámicos).

13. **¿Qué estructuras componen la `SGA` frente a la `PGA` y qué demuestra el experimento de caché (`08-experimento-cache.sql`)?**
    - La **`SGA` (*System Global Area*)** es memoria compartida entre todos los procesos servidor y de fondo; contiene el **Database Buffer Cache** (bloques de datos leídos de disco), el **Shared Pool** (*Library Cache* con planes de ejecución compilados y *Data Dictionary Cache*), el **Redo Log Buffer** y el **Large Pool**.
    - La **`PGA` (*Program Global Area*)** es memoria privada no compartida de cada proceso servidor (*Server Process*), usada para ordenaciones (`SORT`), *hash joins*, variables de sesión y cursores privados.
    - El experimento demuestra que la primera lectura de una tabla trae los bloques desde disco al *Buffer Cache* generando lecturas físicas (`physical reads`), mientras que las ejecuciones posteriores los encuentran ya en RAM (`consistent gets` sin `physical reads`), reduciendo drásticamente la latencia de E/S.

14. **¿Cuál es la diferencia entre un *Hard Parse* y un *Soft Parse* en el *Shared Pool*?**
    - En un **Hard Parse**, Oracle no encuentra la sentencia SQL en el *Library Cache* (por ejemplo, al cambiar literales en lugar de usar *bind variables*), por lo que debe analizar la sintaxis, validar permisos en el diccionario y calcular el plan óptimo de ejecución con el optimizador (costoso en CPU y contención de *latches*).
    - En un **Soft Parse**, la sentencia coincide exactamente con un cursor ya almacenado en el *Library Cache*, reutilizando directamente su plan de ejecución generado previamente.

## Parte G — Procesos en segundo plano (`09-*`), Multitenant y Diccionario de Datos (`10-*`)

15. **¿Qué función desempeña cada uno de los 5 procesos obligatorios en segundo plano de Oracle (`PMON`, `SMON`, `DBWn`, `LGWR`, `CKPT`)?**
    - **`PMON` (*Process Monitor*):** Limpia procesos de usuario caídos, libera sus bloqueos (*locks*) y memoria PGA, revierte transacciones interrumpidas y registra dinámicamente la instancia en el *Listener* junto a `LREG`.
    - **`SMON` (*System Monitor*):** Ejecuta la recuperación automática de instancia (*Crash/Instance Recovery*) tras un cierre abrupto leyendo los *online redo logs*, fusiona espacio libre contiguo y limpia segmentos temporales huérfanos.
    - **`DBWn` (*Database Writer*):** Escribe bloques modificados (*dirty buffers*) desde el *Database Buffer Cache* de la SGA hacia los *datafiles* en disco de forma asíncrona y por lotes.
    - **`LGWR` (*Log Writer*):** Vuelca secuencialmente los registros de cambio del *Redo Log Buffer* a los *online redo logs* en disco antes de confirmar un `COMMIT` (*Write-Ahead Logging*).
    - **`CKPT` (*Checkpoint Process*):** Señaliza a `DBWn` en los eventos de *checkpoint* y actualiza las cabeceras de todos los *datafiles* y *controlfiles* con el nuevo SCN sincronizado.

16. **¿Qué ventaja operativa aporta la arquitectura Multitenant (`CDB$ROOT` + `FREEPDB1`) comprobada en `10-ciclo-vida-pdb.sh`?**
    Permite consolidar múltiples bases de datos conectables (PDB) compartiendo una única instancia en memoria (SGA y procesos de fondo), permitiendo crear, cerrar, abrir en modo `READ ONLY`, clonar o eliminar una PDB (`PDB_LAB4`) sin detener `CDB$ROOT` ni afectar a `FREEPDB1`.

17. **¿Qué diferencia hay entre los prefijos de vistas `USER_*`, `ALL_*`, `DBA_*`, `CDB_*` y `V$*`?**
    - **`USER_*`:** Objetos propiedad del usuario conectado (656 vistas).
    - **`ALL_*`:** Objetos propios más aquellos sobre los que tiene privilegios de acceso (590 vistas).
    - **`DBA_*`:** Todos los objetos dentro del contenedor actual (1.309 vistas).
    - **`CDB_*`:** Vista consolidada de todos los contenedores abiertos mediante `CON_ID` (1.307 vistas).
    - **`V$*` (*Dynamic Performance Views*):** Vistas dinámicas alimentadas desde estructuras en memoria `X$` y los *controlfiles* (921 vistas).

---

## Parte H — Almacenamiento físico (`11-*`), Bloques de 8 KB (`12-*`), Capacidad (`13-*`) y Filas Migradas (`14-*`)

18. **¿Cuál es la jerarquía lógica de almacenamiento de Oracle desde el nivel más alto hasta el disco?**
    **Tablespace** $\rightarrow$ **Segmento** $\rightarrow$ **Extensión (*Extent*)** $\rightarrow$ **Bloque de datos Oracle** (`8192 bytes` / `8 KB`) $\rightarrow$ **Bloque del Sistema Operativo**.

19. **¿Qué información codifica un `ROWID` extendido y qué muestra el volcado de un bloque (`ALTER SYSTEM DUMP DATAFILE`)?**
    - Un `ROWID` de 18 caracteres en Base64 codifica cuatro coordenadas físicas: **Objeto de datos** (`DATA_OBJECT_ID`), **Archivo relativo** (`RELATIVE_FNO`), **Número de bloque** (`BLOCK_ID`) y **Ranura de fila** (`ROW_NUMBER`).
    - El volcado (`DUMP`) del bloque de 8 KB muestra su cabecera común, la lista de transacciones interesadas (*ITL*), el directorio de filas (*Row Directory*), el espacio libre central y los datos reales almacenados desde el final del bloque hacia arriba.

20. **¿Qué es una *fila migrada* (*Row Migration*), por qué ocurre y cómo penaliza el rendimiento?**
    Ocurre cuando un `UPDATE` hace crecer una fila más allá del `PCTFREE` disponible en su bloque original. Oracle deja la cabecera original (`fb: --H-----`) apuntando al nuevo bloque (`nrid`), obligando a realizar lecturas lógicas adicionales (`table fetch continued row`) en cada acceso por índice.
