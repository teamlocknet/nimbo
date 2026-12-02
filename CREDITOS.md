# Créditos y procedencia de los recursos gráficos

Todo el código propio del repositorio está bajo **GPL-3.0-or-later** ([`LICENSE`](LICENSE)).
Este archivo registra **quién hizo y cuándo** cada recurso no textual que viaja en la ISO,
para que su procedencia sea comprobable antes de una release firmada.

## Branding del instalador (Calamares)

| Recurso en la ISO | Fuente en el repo | Autoría | Fecha | Licencia |
|---|---|---|---|---|
| `etc/calamares/branding/nimbo/nimbo.png` (256×256) | [`iso/branding/nimbo.svg`](iso/branding/nimbo.svg) | Equipo LockNet: SVG escrito en el repo por Claude Code bajo la dirección de Juan José Duque | 2026-10-23 | GPL-3.0-or-later |
| `etc/calamares/branding/nimbo/nimbo-bienvenida.png` (800×440) | [`iso/branding/nimbo-bienvenida.svg`](iso/branding/nimbo-bienvenida.svg) | Ídem | 2026-10-23 | GPL-3.0-or-later |

- **Solo geometría** (un anillo `#3daee9` sobre fondo `#14202e`): **sin texto ni tipografías**,
  así que no hay ninguna fuente tipográfica de terceros implicada. El nombre del producto lo
  pinta Calamares a partir de `productName` (`branding.desc`).
- Los PNG se **generan** desde los SVG con [`iso/branding/generar-branding.sh`](iso/branding/generar-branding.sh)
  (`rsvg-convert` de bookworm, en el contenedor anclado del proyecto), de forma determinista.
  Para cambiar el branding se edita el SVG y se regeneran los PNG; nunca se sustituyen a mano.
- **Por qué existe este registro:** los PNG anteriores (Paso 3C.1, commit `2eb22cd`) no tenían
  fuente, metadatos ni registro de procedencia, y llevaban texto con una tipografía sin
  identificar. Se sustituyeron el 2026-10-23 por estos, con fuente versionada.

## Fondo de escritorio

| Recurso en la ISO | Fuente en el repo | Autoría | Fecha | Licencia |
|---|---|---|---|---|
| `usr/share/backgrounds/nimbo/nimbo-fondo.svg` (1920×1080) | [`iso/live-build/config/includes.chroot/usr/share/backgrounds/nimbo/nimbo-fondo.svg`](iso/live-build/config/includes.chroot/usr/share/backgrounds/nimbo/nimbo-fondo.svg) | Equipo LockNet: SVG escrito en el repo por Claude Code bajo la dirección de Juan José Duque | 2026-12-01 | GPL-3.0-or-later |

- Una **araña** colgando de su hilo sobre una telaraña tenue: el logo que quería el equipo. Diseño
  original, solo geometría; no copia ninguna imagen.
- Dos líneas de texto en **DejaVu Sans** (`fonts-dejavu-core`, ya en la ISO). Viaja como SVG, sin
  PNG generado: lo dibuja xfdesktop, sin nada que cargar de la red.
- El hook `0120-nimbo-fondo` lo pone en lugar del fondo de Xfce con `dpkg-divert` (vale para
  cualquier monitor). Test: `iso/live-build/tests/test-fondo.sh`.

## Reconocimiento a Emmanuel Cardozo

nimbo también es obra de **Emmanuel Cardozo** (`Cardozo-Mosquera`), integrante de LockNet, que
dejó en este repositorio 28 pull requests y las piezas que cuidan al usuario cuando sale a la red
o recibe una actualización:

- **Navegación segura** (`nimbo-nav`): el Firefox endurecido, el modo Tor y la detección de fugas.
  Se empeñó en medir hasta que un navegador que hacía **38 011** conexiones sospechosas en reposo
  llegó a **0**.
- **Actualización sin conexión** (`nimbo-update-offline`): lotes firmados por USB que se rechazan
  ante cualquier duda.
- **Endurecimiento 3B.2:** los parámetros del kernel y el bloqueo de cuenta.
- **Guías, material del Design Partner y páginas de sustentación** de sus módulos.

Cada vez que nimbo abre su navegador y no le habla a nadie, ahí está su trabajo. Gracias, Emmanuel.
