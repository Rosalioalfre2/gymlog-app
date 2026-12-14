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

## Estado al cerrar la sesión de Claude

Todo el trabajo de las ramas de Orca está integrado en `main`: base de la app, catálogo, entrenamiento, reporte y progreso, gimnasios, perfil, compartir progreso, respaldo en Drive (con correcciones de seguridad), icono y nombre, documentación, capturas (`docs/img/`) y las correcciones de la revisión de datos y del probador (español, modos de series, gimnasio activo, validación, catálogo con filtros compactos y botón "+", compartir con formato y tarjeta corregidos).

Verificado: 157 pruebas en verde (también con `TZ=America/New_York`), `flutter analyze` limpio, APK debug y release compilan. Probada en emulador Android 36 con datos ficticios.

Sin probar nunca: respaldo real contra Google Drive (faltan credenciales), cámara y galería, hoja de compartir y guardado en galería en un dispositivo real, y cualquier compilación de iOS fuera de la verificación `--no-codesign` de CI.

## Pendiente, en este orden

1. Confirmar si ya existe la etiqueta `v0.1.0` y su Release (`gh release list`). Si no existe: con `main` en verde en CI, `git tag v0.1.0 && git push origin v0.1.0`. En GitHub ya están los cuatro secretos de firma (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`). `release.yml` compila APK y AAB firmados, verifica iOS sin firma y crea el Release con sumas SHA-256.
2. Con el Release publicado: `gh run watch`, comprobar que tiene el APK, el AAB y las sumas, que el APK instala (`apksigner verify`) y que el README nombra bien los archivos.
3. Actualizar `docs/plan.html` con el estado final (fase 6 cerrada).
4. Pequeño pendiente conocido: el listener de refresh de `WorkoutStore` no se quita si el store se recrea al restaurar un respaldo (`app/lib/features/workout/workout_store.dart`).

## Lo que solo puede hacer el dueño

- Respaldar el keystore fuera de GitHub y de este equipo: `~/Documents/roa-keystores/gymlog-release.jks` y `gymlog-release.credentials.txt`. Si se pierden, no se pueden publicar actualizaciones con la misma firma.
- Crear el proyecto de Google Cloud y los clientes OAuth para el respaldo en Drive (pasos en `app/lib/features/backup/README.md`) y compilar con `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
- Cuenta de Apple Developer (99 USD al año) para firmar y distribuir iOS. Sin ella solo hay verificación de compilación.
- Probar en un teléfono real: cámara, galería, compartir, guardar en galería y el respaldo en Drive.

## Mejoras conocidas, sin hacer

- Los nombres de ejercicios y sus instrucciones están en inglés (el catálogo origen no trae traducción).
- Selector de fecha en inglés (falta `flutter_localizations`).
- El respaldo en Drive no va cifrado (documentado en `docs/privacidad.md`).
- La restauración lee el zip en memoria con topes de 500 MB totales y 200 MB de fotos, no en streaming.
- Orientación horizontal poco pulida en algunas pantallas.
