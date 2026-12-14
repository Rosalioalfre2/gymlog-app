# Respaldo en Google Drive

Código en esta carpeta:

- `backup_service.dart`: respaldo y restauración locales (zip con `gymlog.sqlite` creado con `VACUUM INTO`, fotos propias y `manifest.json` con SHA-256). Probado sin red.
- `drive_gateway.dart`: interfaz `DriveGateway`. `google_drive_gateway.dart` es la implementación real (`google_sign_in` + `googleapis`, scope solo `drive.file`). La falsa está en `test/backup/`.
- `backup_card.dart`: tarjeta de Ajustes. Uso: `BackupCard(service: ..., gateway: GoogleDriveGateway(), onRestored: ...)`.

Al restaurar, `BackupService` cierra la `AppDatabase` y la reemplaza; `reopenDatabase` (opcional) es el gancho para que la app la reabra, y `onRestored` de la tarjeta para recargar la UI.

## Configuración que debe hacer el dueño (Google Cloud)

Mientras no exista, la app muestra "Falta configurar Google Drive". No se guardan client IDs en el repo (es público).

1. En <https://console.cloud.google.com> crea un proyecto (p. ej. `GymLog`).
2. **APIs y servicios → Biblioteca**: habilita **Google Drive API**.
3. **Pantalla de consentimiento OAuth** (Google Auth Platform): tipo *Externo*, nombre de la app, correo de soporte. En *Acceso a datos* agrega solo el scope `https://www.googleapis.com/auth/drive.file` (no sensible). Mientras esté en modo *Pruebas*, agrega tu cuenta como usuario de prueba; para otros usuarios, publica la app.
4. **Credenciales → Crear ID de cliente OAuth**:
   - **Android**: nombre de paquete `com.roa.gymlog` y la huella **SHA-1**. Crea uno para debug y otro para release:
     - debug: `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`
     - release: `keytool -list -v -keystore <tu-keystore> -alias <alias>` (o la SHA-1 que muestre Play Console si usas Play App Signing).
   - **Web** (necesario para `google_sign_in` 7 en Android): crea un ID de cliente de tipo *Aplicación web*. Su ID es el `serverClientId`.
   - **iOS**: ID de cliente tipo iOS con el bundle ID de `ios/Runner`.
5. Compila pasando el ID web (no se versiona):
   `flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=<id-web>.apps.googleusercontent.com`
   (igual con `flutter build`). En CI, usa un secreto del repositorio.
6. **iOS**: en `ios/Runner/Info.plist` agrega `GIDClientID` (ID de cliente iOS) y, en `CFBundleURLTypes`, el esquema inverso (`com.googleusercontent.apps.<id>`). No se agregaron porque son valores del proyecto del dueño.

Android ya tiene el permiso `INTERNET` en `AndroidManifest.xml`; `google_sign_in` 7 usa Credential Manager y no requiere más cambios de manifest ni Gradle.

## Privacidad
Solo se piden permisos al pulsar Respaldar/Restaurar. No se registran tokens ni contenido del respaldo.
