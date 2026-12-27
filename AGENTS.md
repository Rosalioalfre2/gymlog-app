# GymLog: guía para agentes (Antigravity, Claude, Codex)

Este archivo describe el proyecto y lo que falta para cerrar el primer lanzamiento, para que un agente pueda continuar sin la sesión anterior.

## Proyecto

App Flutter (Android e iOS) para registrar entrenamientos de gimnasio. Sin cuentas. Datos locales en SQLite (drift). Respaldo opcional en el Google Drive del usuario. Id de paquete `com.roa.gymlog`. Repositorio público: https://github.com/Rosalioalfre2/gymlog-app (rama `main`, licencia MIT).

- Código: `app/lib` (`data/`, `features/{catalog,workout,report,gyms,settings,backup,share}`), pruebas en `app/test`.
- Diseño: `design/gymlog.figcraft` (FigCraft). Requisitos: `docs/requisitos.md`. Plan: `docs/plan.html`.
- CI y releases: `.github/workflows/ci.yml` y `release.yml`; explicación en `.github/README.md`.
- Catálogo de ejercicios: `tools/catalog/` genera el JSON empaquetado (887 ejercicios, datos Unlicense; no se usan sus imágenes por licencia dudosa).
- Capturas: `docs/img/`. `tools/screenshots/capture.sh` siembra datos ficticios (perfil "Carlos") en un emulador con APK debug; las capturas se toman con `adb exec-out screencap -p` y se recortan los primeros 150 px (cinta DEBUG).

## Reglas

1. Flutter fijo en 3.47.7 (también en CI). Con `3.x` falla `flutter analyze`. Binario local: `/home/rosalio/development/flutter/bin`.
2. Antes de dar algo por hecho, correr desde `app/`: `flutter analyze` (sin problemas), `flutter test` (todo en verde) y `TZ=America/New_York flutter test` (cambios de horario). Compilar con `flutter build apk --debug`.
3. Los commits van en español, sin coautor ni atribución a Claude ni a ninguna IA. El usuario lo pidió de forma permanente.
4. El repositorio es público: nunca subir keystores, contraseñas, `google-services.json`, IDs de cliente OAuth ni el correo personal del usuario. La identidad git del repo ya usa un correo noreply de GitHub.
5. Unidades: se guarda siempre `weight_kg` y además el valor y la unidad tal como se ingresaron. 1 lb = 0.45359237 kg (`app/lib/units.dart`).
6. "Entrenos" significa días distintos con al menos una serie, en toda la app. Un entreno en curso con series cuenta en reporte, progreso y compartir.
7. Fechas: para diferencias de días usar `daysBetween` (`app/lib/features/workout/sets.dart`), nunca `Duration.inDays`, por los cambios de horario.
8. Las traducciones de músculos y equipo viven en `app/lib/features/catalog/catalog_data.dart` (`muscleLabel`, `equipmentLabel`). No crear copias.

## Estado actual (v0.2.0)

Sobre v0.1.0 se agregó: figuras de ejercicios (SVG generados por `tools/figures`, 121 figuras para los 887 ejercicios; el mapa está en `app/assets/figures/map.json`), varias fotos por ejercicio propio (tabla `exercise_photos`), idioma español/inglés (`flutter_localizations`, `exercises.es.json`), actividades de cardio (`activity_logs`, cuentan como entreno según la regla 6), medidas corporales con modelo animado (`body_measurements`) y cambiar de ejercicio conservando las series. Verificado: 208 pruebas en verde (también con `TZ=America/New_York`), `flutter analyze` limpio. Sin probar en dispositivo real: todo lo nuevo (figuras, fotos múltiples, medidas, cambio de ejercicio). 111 ejercicios usan una figura aproximada por músculo (ver `tools/figures/generate.dart`).

## Después de v0.2.0 (sin publicar)

