# Card Saga

Un solo juego de Godot 4.8 con 7 de Trébol, Brisca, Carioca, Escoba, Tele y ONE. El plan vive en KB, proyecto Card Saga.

## Regla dura: lo visual se comparte

- Los seis juegos usan los mismos componentes, animaciones y pantallas. Ningún juego tiene su propia carta, botón, mano ni resultado.
- Todo lo visual compartido lleva el prefijo `Ox`: `OxCard` en `ox_card.gd`, nunca `Card`.
- Antes de crear un componente, buscar en `app/components/` y `app/table/shared/`. Si falta algo, se agrega una propiedad; no se copia.
- Botones, paneles y textos nativos de Godot, animaciones y colores solo van en `app/components/`, `app/table/shared/` y `app/theme/`. `tests/app/test_architecture.gd` lo revisa.
- El sonido solo sale de `OxMusic` y `OxSfx`.

## Dependencias entre carpetas

| Carpeta | Puede usar |
|---|---|
| `core/` | Nada más. Sin nodos ni archivos |
| `net/` | `core/` |
| `server/` | `core/`, `net/` |
| `app/` | `core/`, `net/` |

## Código

- GDScript con tipos en todo. Sin comentarios en el código.
- Todo texto visible es una clave de `i18n/ui.csv`, en español e inglés.
- Sin ayudas por defecto en los juegos. Los botones se desactivan, nunca desaparecen.
- Sin naranjo. Fondo neutro; el color de cada juego es solo un acento.
- No guardar `PackedArray` dentro de un `const Dictionary`: Godot 4.8 devuelve datos dañados o se cae.
- Android entrega dos veces el botón Atrás: pasar siempre por `Router`, que descarta el repetido.
- La música sale de `tools/music`: se editan las notas y se corre `node tools/music/render.mjs` (usa ffmpeg). No se editan los OGG.
- Android se compila con Gradle, por el lector de QR (ZXing, en `addons/android_extras`). `android/` se genera y no se sube.
- El anfitrión de una mesa también juega por `RoomClient`, con un transporte en memoria: no hay un camino aparte.
- Un mensaje nuevo se agrega en `Message.FIELDS`. Si cambia un campo o una regla, sube `ProtocolVersion.CURRENT`.
- `addons/gdUnit4` está fijado en el commit `264f025235efb8e77024795fb555132c32291890`. No se edita.

## Comandos

```sh
node tools/godot.mjs import
node tools/godot.mjs test
node tools/godot.mjs test res://tests/app/test_screens.gd
node tools/godot.mjs android
node tools/web.mjs --port 5195
gdformat app core net server tests
gdlint app core net server tests
```

`GODOT_BIN` indica el programa si no está en `%LOCALAPPDATA%\Programs\Godot`. Las capturas de las pantallas salen con `godot --path . -s res://tests/manual/screenshots.gd` y quedan en `build/screens`.

## Servidor online

```powershell
Invoke-WithSecrets -Project dev -Keys CARD_SAGA_USER,CARD_SAGA_PASSWORD { node tools/server.mjs up }
node tools/server.mjs health
node tools/server.mjs logs
node tools/server.mjs down
```

- Son dos contenedores: `game` (Godot sin pantalla) y `web` (Caddy, sirve la versión web, los enlaces `/j/CÓDIGO` y pasa `/ws` al juego). Quedan en `127.0.0.1:47790`; la dirección pública la da Tailscale.
- El usuario y la clave están en Bitwarden, proyecto `ox-dev`. No van en archivos.
- `online.txt` en la raíz lleva la dirección del servidor y se incluye al exportar. No se sube: el repo es público.
- Al cambiar un mensaje, subir `ProtocolVersion.CURRENT`.
- Prueba de carga: `godot --headless --path . -s res://tests/manual/load_test.gd -- 100 medium 60`, con las mismas variables.
