# Laboratorio 3: Instalación y Verificación del Entorno Oracle Database 26ai — Respuestas

- **Estudiante:** Francisco de Borja Nguema
- **Repositorio:** `ServerDeus23/oracle-database-lab`
- **Rama:** `chore/3-install-oracle-environment` (Refs #3)

---

## Secciones A - J: Entorno WSL 2, Docker y Contenedor `oralab-26ai`

1. **¿Por qué se ejecuta Docker directamente dentro de Ubuntu en WSL 2 y qué ventaja aporta frente a montajes en `/mnt/c`?**
   Evita la penalización de E/S del sistema de archivos cruzado Windows-Linux y permite que los volúmenes persistentes (`oralab-26ai-data`) residan en el sistema de archivos nativo `ext4` de Linux, garantizando el rendimiento y los permisos POSIX que exige Oracle Database.
2. **¿Qué comando verifica el estado de salud (`healthcheck`) y los puertos expuestos del contenedor Oracle?**
   `docker ps --filter name=oralab-26ai` (y `docker inspect -f '{{.State.Health.Status}}' oralab-26ai`).
3. **¿Qué función cumple el volumen persistente `oralab-26ai-data` montado en `/opt/oracle/oradata`?**
   Desacopla los datafiles, redo logs y controlfiles del ciclo de vida del contenedor, permitiendo recrear o actualizar el contenedor sin perder los esquemas ni los datos almacenados.
4. **¿Cuál es la diferencia arquitectónica entre la CDB (`FREE`) y la PDB (`FREEPDB1`)?**
   `FREE` es la Container Database raíz que gestiona los procesos en segundo plano y los metadatos del sistema, mientras que `FREEPDB1` es la Pluggable Database aislada donde residen los usuarios, tablespaces y esquemas de aplicación.
5. **¿Qué puerto utiliza el listener de Oracle Net para las conexiones SQL externas?**
   El puerto TCP `1521` mapeado del anfitrión al contenedor (`1521:1521`).

---

## Sección K: Estrategia de Secretos y Migraciones (`V000` y `V001`)

6. **¿Cómo se protege la seguridad de las credenciales en el repositorio Git?**
   Se excluye el archivo real `config/.env` mediante `.gitignore` (verificado con `git check-ignore -v config/.env`) y se versiona únicamente la plantilla sin valores reales `config/.env.example`.
7. **¿Qué objetos provisiona el script `V000`?**
   Crea los tablespaces dedicados y configura los parámetros base del entorno de negocio dentro de `FREEPDB1`.
8. **¿Qué esquemas de negocio crea el script `V001` y qué principio aplica?**
   Crea el usuario de práctica `ALUMNO` y los 5 esquemas de dominio (`ADMIN_ACADEMIA`, `ADMIN_CLINICA`, `ADMIN_RETAIL`, `ADMIN_LOGISTICA`, `ADMIN_FINTECH`), aplicando separación de privilegios y cuotas específicas por dominio.

---

## Secciones L - N: Herramientas Cliente, ORDS y Verificación Final

9. **¿Qué herramientas de línea de comandos y gráficas se configuraron para administrar `FREEPDB1`?**
   `SQL*Plus` (dentro del contenedor), `SQLcl` sobre Java en WSL 2, `Oracle SQL Developer` (extensión de VS Code en el puerto `1521`) y `Oracle Database Actions` vía ORDS.
10. **¿Qué función cumple ORDS y en qué URL/puerto queda accesible Database Actions?**
    Oracle REST Data Services actúa como capa intermedia HTTP/REST sobre la base de datos; en modo standalone expone SQL Developer Web / Database Actions en `http://localhost:8181/ords/alumno/_sdw/`.
11. **¿Qué valida el script consolidado `13-verificacion-final.sh`?**
    Comprueba de forma automatizada el estado `healthy` del contenedor, la apertura `READ WRITE` de `FREEPDB1`, la existencia de los esquemas de negocio, el funcionamiento de Java/SQLcl, la disponibilidad de ORDS y que `config/.env` esté ignorado por Git.
