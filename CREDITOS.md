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
| `usr/share/backgrounds/nimbo/nimbo-fuji.jpg` (1920×1080) | [`iso/live-build/config/includes.chroot/usr/share/backgrounds/nimbo/nimbo-fuji.jpg`](iso/live-build/config/includes.chroot/usr/share/backgrounds/nimbo/nimbo-fuji.jpg) | **Sin identificar.** Ilustración al estilo ukiyo-e (monte Fuji y la gran ola) elegida por Juan José Duque y descargada de Pinterest el 2026-12-02 | 2026-12-02 | **Sin determinar** |

- SHA-256 `6b04b9d8655327be50a8bedbae6cbbb41b293f9c436513d1d1995c63474e2b60`: reducida a 1920×1080 (Lanczos,
  calidad 90, sin metadatos) desde la descarga original de 2392×1344, SHA-256
  `2d93803f0e21f528f263c6c81893a0abe5b83628e71fbbd5f98c4e40e6d7ab8b`, que no traía metadatos de autoría.
- **Pendiente:** identificar al autor y la licencia, o sustituirla por una obra con licencia libre, antes
  de cualquier distribución más allá de la presentación. Es la única pieza de la ISO sin procedencia
  comprobable.
- El hook `0120-nimbo-fondo` la pone en lugar del fondo de Xfce con `dpkg-divert` (vale para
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
