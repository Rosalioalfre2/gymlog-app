# Cómo contribuir

Las contribuciones a GymLog son bienvenidas.

## Proponer cambios

- Para errores o mejoras grandes, abre un issue antes de implementar para alinear el alcance.
- Crea una rama desde `main`, realiza tus cambios y abre un Pull Request contra `main`.
- No subas credenciales, keystores ni identificadores de clientes OAuth; el repositorio es público.

## Preparar el entorno y verificar cambios

Usa Flutter `3.47.7` (la versión configurada en `.github/workflows/ci.yml`). Desde la carpeta `app/`:

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

Asegúrate de que `flutter analyze` no reporte advertencias ni errores y que todas las pruebas de `flutter test` pasen antes de abrir el Pull Request.

## Estilo de commits

- Escribe los mensajes de commit en español, en una línea clara y directa que resuma el cambio y el área afectada cuando aporte contexto (por ejemplo: `Catálogo: corregir búsqueda con acentos`).
- Si el cambio requiere explicación adicional, agrégala en el cuerpo del commit separada por una línea en blanco.
