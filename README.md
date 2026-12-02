# RutasVenezuela

Plataforma web de rutas turísticas y culturales de Venezuela. El repositorio
contiene los scripts Oracle del proyecto y una aplicación Flask que expone los
datos y reportes a la interfaz web.

## Estructura

```text
backend/            API Flask (rutas por módulo)
db/
  00_create_user.sql        Crea el usuario de trabajo (ejecutar como admin)
  m1/                       Scripts del Módulo 1
  m2/                       Scripts del Módulo 2
  m3/03_tablas_m3.sql       Tablas base del Módulo 3
public/                     Interfaz web (HTML/CSS/JS)
```

## Orden de ejecución

El orden **no** es simplemente `01`, `02`, `03` dentro de cada carpeta. Hay
dependencias entre módulos y el orden recomendado es:

### Fase 0: usuario (conexión administrador)

1. `db/00_create_user.sql`

### Fase 1: creación de tablas

El orden dentro de esta fase importa:

1. `db/m3/03_tablas_m3.sql`
   - Crea `Usuario`, `Institucion`, `Visitante` y `Guia`, que usa M2.
2. `db/m1/01_tablas_m1.sql`
   - Crea `Estado`, `Municipio`, `Parroquia`, `Hito`, `Horario`, `Evento`,
     `esSedeDe`, `Categoria`, `Pertenece` y `PuntoAnclaje`.
3. `db/m2/01_tablas_m2.sql`
   - Sus FKs apuntan a `Hito` y `Municipio` (M1) y a `Usuario`, `Institucion`,
     `Visitante` y `Guia` (M3). Por eso M3 y M1 deben existir antes.

> **Cuidado:** no ejecutes `db/m1/01_tablas_m1.sql` sobre una base que ya tiene
> las tablas de M2. Ese script hace `DROP TABLE ... CASCADE CONSTRAINTS` y eso
> elimina las FKs de M2 que apuntan a `Hito`/`Municipio`, aunque las tablas de M2
> sigan existiendo. Para recargar solo datos de M1 usa `05_datos_m1.sql`; para
> reconstruir tablas, hazlo desde cero en el orden M3 → M1 → M2.

### Fase 2: triggers

4. `db/m1/02_triggers_m1.sql`
5. `db/m2/02_triggers_m2.sql`

`db/m1/02_triggers_m1.sql` incluye `trg_hito_politica_borrado`, que consulta
`SeConformaPor` (M2). Si se ejecuta antes de crear esa tabla, el trigger queda
`INVALID`; se recompila cuando la tabla exista. Para evitarlo, ejecutarlo
después de `db/m2/01_tablas_m2.sql`.

### Fase 3: procedimientos

6. `db/m1/03_procedimientos_m1.sql`
7. `db/m2/03_procedimientos_m2.sql`

`sp_eliminar_o_baja_hito` (M1) también consulta `SeConformaPor` (M2), por la
misma razón que el trigger anterior.

### Fase 4: funciones

8. `db/m1/04_funciones_m1.sql`
9. `db/m2/04_funciones_m2.sql`

### Fase 5: datos de prueba

10. `db/m1/05_datos_m1.sql`
11. `db/m2/05_datos_prueba_m2.sql`

`05_datos_m1.sql` limpia datos de M1 **y referencias de M2** antes de recargar
los hitos. Por eso debe ejecutarse antes de `05_datos_prueba_m2.sql`; si se
ejecuta después, borra los datos de M2 ya cargados.

### Fase 6: reportes e índices

12. `db/m1/06_reportes_m1.sql`
13. `db/m1/07_indices_m1.sql`

`06_reportes_m1.sql` usa tablas de M2 y la función `fn_hito_disponible_hoy` de
`04_funciones_m1.sql`. Debe ejecutarse después de ambas.

### Si solo trabajas en M1

