# Evidencia — herramientas de auditoría y negativa de Tor Browser en la ISO de `v1.1.0` (2026-12-02)

Filas «Herramientas» y «con el modo Tor apagado, el lanzador se niega» de la verificación de
[ADR-024](../../docs/adr/ADR-024-herramientas-y-tor-browser.md), sobre la ISO publicada como
`v1.1.0`.

| | |
|---|---|
| ISO | `8f965b0a6f4d2e1736a4f563f42357d0a394922696c65b8f8ccb3dd791b2e30d` (commit `a1518f1`, la de `v1.1.0`) |
| Cómo | Sesión live en QEMU/KVM **sin tarjeta de red**, 2048 MiB; entrada por la consola serie con el usuario por defecto de live-config, como `verify-hermetismo-in-qemu.sh` |
| Script | [`comprobar-adr024.sh`](2026-12-02-adr024-herramientas-a1518f1/comprobar-adr024.sh) |
| Salida | [`resultado-serie.txt`](2026-12-02-adr024-herramientas-a1518f1/resultado-serie.txt) |
| Horario | 2-dic, 21:25 (-05:00) |

## Resultados

| Comprobación | Resultado |
|---|---|
| `getcap /usr/bin/dumpcap` | Vacío: **sin capacidades**, solo root captura (la respuesta por defecto de Debian) |
| `sudo nmap` | Nmap 7.93; escaneo de 1–1024 en `127.0.0.1`: 1024 puertos cerrados |
| `sudo tcpdump` | tcpdump 4.99.3; captura en `lo` y termina |
| `sudo dumpcap -D` (motor de captura de Wireshark) | Lista las interfaces; `wireshark` 4.0.17-0+deb12u3 instalado |
| `nc`, `hydra`, `sqlmap` | En el PATH del usuario |
| `john` | **No está en el PATH del usuario** (ver hallazgo) |
| Puertos tras usarlas (`ss -tulpn`) | **Ninguno** |
| `nimbo-tor-browser` con el modo Tor apagado | Se niega con el mensaje *«Tor Browser sale por el modo Tor de nimbo, que está apagado. Enciéndelo en una terminal con: sudo nimbo-tor on»*; código 1 |
| `/etc/cron.d/john` | Viene con las dos líneas comentadas: no programa nada |

## Hallazgo: `john` está en `/usr/sbin`

Debian instala John the Ripper en `/usr/sbin/john`, y el PATH de un usuario normal no incluye
`/usr/sbin`. Consecuencias en `v1.1.0`:

- La entrada **«John the Ripper — contraseñas»** del menú Auditoría ejecuta `john` y la terminal
  responde *«john: not found»*.
- Funciona con la ruta completa: `/usr/sbin/john`. No necesita `sudo`.

`v1.1.0` está firmada y no se cambia. El arreglo (lanzador con la ruta completa y su test) queda
para la siguiente versión; la guía de herramientas ya da la ruta completa.

## Lo que no cubre

- Wireshark con su ventana: se comprobó su motor de captura (`dumpcap`), no la interfaz gráfica.
- La fila «Tor Browser sin red» de ADR-024 quedó superada por la decisión del 1-dic (opción b):
  Tor Browser solo abre por el modo Tor, que necesita red.
- Tor Browser con red (`check.torproject.org`, `nimbo-leakcheck` sin fugas): lo probó Juan José en
  VM el 2-dic sobre la ISO de #133 («todo salió a la perfección»); no se registraron capturas.
