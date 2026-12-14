# Catálogo de ejercicios

Convierte [free-exercise-db](https://github.com/yuhonas/free-exercise-db) (`dist/exercises.json`) al JSON compacto que empaqueta la app.

## Licencia (verificada el 2026-12-13 en el repo)

Archivo `LICENSE` del repositorio (GitHub la detecta como The Unlicense):

> This is free and unencumbered software released into the public domain.
>
> Anyone is free to copy, modify, publish, use, compile, sell, or distribute this software, either in source code form or as a compiled binary, for any purpose, commercial or non-commercial, and by any means.

- Uso comercial: sí. Redistribución: sí. Atribución: no exigida (se recomienda citar la fuente).
- Los datos de texto vienen de [wrkout/exercises.json](https://github.com/wrkout/exercises.json), que también es Unlicense.

### ⚠ Imágenes: licencia NO confirmada

El `README.md` del repo dice textualmente:

> **Exercise Images:** These images were originally sourced from an upstream project Do not assume they are public domain; review copyright ownership before using them in commercial or public-facing projects, for more context or to contribute see the open issue at https://github.com/yuhonas/free-exercise-db/issues/13

El issue #13 sigue abierto: usuarios sospechan que parte de las imágenes vienen de ExRx.net y piden retirarlas; el mantenedor no ha resuelto nada. **No se debe empaquetar, descargar ni enlazar las imágenes hasta aclarar su origen** (o reemplazarlas por fotos propias/placeholders). El campo `images` de la salida son solo rutas relativas.

## Uso

```sh
curl -L https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/dist/exercises.json -o /tmp/fed/exercises.json
dart run tools/catalog/convert.dart /tmp/fed/exercises.json
```

Genera `tools/catalog/out/exercises.json` (ignorado por git; se regenera). Termina con código 1 si algún ejercicio queda sin grupo o hay un músculo sin mapear.

Campos: `id, name, kind, equipment, primary_muscles, secondary_muscles, groups, instructions, images`.

- `kind`: machine→machine, cable→cable, body only→bodyweight, el resto (dumbbell, barbell, kettlebells, e-z curl bar, bands, medicine ball, exercise ball, foam roll, other)→free_weight.
- `groups`: según músculos primarios; tabla músculo→grupo en `convert.dart` (traps y lower back→Espalda, neck→Hombro, forearms→Brazo, glúteos/aductores/abductores/pantorrillas→Pierna).

## Conteos (fuente al 2026-12-13)

- 887 ejercicios, 873 con imágenes, 5 sin instrucciones, 0 sin grupo.
- kind: free_weight 552, bodyweight 186, cable 81, machine 68.
- groups: Pierna 303, Brazo 151, Hombro 138, Espalda 118, Core 93, Pecho 85.
- equipment (12): body only 186, barbell 170, other 134, dumbbell 123, cable 81, machine 68, kettlebells 56, bands 20, medicine ball 17, exercise ball 12, foam roll 11, e-z curl bar 9.
- category (7): strength 584, stretching 123, plyometrics 61, powerlifting 38, olympic weightlifting 35, cardio 25, strongman 21 (no se incluye en la salida; incluye estiramientos y cardio).
- Músculos distintos: 17 primarios, 17 secundarios.
- Tamaño de salida: 844 537 bytes (~825 KB).
