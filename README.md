# GymLog

GymLog es una aplicación móvil hecha con Flutter y SQLite (`com.roa.gymlog`) para registrar entrenamientos de gimnasio sin cuentas de usuario ni servidores propios. Todos los datos se guardan en el teléfono y el respaldo en Google Drive es opcional.

## Qué hace

- Registro de entrenamientos por día, horario (madrugada, mañana, tarde, noche) y gimnasio, con guardado continuo en cada cambio.
- Registro de series con repeticiones y peso, en modo **Serie por serie** o **Igual para todas** (crea varias series iguales en un paso y permite editarlas después).
- Soporte para ejercicios de peso corporal (sin columna de peso).
- Unidades `kg` y `lb` configurables por gimnasio, con conversión automática al consultar el historial sin pérdida por redondeo.
- Catálogo integrado de 887 ejercicios con músculos primarios y secundarios e instrucciones, más creación de ejercicios propios con foto desde cámara o galería.
- Figuras animadas propias que muestran el movimiento, el equipo y los músculos de cada ejercicio.
- Rutinas: listas de ejercicios que se cargan al empezar un entrenamiento.
- Ejercicios equivalentes recomendados si la máquina está ocupada o dañada, conservando las series.
- Reporte mensual con entrenamientos, racha, series totales, calendario de calor por series diarias y músculos más trabajados.
- Gráficas de progreso por ejercicio (peso máximo y volumen).
- Compartir progreso como imagen PNG (formato cuadrado 1:1 o historia 9:16) generada localmente en el dispositivo.
- Respaldo y restauración opcionales en tu propio Google Drive (carpeta `GymLog`, permiso `drive.file`).

## Capturas

Capturas reales de la app (Android) con datos ficticios.

| Inicio | Nuevo entrenamiento | Buscar ejercicio | Registrar series |
|---|---|---|---|
| ![Inicio](docs/img/inicio.png) | ![Nuevo entrenamiento](docs/img/nuevo-entrenamiento.png) | ![Buscar ejercicio](docs/img/buscar-ejercicio.png) | ![Registrar series](docs/img/registrar-series.png) |

| Reporte | Progreso | Compartir | Ajustes |
|---|---|---|---|
| ![Reporte](docs/img/reporte.png) | ![Progreso](docs/img/progreso.png) | ![Compartir](docs/img/compartir.png) | ![Ajustes](docs/img/ajustes.png) |

## Descargar e instalar (Android)

1. Ve a la pestaña [Releases](https://github.com/Rosalioalfre2/gymlog-app/releases) del repositorio y abre la versión más reciente.
2. Descarga el archivo `gymlog-vX.Y.Z.apk` (opcionalmente puedes verificar su integridad con `SHA256SUMS-vX.Y.Z.txt`).
3. Abre el APK en tu teléfono Android. Si el sistema lo solicita, habilita la opción de instalar aplicaciones de orígenes desconocidos para tu navegador o gestor de archivos.
4. Confirma la instalación.

Nota sobre iOS: el flujo de GitHub Actions verifica que el proyecto compila para iOS, pero no publica un archivo `.ipa` instalable porque se requiere una cuenta de Apple Developer para firmarlo.

## Compilar desde el código

Requisitos: Flutter `3.47.7` (el mismo que usa CI en `.github/workflows/ci.yml`), Dart SDK compatible (`^3.13.5`) y un dispositivo o emulador configurado.

```sh
cd app
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

El respaldo en Google Drive requiere credenciales OAuth propias (no se incluyen en este repositorio público). Consulta [app/lib/features/backup/README.md](app/lib/features/backup/README.md) para configurarlo y compilar con `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.

## Pruebas y análisis

Desde la carpeta `app/`:

```sh
flutter analyze
flutter test
```

## Estructura del repositorio

```text
app/
  lib/
    data/               Base de datos SQLite (drift) y repositorios
    features/
      backup/           Respaldo y restauración en Google Drive
      catalog/          Catálogo de ejercicios, detalle y ejercicios propios
      gyms/             Gestión de gimnasios y unidades kg/lb
      report/           Reporte mensual, calendario de calor y progreso
      settings/         Perfil, preferencias y ajustes
      share/            Generación local de imagen para compartir progreso
      workout/          Inicio, creación de sesión, sesión activa y series
  test/                 Pruebas unitarias, de base de datos y de widgets
tools/catalog/          Conversor de free-exercise-db al JSON empaquetado
design/                 Diseños de pantallas (gymlog.figcraft)
docs/                   Requisitos, plan, guía de usuario, privacidad y licencias
.github/                Flujos de CI y publicación de releases
```

## Documentación

- [Guía de usuario](docs/guia-de-usuario.md)
- [Política de privacidad](docs/privacidad.md)
- [Catálogo y licencias](docs/catalogo-y-licencias.md)
- [Cómo contribuir](CONTRIBUTING.md)
- [Compilación y releases](.github/README.md)

## Licencia

El código de GymLog se distribuye bajo la licencia MIT. Consulta [LICENSE](LICENSE). Para los datos del catálogo y las dependencias de terceros, consulta [docs/catalogo-y-licencias.md](docs/catalogo-y-licencias.md).
