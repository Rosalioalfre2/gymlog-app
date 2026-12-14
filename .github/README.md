# Compilación y releases (GitHub Actions)

- `workflows/ci.yml`: `flutter analyze` + `flutter test` en cada push/PR a `main`.
- `workflows/release.yml`: al subir una etiqueta `v*` (ej. `git tag v1.0.0 && git push origin v1.0.0`) compila APK y AAB, verifica iOS y crea el Release con sumas SHA-256.

iOS solo se verifica (sin firma de Apple Developer no hay .ipa instalable).

## Secrets para firmar Android

Repo → Settings → Secrets and variables → Actions:

| Secret | Contenido |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | keystore codificado en base64 |
| `ANDROID_KEYSTORE_PASSWORD` | contraseña del keystore |
| `ANDROID_KEY_ALIAS` | alias de la llave |
| `ANDROID_KEY_PASSWORD` | contraseña de la llave |

Si falta alguno, el release se compila **sin firmar** (con aviso en el log).

## Generar el keystore y codificarlo

```sh
keytool -genkey -v -keystore gymlog-release.jks -keyalg RSA -keysize 2048 \
  -validity 10000 -alias gymlog
base64 -w0 gymlog-release.jks   # copia la salida en ANDROID_KEYSTORE_BASE64
```

Guarda el `.jks` fuera del repo (nunca lo subas).

> **Respáldalo fuera de GitHub** (gestor de contraseñas, disco cifrado). Los secrets no se pueden leer de vuelta; si pierdes el keystore no podrás publicar actualizaciones firmadas con la misma llave.
