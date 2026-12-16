# Catálogo de ejercicios y licencias

## Origen del catálogo

El catálogo integrado en GymLog (`app/assets/catalog/exercises.json`) contiene 887 ejercicios generados a partir de [free-exercise-db](https://github.com/yuhonas/free-exercise-db) (`dist/exercises.json`) mediante el script `tools/catalog/convert.dart`.

Los datos de texto de `free-exercise-db` provienen a su vez de [wrkout/exercises.json](https://github.com/wrkout/exercises.json) y el repositorio se distribuye bajo **The Unlicense** (dominio público: permite copiar, modificar, redistribuir y usar con fines comerciales o no comerciales sin atribución obligatoria).

Los nombres de los 887 ejercicios se traducen al español en `app/assets/catalog/exercises.es.json`. Como limitación conocida, las instrucciones paso a paso de los ejercicios permanecen en inglés.

## Por qué no se usan las imágenes del catálogo

Aunque los datos de texto de `free-exercise-db` están bajo The Unlicense, el archivo `README.md` de ese repositorio advierte expresamente sobre sus imágenes:

> Exercise Images: These images were originally sourced from an upstream project. Do not assume they are public domain; review copyright ownership before using them in commercial or public-facing projects, for more context or to contribute see the open issue at https://github.com/yuhonas/free-exercise-db/issues/13

El issue #13 permanece abierto porque existen dudas sobre el origen y los derechos de autor de las imágenes (posible procedencia de ExRx.net). Por esa razón, GymLog no empaqueta, descarga ni enlaza ninguna imagen de `free-exercise-db`. En su lugar, la aplicación muestra un icono según el grupo muscular o la foto propia que el usuario agregue al crear un ejercicio.

## Licencia de GymLog

El código fuente de GymLog se publica bajo la licencia **MIT** (ver [LICENSE](../LICENSE)).

## Licencias de dependencias

Las licencias listadas a continuación corresponden a las dependencias declaradas en `app/pubspec.yaml`, verificadas directamente en los archivos `LICENSE` de las versiones resueltas en `app/pubspec.lock`.

### Dependencias de la aplicación

| Paquete | Versión | Licencia |
|---|---|---|
| `archive` | 4.7.1 | MIT |
| `crypto` | 3.0.8 | BSD-3-Clause |
| `cupertino_icons` | 1.0.9 | MIT |
| `drift` | 2.36.0 | MIT |
| `extension_google_sign_in_as_googleapis_auth` | 3.0.0 | BSD-3-Clause |
| `fl_chart` | 1.3.2 | MIT |
| `gal` | 3.0.1 | BSD-3-Clause |
| `go_router` | 18.2.0 | BSD-3-Clause |
| `google_sign_in` | 7.2.0 | BSD-3-Clause |
| `googleapis` | 19.0.0 | BSD-3-Clause |
| `http` | 1.7.0 | BSD-3-Clause |
| `image_picker` | 1.2.4 | BSD-3-Clause |
| `path_provider` | 2.1.6 | BSD-3-Clause |
| `share_plus` | 13.3.1 | BSD-3-Clause |
| `shared_preferences` | 2.5.6 | BSD-3-Clause |
| `sqlite3` | 3.9.3 | MIT |
| `sqlite3_flutter_libs` | 0.6.0+eol | MIT |

### Dependencias de desarrollo

| Paquete | Versión | Licencia |
|---|---|---|
| `build_runner` | 2.17.1 | BSD-3-Clause |
| `drift_dev` | 2.36.0 | MIT |
| `flutter_lints` | 6.0.0 | BSD-3-Clause |
