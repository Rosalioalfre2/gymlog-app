# GymLog — requisitos (fase de planeación)

App móvil (Android + iOS) para registrar entrenamientos de gimnasio. Sin login propio. Datos locales; respaldo opcional en el Google Drive del usuario.

## Tecnología recomendada
Flutter + SQLite (`drift`). Un solo código para Android e iOS.
- Kotlin nativo es solo Android. Kotlin Multiplatform sirve para iOS, pero el ecosistema iOS es menos maduro (Google Sign-In, cámara).
- Paquetes: `drift`, `image_picker`, `google_sign_in` + `googleapis`, `fl_chart`, `path_provider`.

## Respaldo en Google Drive
- Sin cuentas propias. Google Sign-In solo al pulsar "Respaldar".
- Scope `drive.file`: la app solo ve lo que ella crea.
- Sube `gymlog-backup-YYYYMMDD.zip` (SQLite + fotos propias) a la carpeta "GymLog".
- Restaurar: lista backups, descarga, reemplaza la DB local tras confirmar.
- Requiere proyecto en Google Cloud con OAuth client Android (SHA-1) e iOS.

## Catálogo de ejercicios
Fuente: free-exercise-db (github.com/yuhonas/free-exercise-db). Datos JSON: Unlicense (verificado en el repo). Las imágenes NO son seguras de usar: su README dice que no se asuma dominio público y el issue #13 sigue abierto. ~870 ejercicios con `name`, `equipment`, `primaryMuscles`, `secondaryMuscles`, `instructions`, `images`.
- JSON (solo texto) empaquetado en la app. Sin imágenes del catálogo hasta resolver su licencia: se muestra un icono por grupo muscular o la foto propia del usuario.
- Músculos agrupados: Brazo, Pierna, Pecho, Espalda, Hombro, Core.
- Nombres en inglés en v1; traducción al español pendiente.
- Ejercicio propio: nombre, foto, tipo, músculos, gimnasio opcional.
- Pendiente: conseguir imágenes con licencia clara (p. ej. ilustraciones propias o una fuente CC) antes de mostrarlas en la app.

## Modelo de datos (SQLite)
- `gym(id, name, unit 'kg'|'lb')`
- `exercise(id, name, kind 'machine'|'free_weight'|'cable'|'bodyweight', equipment, primary_muscles, secondary_muscles, image, source 'catalog'|'custom', gym_id NULL)`
- `workout(id, date, time_slot 'madrugada'|'manana'|'tarde'|'noche', gym_id, notes)`
- `workout_exercise(id, workout_id, exercise_id, position)`
- `set_entry(id, workout_exercise_id, idx, reps, weight_kg NULL, entered_weight NULL, entered_unit)`
- `profile(id=1, name, photo_path NULL)` — una sola fila; foto guardada en la carpeta de la app y incluida en el respaldo.

Calendario de calor: no necesita tabla propia. Se calcula con `workout` + `set_entry`: nivel por día = series totales (0, 1–9, 10–19, 20+).

Unidades: se guarda `weight_kg` (canónico) y el valor/unidad ingresados, para evitar deriva por redondeo. Se muestra en la unidad del gimnasio actual. 1 lb = 0.45359237 kg. Peso corporal: `weight_kg` NULL.

## Pantallas (diseño en `design/gymlog.figcraft`, 390×844, tema oscuro, acento lima #C6F432)
1. Inicio — botón "Registrar entrenamiento", gimnasio activo, últimos entrenos.
2. Nuevo entrenamiento — día, horario (madrugada/mañana/tarde/noche), gimnasio.
3. Sesión activa — ejercicios agregados con resumen de series.
4. Catálogo — búsqueda, filtros por tipo y músculo, tarjetas con imagen.
5. Detalle de ejercicio — imagen, músculos, instrucciones, último registro.
6. Registrar series — modo "Serie por serie" (reps y peso por serie).
6b. Registrar series — modo "Igual para todas" (series × reps × peso en un paso).
7. Crear ejercicio propio — foto, nombre, tipo, músculos.
8. Progreso — peso máximo y volumen en el tiempo.
9. Gimnasios — lista con unidad kg/lb por gimnasio.
10. Ajustes y respaldo — perfil, unidad preferida, respaldo/restauración en Drive.
11. Reporte — estadísticas (entrenos, racha, series), calendario de calor mensual, músculos más trabajados. Se abre desde "Ver reporte" en Inicio y desde la pestaña Progreso.
12. Editar perfil — nombre y foto (cámara, galería o quitar). Sin foto se muestra la inicial del nombre.

13. Compartir progreso — periodo (semana, mes, 90 días), formato (cuadrada 1:1 o historia 9:16), qué incluir (calendario, racha y entrenos, récords por ejercicio, músculos, nombre y foto, gimnasio) y vista previa. Botones Compartir y Guardar imagen.
14/15. Tarjeta compartible cuadrada e historia; 14b variante sin calendario ni récords.
16. Compartir sin datos (estado vacío, botón Compartir deshabilitado).
Entradas: botón "Compartir" en Reporte (11) y "Compartir progreso" en Progreso (08).

Compartir: la imagen se genera en el teléfono (Flutter `RepaintBoundary` a PNG) y se entrega con la hoja de compartir del sistema (`share_plus`). No hay backend ni subida. Nunca incluye peso corporal ni notas; nombre, foto y gimnasio son opcionales.

Inicio ahora muestra avatar + "Hola, <nombre>" y una tira de la semana con enlace al reporte.

Componente reutilizable: `Barra navegacion` (Inicio, Catálogo, Progreso, Ajustes).

## Pendiente de decidir
- Si "Igual para todas" mantiene el modo después de editar una serie suelta.
- Cómo se muestra el peso corporal con lastre.
- Idioma del catálogo (inglés en v1).
- Iconos reales en la barra de navegación (ahora son círculos provisionales).
