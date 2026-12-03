# ADR-024 — Herramientas de auditoría y Tor Browser en la ISO

**Estado:** Aceptado (2-dic: Juan José lo vio en la VM y va en `v1.1.0`; decisiones del 1-dic; ver
«Verificado») · **Dueño:** Juan José (núcleo) · **Relacionado:**
[ADR-012](ADR-012-navegacion-segura-tor.md) (modo Tor), [ADR-016](ADR-016-espejo-parcial-snapshot.md)
(espejo), [ADR-023](ADR-023-wifi-bluetooth-a-demanda.md) (última excepción a «todo de Debian»)

## Contexto

- nimbo es un sistema para equipos que auditan seguridad, pero la ISO no trae ninguna
  herramienta de auditoría: hay que instalarlas a mano y sin red no se puede.
- La navegación anónima hoy es el modo Tor de `nimbo-nav` (Firefox ESR endurecido + `tor` de
  Debian + aviso de fugas). Tor Browser es el navegador que recomienda el propio Tor Project:
  trae protecciones contra la identificación del navegador (*fingerprinting*) que un Firefox
  normal no tiene.
- **Tor Browser no está en Debian bookworm.** El paquete `torbrowser-launcher` (contrib) lo
  descarga de internet la primera vez que se abre: rompe RNF-03 (funcionar sin red) y lo que
  entra no se verifica al compilar.
- Restricciones que siguen: hermetismo en reposo (0 sospechosos, 0 listeners), RAM en reposo
  < 500 MB (`main` está en **473 MiB**), MATCH ×2, ningún servicio nuevo que arranque solo.
- **El modo Tor encierra el tráfico** (`nimbo-tor.nft`): con él encendido solo puede salir el
  usuario `debian-tor`. El Tor que trae Tor Browser corre como el usuario: quedaría bloqueado y
  contado como fuga.

## Medido (1-dic)

En bookworm con `recommends=false`, sobre los paquetes que ya trae la ISO de `6939853`:

| Herramienta | Para qué | Paquetes nuevos | Instalado |
|---|---|---|---|
| `nmap` | Descubrir equipos y puertos | 6 | 26 MiB |
| `wireshark` | Ver el tráfico con interfaz gráfica | 19 | 131 MiB |
| `tcpdump` | Capturar tráfico desde la terminal | 2 | 1 MiB |
| `netcat-openbsd` | Probar conexiones a mano | 1 | 0 MiB |
| `john` | Probar la fuerza de contraseñas (CPU) | 3 | 20 MiB |
| `hashcat` | Lo mismo, con OpenCL (`pocl` + LLVM para usar la CPU) | 41 | **474 MiB** |
| `sqlmap` | Probar inyección SQL | 2 | 10 MiB |
| `hydra` | Probar contraseñas contra servicios de red | 53 | 118 MiB (códecs de vídeo por RDP) |
| **Las ocho** | | **121** | **782 MiB** |

Ninguna trae un servicio que arranque solo. Los paquetes con «servidor» en el nombre que
aparecen son bibliotecas cliente (`mysql-common`, `libssh`).

**Tor Browser 16.0.3** (estable el 1-dic):

- `tor-browser-linux-x86_64-16.0.3.tar.xz`, 150 304 096 bytes;
- SHA-256 `b039d69954c941c3e36fb8139418acad9bc19c11018a9eb6cfcabb5a62fddabe`;
- firma `.asc` **válida**, hecha con la subclave `022D A248 432D 2A0E 0F54 E65E 316C 1FAC D62D 07D9`
  de la clave del Tor Project `EF6E 286D DA85 EA2A 4BA7 DE68 4E2C 6E87 9329 8290`;
- URL permanente: `https://archive.torproject.org/tor-package-archive/torbrowser/16.0.3/`.

## Opciones para Tor Browser

| Opción | A favor | En contra |
|---|---|---|
| A. `torbrowser-launcher` | Paquete de Debian | Descarga al primer uso: sin red no hay navegador; nada se verifica al compilar |
| **B. Paquete fijado dentro de la ISO** | Funciona sin red; los bytes son siempre los mismos (MATCH intacto); la firma se comprueba antes de fijarlo | No viene de Debian; se queda en 16.0.3 hasta la siguiente versión de nimbo |
| C. Dejarlo para después | Nada cambia | No responde a lo pedido |