No hay script maestro por ahora: hay que ejecutar los archivos en el orden de
las fases anteriores. Para M1 lo importante es que **M1 depende de M2/M3 en
algunos puntos**, y M2 depende de M1:

- M2 referencia `Hito` y `Municipio` de M1, por eso M1 va antes que M2.
- M1 referencia `SeConformaPor`, `Recorrido` e `Incidencia` de M2 en el trigger
  `trg_hito_politica_borrado`, en `sp_eliminar_o_baja_hito` y en los reportes.
- `05_datos_m1.sql` borra referencias de M2 antes de recargar los hitos.

Por eso el orden no es "todo M1 y después todo M2", sino:

```text
tablas:        M3 -> M1 -> M2
triggers:      M1 -> M2
procedimientos:M1 -> M2
funciones:     M1 -> M2
datos:         M1 -> M2
reportes:      M1
```

Si vas a probar **solo M1** en una base limpia, puedes ejecutar a mano:

```text
@db/m1/01_tablas_m1.sql
@db/m1/02_triggers_m1.sql
@db/m1/03_procedimientos_m1.sql
@db/m1/04_funciones_m1.sql
@db/m1/05_datos_m1.sql
@db/m1/06_reportes_m1.sql
@db/m1/07_indices_m1.sql
```

Pero ten en cuenta:

- Los scripts de M1 que consultan tablas de M2 quedarán `INVALID` hasta que
  existan esas tablas; es normal y se recompilan solos al usarlos.
- Si ya tienes M2 cargado, **no vuelvas a ejecutar `01_tablas_m1.sql`**: su
  `DROP TABLE ... CASCADE CONSTRAINTS` borra las FKs de M2. Para recargar datos,
  ejecuta solo `05_datos_m1.sql`.
- Si quieres el entorno completo y desde cero, ejecuta los scripts de las tres
  carpetas en el orden de las fases anteriores.

## Notas importantes

### `Evento` y `esSedeDe`

Se implementaron en M1 siguiendo el `Esquema Lógico.pdf`:

```text
Evento(idE, nombre, descripcion, fechaInicio, fechaFin)
esSedeDe(idE, nombreH, nombreP, nombreM, nombreE)   -- Regla 8
```

- `Evento.idE` es `GENERATED ALWAYS AS IDENTITY`.
- `esSedeDe` tiene PK `(idE, nombreH, nombreP, nombreM, nombreE)`.
- `esSedeDe.idE` referencia `Evento` con `ON DELETE CASCADE`.
- `esSedeDe` referencia `Hito` con `ON DELETE CASCADE`.
- El trigger `trg_essede_min_hito` impide borrar la última sede de un evento
  que sigue existiendo, igual que `trg_pertenece_min_categoria` hace con la
  Regla 9.
- `05_datos_m1.sql` carga dos eventos de prueba con sus sedes.

### Limpieza de `05_datos_m1.sql`

El bloque defensivo borra primero las tablas hijas y después las padres:

```text
Incidencia (solo filas con hito)
AllegadaA
SeConformaPor
Recorrido
Ruta
esSedeDe
Evento
Hito
...
```

Esto evita depender del orden de las cascadas. En particular:

- `Recorrido -> Ruta` **no** tiene `ON DELETE CASCADE`.
- `AllegadaA -> Hito` **no** tiene `ON DELETE CASCADE`.
- `SeConformaPor -> Ruta` sí tiene `ON DELETE CASCADE`, pero se borra
  explícitamente para dejar clara la intención.
- `esSedeDe` se borra antes de `Evento` y de `Hito`. Aunque ambas FKs tienen
  `ON DELETE CASCADE`, el trigger `trg_essede_min_hito` está deshabilitado
  durante la limpieza, así que el borrado explícito mantiene el orden claro.
- `Horario`, `Pertenece` y `PuntoAnclaje` se eliminan por cascada desde
  `Hito`. **No** conviene borrar `Pertenece` antes de `Hito`, porque
  `trg_pertenece_min_categoria` impediría dejar un hito sin categorías.