- **Figuras nuevas** (reemplazan los SVG): `tools/figures` dibuja con un motor propio en Dart (`sdf.dart`, `body.dart`) 712 figuras para los 887 ejercicios, cada una como `<figura>.webp` (animación) y `<figura>-thumb.webp`. `dart run tools/figures/generate.dart` genera todo (necesita `ffmpeg` con libwebp; tarda cerca de una hora en 16 hilos), `--check` comprueba que ningún ejercicio quede sin figura y con ids regenera solo esas. `preview.dart` sirve para revisar poses. La app las muestra con `FigureImage` (`app/lib/features/catalog/exercise_figure.dart`). Las variantes muy parecidas comparten figura y los estiramientos asistidos se dibujan sin la otra persona.
- **Equivalentes:** `isEquivalentExercise` y `equivalentExercises` (`catalog_data.dart`): mismo músculo primario y mismo movimiento, con cualquier equipo.
- **Rutinas:** tablas `routine` y `routine_exercise` (esquema 7), `routine_screen.dart`. Al usar una, sus ejercicios entran sin series.
- Sin probar en dispositivo real: figuras, equivalentes y rutinas.

## Estado de v0.1.0 (publicada)

Todo el trabajo de las ramas de Orca está integrado en `main`: base de la app, catálogo, entrenamiento, reporte y progreso, gimnasios, perfil, compartir progreso, respaldo en Drive (con correcciones de seguridad), icono y nombre, documentación, capturas (`docs/img/`), las correcciones de la revisión de datos y del probador (español, modos de series, gimnasio activo, validación, catálogo con filtros compactos y botón "+", compartir con formato y tarjeta corregidos), la liberación del listener de refresh en `WorkoutStore` (`dispose` desde `AppRoot`) y `docs/plan.html` actualizado con la fase 6 cerrada.

Verificado: 159 pruebas en verde (también con `TZ=America/New_York`), `flutter analyze` limpio, APK debug y release compilan. Probada en emulador Android 36 con datos ficticios.

Sin probar nunca: respaldo real contra Google Drive (faltan credenciales), cámara y galería, hoja de compartir y guardado en galería en un dispositivo real, y cualquier compilación de iOS fuera de la verificación `--no-codesign` de CI.

## Pendiente

1. Hecho: el Release `v0.1.0` está publicado (https://github.com/Rosalioalfre2/gymlog-app/releases/tag/v0.1.0) con `gymlog-v0.1.0.apk`, `gymlog-v0.1.0.aab` y `SHA256SUMS-v0.1.0.txt`. Las sumas coinciden y el APK está firmado con la clave de release (`CN=GymLog, O=roa`, SHA-256 `9d1aeb07e5f29657d61587cf3ef0baab32ac076b56282729f4b849a9f95bd894`). Para una nueva versión: subir `version` en `app/pubspec.yaml`, `git tag vX.Y.Z && git push origin vX.Y.Z`.
2. Instalar el APK en un teléfono real y probar lo de la sección "Sin probar nunca".

## Lo que solo puede hacer el dueño

- Respaldar el keystore fuera de GitHub y de este equipo: `~/Documents/roa-keystores/gymlog-release.jks` y `gymlog-release.credentials.txt`. Si se pierden, no se pueden publicar actualizaciones con la misma firma.
- Crear el proyecto de Google Cloud y los clientes OAuth para el respaldo en Drive (pasos en `app/lib/features/backup/README.md`) y compilar con `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
- Cuenta de Apple Developer (99 USD al año) para firmar y distribuir iOS. Sin ella solo hay verificación de compilación.
- Probar en un teléfono real: cámara, galería, compartir, guardar en galería y el respaldo en Drive.

## Mejoras conocidas, sin hacer

- Las instrucciones paso a paso de los ejercicios del catálogo quedan en inglés (los 887 nombres sí están traducidos en `app/assets/catalog/exercises.es.json`).
- El respaldo en Drive no va cifrado (documentado en `docs/privacidad.md`).
- La restauración lee el zip en memoria con topes de 500 MB totales y 200 MB de fotos, no en streaming.
- Orientación horizontal poco pulida en algunas pantallas.