## Decisión

1. **Herramientas:** una lista nueva, `config/package-lists/herramientas.list.chroot`, con
   `nmap`, `wireshark`, `tcpdump`, `netcat-openbsd`, `john`, `sqlmap` e `hydra`. **Sin
   `hashcat`** (ver abajo). Wireshark queda con la respuesta por defecto de Debian a su
   pregunta de debconf: **solo root captura** (`dumpcap` sin capacidades; se comprueba con
   `getcap` en la VM). El auditor captura con `sudo` a propósito.
   `xz-utils` entra también: el lanzador de Tor Browser lo necesita y la ISO no lo traía.
   En el menú, un apartado propio **«Auditoría»**, como en Kali (pedido de Juan José, 1-dic):
   `/etc/xdg/menus/applications-merged/nimbo-auditoria.menu` (garcon lo lee sin tocar el menú de
   Debian), con Wireshark y una entrada por herramienta de terminal que abre su ayuda.
2. **Tor Browser, opción B:**
   - `iso/tor-browser/version.env` con la versión, la URL y el SHA-256; la clave pública del
     Tor Project versionada al lado, para que cualquiera repita la comprobación de la firma.
   - `build-in-container.sh` descarga el `.tar.xz` y el `.asc` **antes** de `lb build`, comprueba
     el SHA-256 y la firma (`gpgv` con la clave versionada) y lo deja **sin descomprimir** en
     `/usr/share/nimbo/tor-browser/` dentro de la ISO. Si cualquiera de las dos falla, el build
     falla. Se guarda en una caché local por SHA para no descargarlo en cada build.
   - `nimbo-tor-browser` (lanzador en el menú, «Tor Browser»): la primera vez descomprime el
     paquete en `~/.local/share/nimbo/tor-browser/` (Tor Browser necesita escribir en su propia
     carpeta), escribe la política `DisableAppUpdate` y lo abre. No corre como root.
   - **Sale siempre por el Tor del sistema** (`TOR_SKIP_LAUNCH=1`, SOCKS en `127.0.0.1:9050`):
     solo abre con el modo Tor encendido; si está apagado, el lanzador lo dice y explica cómo
     encenderlo. Así el cortafuegos del modo Tor y `nimbo-leakcheck` siguen siendo la única
     puerta.
3. **Medición:** RAM y hermetismo en reposo no deberían cambiar (nada arranca solo); se miden
   igual. La ISO crece; se mide y se apunta.

## Decisiones de Juan José (1-dic)

1. **¿`hashcat`?** Con él, ~474 MiB más instalados (la ISO crecería unos 150 MiB más). Sin él,
   `john` cubre las contraseñas por CPU, que es lo que hay en una VM o en un portátil sin GPU
   dedicada. **Decidido: fuera** en esta versión (recomendación de Claude Code).
2. **¿Por qué Tor sale Tor Browser?**
   - **a.** Su propio Tor, como en cualquier equipo, **con el modo Tor apagado**; si el modo Tor
     está encendido, el lanzador lo dice y no abre (si no, el cortafuegos lo bloquearía y
     `nimbo-leakcheck` avisaría de una fuga falsa).
   - **b.** **Siempre por el Tor del sistema** (`TOR_SKIP_LAUNCH=1`, SOCKS en `127.0.0.1:9050`):
     solo abre con el modo Tor encendido. Un único camino de salida, el que ya vigila
     `nimbo-leakcheck`; se pierden «Nuevo circuito» y el mapa del circuito (necesitan el puerto
     de control del Tor del sistema).
   - **Decidido: b** (recomendación de Claude Code). El cortafuegos y el aviso de fugas siguen
     siendo la única puerta, y no se abre ningún puerto de control.

## Cómo se verifica