Cuando se implementen las tablas de M3 que referencian `Hito` (por ejemplo
credenciales o evaluaciones), hay que agregarlas a este bloque antes de
`DELETE FROM Hito;` si sus FKs no tienen `ON DELETE CASCADE`.

### Reportes

La API de reportes de M1 está en `backend/routes/reportes_m1.py` y consulta:

- `vw_rp01_afluencia_hitos` para RP-01.
- `vw_rp02_conservacion_hitos` para RP-02.
- `vw_rp03_hitos_sin_ruta` para RP-03.
- `vw_ficha_hitos` para RF-05/RF-06 (también usada por `backend/routes/hitos.py`
  en `/api/hitos` y `/api/hitos/ficha`).

Los endpoints aplican filtros y un orden por defecto en el servidor. La tabla de
la interfaz agrega ordenamiento por columna y paginación en el cliente
(`public/views/reportes-m1.html`). Si se exige paginación en el servidor, hay
que agregar `page`/`pageSize` a los endpoints y ajustar el frontend.

## Notas Módulo 1 (Juan)

- **RF-10 (baja de hito):** `sp_eliminar_o_baja_hito` elimina físicamente el hito si no tiene dependencias en rutas (`SeConformaPor`); si las tiene, lo pasa a `cerrado permanentemente` (baja lógica) para preservar el historial.
- **Reportes:** RP-01, RP-02 y RP-03 están integrados de forma nativa en la app (`public/views/reportes-m1.html`) con paginación en cliente (5/10/20), orden por columna, búsqueda/filtros y exportación CSV. RP-02 cuenta como hitos afectados a `en restauracion` y `clausurado temporalmente`, y el promedio de días sin servicio se calcula sobre todas las filas del reporte.
- **Renombrado de territorio:** por integridad referencial (Oracle no tiene `ON UPDATE CASCADE` sobre las claves naturales compuestas), el renombrado de Estado/Municipio/Parroquia solo se permite cuando la unidad no tiene dependientes. Si tiene dependientes, la API responde `409` con un mensaje claro. En la UI el botón de renombrar se deshabilita cuando hay dependientes.
- **Modelos 3D (RF-07):** el backend expone `POST /api/anclajes/modelo` (multipart/form-data, campo `archivo`) que valida extensión `.glb/.gltf`, tamaño máximo 20 MB, guarda en `public/assets/models/` y devuelve `codRecurso3D`. El frontend de `admin-anclajes.html` sube el archivo antes de crear/actualizar el anclaje. Si el archivo ya existe, se agrega un sufijo timestamp.
- **Leaflet local:** las vistas de mapa usan Leaflet 1.9.4 servido desde `public/assets/vendor/leaflet/` para no depender del CDN. Las teselas de OpenStreetMap siguen requiriendo internet para el mapa base.
- **Valoraciones (RF-06):** la ficha de hito muestra la sección de valoraciones; mientras la tabla `Evaluacion` (M3) no exista, se presenta el estado vacío. El endpoint `/api/hitos/ficha` intenta leer valoraciones de forma defensiva.

### Preguntas a confirmar con el profesor

1. ¿La paginación puede ser en cliente o debe ser en servidor (`OFFSET/FETCH`)? Si es en servidor: agregar `page`/`size`/`sort` a `/api/hitos`, `/api/anclajes` y `/api/reportes/*`.
2. RP-01 “Visitantes totales”: ¿cuenta recorridos o visitantes únicos? (el backend devuelve ambos campos).
3. Filas RP-01 con `mes = 'SIN_RECORRIDOS'`: ¿se muestran como “Sin recorridos” (recomendado) o se ocultan?
4. ¿Código visible tipo `HIT-001` en P-20? Hito tiene clave compuesta, no id numérico; si se exige, se puede mostrar un correlativo calculado en el front (no persistente).
