# Política de privacidad de GymLog

Esta política describe cómo maneja GymLog tus datos según lo que hace la aplicación en su código fuente.

## Dónde viven tus datos

- Todos tus entrenamientos, ejercicios propios, gimnasios, perfil (nombre y foto) y preferencias se guardan de forma local en tu teléfono (base de datos SQLite `gymlog.sqlite`, fotos en la carpeta privada de la app y preferencias locales).
- GymLog no requiere cuenta, registro, correo ni contraseña.
- En Android, la app desactiva el respaldo automático del sistema (`android:allowBackup="false"`) para evitar que la base de datos se copie sin tu intervención.

## Servidores, analítica y anuncios

- GymLog no tiene servidores propios.
- No incluye analítica, telemetría, seguimiento de errores ni anuncios.
- No envía información a terceros en segundo plano.

## Respaldo en Google Drive (opcional)

- La conexión con Google Drive solo ocurre si tú pulsas **Respaldar ahora** o **Restaurar desde Drive** en Ajustes. Nunca se solicita sesión al abrir la app.
- La app solicita únicamente el permiso `https://www.googleapis.com/auth/drive.file`. Con este permiso, GymLog solo puede ver y administrar los archivos que la propia app crea en la carpeta `GymLog` de tu Google Drive; no tiene acceso al resto de tus archivos.
- Cada respaldo es un archivo `.zip` que contiene tu base de datos (`gymlog.sqlite`), las fotos propias (perfil y ejercicios propios), tus preferencias (`prefs.json`) y un manifiesto de verificación (`manifest.json`).
- GymLog conserva hasta los 10 respaldos más recientes dentro de su carpeta en Drive y elimina los más antiguos que la propia app subió.
- La app no registra tokens de acceso ni el contenido de los respaldos.
- GymLog no cifra el `.zip` del respaldo: quien tenga acceso a tu cuenta de Google puede leer su contenido. Protege tu cuenta de Google (verificación en dos pasos).

## Compartir progreso

- Cuando usas **Compartir progreso**, la imagen PNG se genera localmente en el teléfono. No se sube a ningún servidor de GymLog.
- Si pulsas **Compartir**, la imagen se guarda de forma temporal para abrir la hoja de compartir del sistema y el archivo temporal se elimina al terminar.
- Si pulsas **Guardar imagen**, se guarda en la galería de tu dispositivo.
- La imagen compartida nunca incluye peso corporal (la app no registra peso corporal del usuario) ni notas de entrenamientos.
- Tú eliges mediante interruptores qué elementos aparecen en la imagen: calendario de calor, racha y entrenos, peso máximo por ejercicio, músculos más trabajados, nombre y foto de perfil, y nombre del gimnasio (desactivado por defecto).

## Permisos del dispositivo

- **Internet**: solo se usa cuando decides respaldar o restaurar en Google Drive.
- **Cámara y galería**: solo se solicitan cuando agregas una foto a tu perfil o a un ejercicio propio.
- **Guardar en galería**: solo se solicita si decides guardar en tu teléfono la imagen de progreso (en Android 10 o superior no requiere permiso de almacenamiento externo).