| Qué | Prueba | Pasa si |
|---|---|---|
| Receta | `tests/test-herramientas.sh` y `tests/test-tor-browser.sh` (rojo primero), en CI | Verde |
| Firma y SHA | El build con un `.tar.xz` alterado | El build falla |
| En reposo no sale nada | `verify-hermetismo-in-qemu.sh` sobre la ISO de CI | 0 sospechosos, 0 listeners |
| RAM | `measure-ram-in-qemu.sh` | < 500 MB |
| Reproducible | `repro-verify` | MATCH ×2 |
| Tor Browser sin red | VM sin red: el lanzador descomprime y abre | Abre; no intenta actualizarse |
| Tor Browser con red | VM con red y modo Tor encendido; con el modo Tor apagado, el lanzador se niega | `check.torproject.org` dice que usa Tor; `nimbo-leakcheck` sin fugas |
| Herramientas | VM: `nmap`, `tcpdump`, `wireshark` con `sudo` | Arrancan; ninguna deja puertos abiertos |

## Verificado (2-dic)

| Fila | Resultado |
|---|---|
| Receta | `test-herramientas.sh` y `test-tor-browser.sh` en verde en CI |
| Firma y SHA | El test de `tor-browser.sh` rechaza un paquete alterado, uno firmado por otra clave y uno con un SHA-256 distinto del fijado |
| En reposo no sale nada · RAM · Reproducible | Sobre `v1.1.0`: 0 paquetes y 0 puertos; 461–475 MiB; MATCH ×2 ([evidencia](../../repro/evidencia/2026-12-02-qemu-instalado-a1518f1.md)) |
| Tor Browser con red | Juan José lo probó en VM con red y el modo Tor (ISO de #133): «todo salió a la perfección». Sin capturas registradas |
| Tor Browser con el modo Tor apagado | Se niega, código 1, sobre `v1.1.0` ([evidencia](../../repro/evidencia/2026-12-02-adr024-herramientas-a1518f1.md)) |
| Tor Browser sin red | Superada por la decisión 2.b: solo abre por el modo Tor, que necesita red |
| Herramientas | `sudo nmap`, `sudo tcpdump` y `sudo dumpcap` funcionan; `dumpcap` sin capacidades; ningún puerto abierto después ([evidencia](../../repro/evidencia/2026-12-02-adr024-herramientas-a1518f1.md)) |

**Hallazgo:** Debian instala `john` en `/usr/sbin`, fuera del PATH del usuario. En `v1.1.0`, la
entrada «John the Ripper» del menú responde *«john: not found»*; con la ruta completa
(`/usr/sbin/john`) funciona sin `sudo`. El arreglo (lanzador con la ruta completa y su test) queda
para la siguiente versión; `v1.1.0` está firmada y no se cambia.

## Consecuencias

- **Gana:** el equipo audita desde el primer arranque, también sin red; Tor Browser con sus
  protecciones contra la identificación del navegador.
- **Paga:**
  - **Un componente que no viene de Debian.** Se compensa con versión, SHA-256 y firma fijados
    en el repo y comprobados en cada build.
  - **Tor Browser se queda en 16.0.3** hasta la siguiente versión de nimbo: sin actualizarse
    solo, acumula fallos de seguridad conocidos. Se actualiza cambiando `version.env`.
  - La ISO pasa de ~785 MiB a ~1,1 GiB; el sistema instalado, ~0,6 GiB más (estimado; se mide).
  - Sin «Nuevo circuito» ni mapa del circuito en Tor Browser (necesitan el puerto de control).
  - Herramientas de ataque en el sistema: es su propósito, pero ninguna se instala con permisos
    especiales (sin setuid nuevos; `dumpcap` solo para root).
  - **Wireshark trae rutas con espacios** (`profiles/No Reassembly/…`) y el sortfile del squashfs
    (ADR-002) no las admitía: el primer build de CI se paró en mksquashfs. `auto/build` escribe
    ahora el espacio como `\ ` y la barra invertida como `\\` (comprobado en mksquashfs 4.5.1:
    se resuelve, se aplica y es determinista) y su guardia mira la ruta entera. De paso aparece
    que `system-systemd\x2dcryptsetup.slice` (systemd) se ignoraba desde siempre con «Cannot
    stat»: ahora entra en el orden (`test-auto-build-sortfile.sh`).
- **No cambia:** `v1.0.0`; el modo Tor y `nimbo-leakcheck` siguen igual.

## Fecha

2026-12-01
