# RutasVenezuela — Plataforma de Gestión Turística, Patrimonial y Movilidad

**RutasVenezuela** es una aplicación web integral construida con **Python (Flask)**, **Oracle Database**, **JavaScript/HTML5/CSS3** y **JasperReports** para gestionar hitos patrimoniales, rutas turísticas fijas y dinámicas, movilidad y accesibilidad, experiencias y pasaporte cultural, realidad aumentada, reportes ejecutivos (`RP-01` a `RP-10`) y control de seguridad y auditoría por roles.

---

## Tabla de Contenidos

1. [Arquitectura General](#arquitectura-general)
2. [Requerimientos Mínimos](#requerimientos-mínimos)
3. [Estructura del Proyecto](#estructura-del-proyecto)
4. [Guía Paso a Paso de Despliegue y Ejecución](#guía-paso-a-paso-de-despliegue-y-ejecución)
   - [Paso 1: Preparar el proyecto](#paso-1-preparar-el-proyecto)
   - [Paso 2: Configurar Oracle Database y cargar los scripts SQL](#paso-2-configurar-oracle-database-y-cargar-los-scripts-sql)
   - [Paso 3: Configurar variables de entorno (`.env`)](#paso-3-configurar-variables-de-entorno-env)
   - [Paso 4: Crear el entorno virtual Python e instalar dependencias](#paso-4-crear-el-entorno-virtual-python-e-instalar-dependencias)
   - [Paso 5: Verificar el motor de reportes JasperReports](#paso-5-verificar-el-motor-de-reportes-jasperreports)
   - [Paso 6: Ejecutar la aplicación](#paso-6-ejecutar-la-aplicación)
5. [Cuentas de Prueba y Matriz de Roles](#cuentas-de-prueba-y-matriz-de-roles)
6. [Verificación Rápida y Solución de Problemas](#verificación-rápida-y-solución-de-problemas)

---

## Arquitectura General

- **Frontend (`public/`)**: Aplicación web multipanel en HTML5, CSS3 y JavaScript (sin frameworks de compilación), con soporte de visualización 3D/RA.
- **Backend (`app.py` + `backend/`)**: Servidor **Flask** que sirve los archivos estáticos, expone la API REST (`/api/*`), valida permisos por rol (`backend/authz.py`) y gestiona el pool de conexiones hacia Oracle mediante `oracledb` en modo *Thin* (no requiere Oracle Instant Client).
- **Base de Datos (`db/`)**: Esquema en **Oracle Database** dividido en 3 módulos funcionales (`m1` Patrimonio/Territorio, `m2` Movilidad/Rutas/Incidencias, `m3` Actores/Experiencias/Evaluaciones), datos de prueba (`tests/datos.sql`) y capa de seguridad DCL + vistas + auditoría (`seguridad/01_seguridad_simple.sql`).
- **Motor de Reportes (`reports/`)**: Plantillas **JasperReports 6.21.3** (`.jrxml` y `.jasper` precompilados) ejecutadas mediante `JasperRunner.java` usando Java y `ojdbc8.jar` para exportar a HTML o PDF.

---

### Software Requerido
1. **Oracle Database 21c Express Edition (`XE`)** o superior, con la Pluggable Database **`XEPDB1`** activa y el listener escuchando en el puerto `1521` (por defecto `localhost:1521/XEPDB1`).
   - Se recomienda contar con **SQL\*Plus**, **SQLcl** o **Oracle SQL Developer** para ejecutar los scripts `.sql`.
2. **Python 3.11 o superior**.
   - Dependencias Python requeridas:
     - `Flask >= 3.1.3`
     - `oracledb >= 26.2.0`
     - `python-dotenv >= 1.2.4`
     - `Werkzeug >= 3.1.9`
3. **Java JDK / JRE 8 o superior** *(necesario únicamente para ejecutar/compilar los reportes JasperReports; probado con el JDK de Oracle 21c XE y con OpenJDK 17 Temurin)*.
   - *Nota*: Los `.jar` de JasperReports 6.21.3 y los archivos `.jasper` compilados ya vienen incluidos en el repositorio, por lo que **no hace falta instalar Maven** salvo que se modifiquen plantillas o se desee regenerar `reports/lib/`.
4. **Navegador web moderno**: Google Chrome, Microsoft Edge o Mozilla Firefox actualizado (con soporte ES6 y WebGL para el Visor RA).

---

## Estructura del Proyecto

```text
C:\rutasvenezuela\
├── app.py                          # Punto de entrada del servidor Flask
├── .env                            # Variables de entorno
├── backend/
│   ├── authz.py                    # Control de acceso por rol, sesiones y auditoría API
│   ├── db.py                       # Pool de conexiones Oracle
│   ├── validation.py               # Validaciones de payloads y fechas
│   └── routes/                     # Blueprints REST (auth, hitos, rutas, recorridos, reportes, jasper, seguridad, etc.)
├── db/
│   ├── ejecutar_todo.sql           # Script maestro: limpia, crea tablas/triggers/SP/funciones y carga datos
│   ├── m1/                         # Módulo 1: Territorio, hitos, horarios, eventos, anclajes
│   ├── m2/                         # Módulo 2: Vías, paradas, rutas fijas/dinámicas, recorridos, incidencias
│   ├── m3/                         # Módulo 3: Actores (Visitante, Guía, Comercio, Institución), experiencias, credenciales
│   ├── seguridad/
│   │   └── 01_seguridad_simple.sql # Vistas, roles y auditoría
│   └── tests/
│       ├── create_user.sql         # Crea el usuario Oracle `rutas` con sus privilegios base
│       └── datos.sql               # Dataset de prueba completo para M1, M2 y M3
├── public/
│   ├── index.html                  # Shell principal de la aplicación
│   ├── assets/                     # CSS, JS
│   └── views/                      # Vistas parciales HTML
└── reports/
    ├── jrxml/                      # Plantillas fuente RP-01.jrxml .. RP-10.jrxml
    ├── jasper/                     # Plantillas compiladas RP-01.jasper .. RP-10.jasper
    ├── lib/                        # Dependencias de JasperReports
    └── runner/                     # JasperRunner.java, classes/JasperRunner.class, pom.xml y setup_jasper.ps1
```

---

## Guía Paso a Paso de Despliegue y Ejecución

### Paso 1: Preparar el proyecto

Ubica el proyecto en su directorio raíz (por ejemplo `C:\rutasvenezuela`) y abre una terminal **PowerShell** dentro de dicha carpeta:

```powershell
cd C:\rutasvenezuela
```

---

### Paso 2: Configurar Oracle Database y cargar los scripts SQL

Asegúrate de que el servicio de Oracle Database y el listener (`OracleOraDB21Home1TNSListener` y `OracleServiceXE`) estén iniciados en Windows.

#### 2.1. Crear el usuario del esquema (`rutas`)
Conéctate a la PDB **`XEPDB1`** como administrador (`SYS AS SYSDBA` o `SYSTEM`) y ejecuta [db/tests/create_user.sql]

```powershell
sqlplus system/<PASSWORD_ADMIN>@localhost:1521/XEPDB1 @db\tests\create_user.sql
```

Esto crea el usuario `rutas` (contraseña por defecto en el script: `Admin2805`)

#### 2.2. Crear tablas, triggers, procedimientos, funciones y datos de prueba
El script maestro [db/ejecutar_todo.sql](file:///C:/rutasvenezuela/db/ejecutar_todo.sql) utiliza rutas relativas (`@@m1/...`, `@@m2/...`, `@@m3/...`, `@@tests/datos.sql`). Por eso es importante **ubicarse dentro de la carpeta `db\`** antes de lanzar SQL\*Plus:

```powershell
Push-Location C:\rutasvenezuela\db
sqlplus rutas/Admin2805@localhost:1521/XEPDB1 @ejecutar_todo.sql
Pop-Location
```

> **Nota:** Al finalizar `ejecutar_todo.sql`, el paso 5 ejecuta una consulta sobre `user_objects WHERE status <> 'VALID'`. Debe devolver cero filas inválidas (*no rows selected*).

#### 2.3. Cargar el módulo de seguridad (Roles, Vistas y Auditoría)
Ejecuta el script aditivo [db/seguridad/01_seguridad_simple.sql](file:///C:/rutasvenezuela/db/seguridad/01_seguridad_simple.sql) conectado como `rutas`:

```powershell
sqlplus rutas/Admin2805@localhost:1521/XEPDB1 @db\seguridad\01_seguridad_simple.sql
```

Este script crea sin alterar los scripts base (`m1`, `m2`, `m3`, `tests`):
- **Tabla y triggers de auditoría**: `AUDITORIA_SEGURIDAD`, procedimiento `sp_registrar_auditoria` y triggers sobre `Hito`, `Incidencia`, `Experiencia` y `CredencialAcceso`.
- **Vistas de seguridad (enmascaramiento/ocultación de columnas sensibles)**: `V_SEG_USUARIOS`, `V_SEG_VISITANTES_PUBLICO`, `V_SEG_COMERCIOS_PUBLICO`, `V_SEG_GUIAS_PUBLICO`, `V_SEG_INCIDENCIAS_PUBLICO`, `V_SEG_HITOS_DISPONIBLES`.
- **Roles DCL y privilegios `GRANT`/`REVOKE`**: `rol_publico`, `rol_visitante`, `rol_guia`, `rol_comercio` y `rol_institucion`.

---

### Paso 3: Configurar variables de entorno (`.env`)

Crea un archivo llamado `.env` en la raíz `C:\rutasvenezuela\.env` con los datos de conexión a Oracle:

```env
DB_USER=rutas
DB_PASSWORD=Admin2805
DB_CONNECT_STRING=localhost:1521/XEPDB1

# Opcionales
PORT=3000
FLASK_SECRET_KEY=cambia-esta-clave-en-produccion
```

> **Importante:** Si cambiaste la contraseña o el servicio de Oracle (por ejemplo, otro puerto o PDB), ajusta `DB_USER`, `DB_PASSWORD` y `DB_CONNECT_STRING`. El archivo `.env` ya está excluido en `.gitignore`.

---

### Paso 4: Crear el entorno virtual Python e instalar dependencias

Desde `C:\rutasvenezuela` en PowerShell:

```powershell
# 1. Crear el entorno virtual
python -m venv .venv

# 2. Activar el entorno virtual
.\.venv\Scripts\Activate.ps1

# 3. Actualizar pip e instalar librerías requeridas
python -m pip install --upgrade pip
pip install Flask oracledb python-dotenv Werkzeug
```

*(Si PowerShell bloquea la activación de scripts, ejecuta previamente: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`).*

---

### Paso 5: Verificar el motor de reportes JasperReports

La aplicación busca Java automáticamente en el JDK de Oracle 21c XE (`C:\app\moren_y5x08d4\product\21c\dbhomeXE\jdk\bin\java.exe`) o, en su defecto, en el `java` disponible en el `PATH` del sistema (`java -version`).

El repositorio ya incluye:
- Los archivos compilados `.jasper` en [reports/jasper/](file:///C:/rutasvenezuela/reports/jasper).
- Las librerías JAR en [reports/lib/](file:///C:/rutasvenezuela/reports/lib).
- El ejecutor Java compilado en `reports/runner/classes/JasperRunner.class`.

Solo necesitas ejecutar [reports/runner/setup_jasper.ps1](file:///C:/rutasvenezuela/reports/runner/setup_jasper.ps1) si deseas descargar nuevamente las dependencias Maven o recompilar `JasperRunner.java` (ajustando la variable `$jdkHome` dentro del script si tu JDK está en otra ruta):

```powershell
.\reports\runner\setup_jasper.ps1
```

Si modificas alguna plantilla `.jrxml` en `reports/jrxml/`, puedes recompilar todas las plantillas ejecutando:

```powershell
java -cp "reports\runner\classes;reports\lib\*" JasperRunner compile reports\jrxml reports\jasper
```

---

### Paso 6: Ejecutar la aplicación

Con el entorno virtual `.venv` activado en `C:\rutasvenezuela`:

```powershell
python app.py
```

*(O directamente sin activar el entorno: `.\.venv\Scripts\python.exe app.py`).*

Verás en consola:
```text
RutasVenezuela (M1 + M2 + M3 - Flask) corriendo en: http://localhost:3000
```

Abre tu navegador web en:
- **http://localhost:3000** (o **http://127.0.0.1:3000**)

---

## Cuentas de Prueba y Matriz de Roles

Si cargaste [db/tests/datos.sql](file:///C:/rutasvenezuela/db/tests/datos.sql), puedes iniciar sesión con cualquiera de las siguientes credenciales según el rol:

| Rol | Identificador | Contraseña | Acceso principal | Reportes permitidos |
| :--- | :--- | :--- | :--- | :--- |
| **Visitante** | `P-99887766` *(o `V-28111222`, `V-30222333`, `V-25999000`)* | `PassVis#03` *(o `#01`, `#02`, `#04`)* | Catálogo de hitos/rutas, rutas dinámicas propias, recorridos propios, visor RA, canje de experiencias y evaluaciones | Sin acceso a módulo de reportes (`403`) |
| **Guía** | `LIC-101` *(o `LIC-102`, `LIC-103`)* | `PassGuia#01` *(o `#02`, `#03`)* | Consulta territorial y rutas, gestión de experiencias/incidencias, consulta de recorridos | `RP-07`, `RP-09` |
| **Comercio** | `J-30123456-7` *(o `J-40987654-3`, `J-50112233-9`)* | `PassCom#01` *(o `#02`, `#03`)* | Gestión de sus propias experiencias turísticas y validación/canje de credenciales de acceso | `RP-07`, `RP-08` |
| **Institución** | `G-20000111-1` *(o `G-20000222-2`)* | `PassInst#01` *(o `#02`)* | Administración completa: territorio, hitos, anclajes RA, vías, paradas, rutas fijas, incidencias, **auditoría de seguridad** y todos los reportes | `RP-01` a `RP-10` y Mapa de Afluencia |

---

## Verificación Rápida y Solución de Problemas

### Endpoints de diagnóstico
- **Estado de Oracle**: `GET http://localhost:3000/api/health` (con `?retry=1` fuerza reconexión del pool).
- **Estado de JasperReports** *(requiere sesión de Institución, Comercio o Guía)*: `GET http://localhost:3000/api/jasper/status`.

### Problemas comunes
1. **Error `ORA-01017` o `DPY-6005` al iniciar / consultar `/api/health`**:
   - Verifica que el servicio de Oracle Database XE y el listener estén corriendo.
   - Confirma que `DB_USER`, `DB_PASSWORD` y `DB_CONNECT_STRING` en `.env` coinciden con la PDB `XEPDB1`.
   - Si modificaste `.env` mientras el servidor estaba encendido, recarga `/api/health?retry=1` o reinicia `python app.py`.
2. **Error al ejecutar `ejecutar_todo.sql` (`SP2-0310: unable to open file`)**:
   - Asegúrate de ejecutar `sqlplus` posicionado **dentro de `C:\rutasvenezuela\db`**, ya que los comandos `@@` resuelven rutas relativas al directorio actual.
3. **Los reportes PDF/HTML fallan o indican que falta Java**:
   - Ejecuta `java -version` en PowerShell para confirmar que Java 8+ está instalado y accesible en el `PATH` (o en la ruta de Oracle XE JDK).
   - Comprueba que existan los archivos `.jasper` en `reports/jasper/` y los `.jar` en `reports/lib/`.
4. **El puerto `3000` ya está en uso**:
   - Define otro puerto en `.env`, por ejemplo `PORT=3001`, y reinicia `python app.py`.
