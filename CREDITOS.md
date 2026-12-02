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
| `usr/share/backgrounds/nimbo/nimbo-volcan.jpg` (1920×1080) | [`iso/live-build/config/includes.chroot/usr/share/backgrounds/nimbo/nimbo-volcan.jpg`](iso/live-build/config/includes.chroot/usr/share/backgrounds/nimbo/nimbo-volcan.jpg) | **Sin identificar.** Ilustración (volcán de noche con casas y farol) elegida por Juan José Duque y descargada de Pinterest el 2026-12-02 | 2026-12-02 | **Sin determinar** |
| `usr/share/backgrounds/nimbo/nimbo-barco.jpg` (1920×1080) | [`iso/live-build/config/includes.chroot/usr/share/backgrounds/nimbo/nimbo-barco.jpg`](iso/live-build/config/includes.chroot/usr/share/backgrounds/nimbo/nimbo-barco.jpg) | **Sin identificar.** Ilustración (velero junto a una cabaña entre palmeras) elegida por Juan José Duque y descargada de Pinterest el 2026-12-02 | 2026-12-02 | **Sin determinar** |
| `usr/share/backgrounds/nimbo/nimbo-pradera.jpg` (1920×1080) | [`iso/live-build/config/includes.chroot/usr/share/backgrounds/nimbo/nimbo-pradera.jpg`](iso/live-build/config/includes.chroot/usr/share/backgrounds/nimbo/nimbo-pradera.jpg) | **Sin identificar.** Ilustración (pradera con colinas y nubes) elegida por Juan José Duque y descargada de Pinterest el 2026-12-02 | 2026-12-02 | **Sin determinar** |
| `usr/share/backgrounds/nimbo/nimbo-moto.jpg` (1920×1080) | [`iso/live-build/config/includes.chroot/usr/share/backgrounds/nimbo/nimbo-moto.jpg`](iso/live-build/config/includes.chroot/usr/share/backgrounds/nimbo/nimbo-moto.jpg) | **Sin identificar.** Ilustración (motociclista frente a montañas al atardecer) elegida por Juan José Duque y descargada de Pinterest el 2026-12-02 | 2026-12-02 | **Sin determinar** |

- SHA-256 `6b04b9d8655327be50a8bedbae6cbbb41b293f9c436513d1d1995c63474e2b60`: reducida a 1920×1080 (Lanczos,
  calidad 90, sin metadatos) desde la descarga original de 2392×1344, SHA-256
  `2d93803f0e21f528f263c6c81893a0abe5b83628e71fbbd5f98c4e40e6d7ab8b`, que no traía metadatos de autoría.
- **Pendiente:** identificar al autor y la licencia, o sustituirla por una obra con licencia libre, antes
  de cualquier distribución más allá de la presentación. Lo mismo vale para los otros cuatro fondos:
  son las únicas piezas de la ISO sin procedencia comprobable. Juan José decidió el 2-dic publicarlas
  así en `v1.1.0` y asumir el riesgo.
- Los otros cuatro fondos son opcionales (se eligen en Configuración → Escritorio). Venían en
  vertical: se giraron 90° y se llevaron a 1920×1080 (Lanczos, calidad 90, sin metadatos). El
  volcán, la pradera y la moto se **ampliaron** (sus originales miden 1549×736, 1308×736 y
  1183×720 ya girados), así que se ven algo blandos en pantallas grandes. SHA-256 de cada original
  → del fichero en la ISO:
  - volcán: `b51127fd73840d276e93ec81a00d7c5a1c3cffe21f0dca96269e5ad34089b0fc` → `d2619cb78531cfe37fdd66e545fbdfe3c98c6d9211db616b3d0d6d829be5fbb5`
  - barco: `31742082f505d67ed830d10bbb1d7cdf80e6453e7e5c4efdf6b7291e45f88a76` → `ca3595250aece49b2ff8181a4787727eb07e0fa5cc4794e48f5337f61c1d2835`
  - pradera: `79532e426d45b0be9cafd3c130fc7ab12f0eb65308b4c5729f10340829da9638` → `23ec52004cd260bd91f1a5020326a2b6a0c9122cb8e5d452597e03dec7765836`
  - moto: `93a2a2f10bfe472d6f3c1e2c18f8b5a0304c72dc330a53c69f90d07c597891ed` → `b29bace8a62be0a6fc0f5a4ffd4cac0d278015251b1a7821c07b43b07463101f`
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
