# Cambios respecto a los documentos de los hitos

**Para:** quien revise los entregables de los hitos 1, 2 y 3 (carpeta del proyecto en Drive)
mientras ve la exposición. **Corte:** 2-dic-2026, versión
[`v1.1.0`](https://github.com/teamlocknet/nimbo/releases/tag/v1.1.0).

Los documentos de cada hito describen el sistema en la fecha en que se entregaron (13-oct a
18-nov) y no se han reescrito: son entregables con fecha. Lo que cambió después está aquí, con su
motivo y su decisión. Si un documento de hito y esta página no coinciden, **lo vigente es lo que
dice esta página**.

## Lo que cambió y por qué

| # | Dónde lo dice | Qué dice | Qué hay en `v1.1.0` | Por qué |
|---|---|---|---|---|
| 1 | Modelo relacional y Diagrama de clases (H2, 3-nov) | Los datos se guardan en una base de datos SQLite: 18 tablas, 25 relaciones, dos disparadores y el script SQL | **No hay base de datos.** `nimbo-audit` guarda cada caso en ficheros JSON: `metadata.json` y `evidencia/index.json`. La Documentación API y el Diagrama de paquetes (H3) ya lo describen así | Un caso en JSON se copia, se archiva y lo verifica un tercero con `sha256sum`, sin nimbo y sin dependencias. El patrón Repository aísla el disco: migrar a SQLite no obliga a reescribir los comandos ni el informe. El modelo relacional queda como diseño de esa migración (código: [`nimbo_audit/repositorio`](../../packages/nimbo-audit/src/nimbo_audit/repositorio/__init__.py)) |
| 2 | Diagrama de despliegue (H3, 18-nov) | «Wi-Fi fuera de la versión 1» y «la ISO no trae NetworkManager» | Wi-Fi y Bluetooth **a demanda**, con NetworkManager y BlueZ. Arrancan apagados siempre; el cable sigue con `nimbo-red` | Un portátil sin cable no tenía red. Decisión de Juan José ([ADR-023](../adr/ADR-023-wifi-bluetooth-a-demanda.md)) |
| 3 | Documentación API (H3) | «La ISO no trae polkit» | `polkitd` y `pkexec` vienen | NetworkManager los necesita, y el control de brillo también (ADR-023) |
| 4 | Documentación API y Diagramas de despliegue y paquetes (H3) | «Cinco paquetes propios»; `nimbo-red` 0.1.1, `nimbo-nav` 0.1.3 | **Seis paquetes:** se suma `nimbo-bienvenida` ([ADR-022](../adr/ADR-022-bienvenida-y-manual.md)). `nimbo-red` 0.1.2, `nimbo-nav` 0.1.5 | La bienvenida es el manual de uso dentro del sistema. Las versiones subieron por correcciones (#107, #131) |
| 5 | Documentación API (H3) | Órdenes de la versión 1 | Además: `nimbo-tor-browser`, `nimbo-bienvenida` y `nimbo-captura` | [ADR-024](../adr/ADR-024-herramientas-y-tor-browser.md), ADR-022 y #132 |
| 6 | Acta (H1) | «Escritorio Xfce4 mínimo» | Xfce4 con LibreOffice, sonido, herramientas de auditoría (Wireshark, Nmap, tcpdump, Netcat, John, Hydra, sqlmap) y Tor Browser | Tras el simulacro del 25-nov se pidió que la ISO se pueda usar como un equipo real ([ISO de uso diario](iso-uso-diario.md)) |
| 7 | Diagrama de despliegue (H3) y Acta (H1) | La ISO ocupa 546 MiB; «memoria USB de al menos 1 GB» | La ISO ocupa **1021 MiB**: hace falta una **USB de 2 GB** o más | Las novedades de las filas 2 y 6 |
| 8 | Acta (H1), recursos de hardware | «[capacidad de CPU, RAM y disco por completar]» y equipo con TPM «[por conseguir]» | Se desarrolló en los equipos x86-64 de los integrantes, con KVM; la compilación de referencia es la de CI (GitHub Actions), y la reproducibilidad se comprobó también entre dos máquinas físicas (H-004). **No se consiguió un equipo con TPM real:** el TPM se validó en QEMU con TPM emulado | Marcadores que quedaron sin rellenar en el entregable |
| 9 | Acta y Requisitos (H1), RNF-04 | «Todos los componentes tienen licencia libre» | Costo cero, sí. Pero `v1.1.0` trae **firmware no libre** (para el Wi-Fi y el Bluetooth) y **cinco fondos de escritorio sin licencia identificada**. RNF-04 queda 🟡 en la [matriz](matriz-trazabilidad.md) | Excepción decidida y escrita en ADR-023; fondos elegidos por Juan José y registrados en `CREDITOS.md` |
| 10 | Acta (H1), recursos de software | «WireGuard / Tailscale» | Solo WireGuard | Tailscale añade un servidor de coordinación (alojado o propio, con Headscale): otra infraestructura fuera del alcance. [ADR-011](../adr/ADR-011-red-privada-wireguard.md) eligió WireGuard directo entre dos pares |
| 11 | Todos | Se entrega «nimbo 1.0» el 30-nov-2026 | Se publicaron `v1.0.0` (20-nov) y **`v1.1.0` (2-dic)**, las dos firmadas. La presentación final es el 3-dic | `v1.1.0` es la 1.0 con lo de las filas 2 a 7 |
| 12 | Acta, objetivo general | Versión validada por un Design Partner con el 70 % de sus hallazgos resueltos | **Pendiente:** no se consiguió un Design Partner externo. Cada módulo tiene su guía (RNF-06 🟡) | Causa externa; se declara tal cual |
| 13 | Nombre de la carpeta del proyecto en Drive | «Proyecto Veldora / NEXUS», los nombres candidatos del inicio | **`nimbo` es el nombre definitivo** (1-dic); los documentos de los hitos ya usan «nimbo» | [ADR-000](../adr/ADR-000-codename-y-nombre.md) |

## Lo que no cambió

- Los **22 requisitos** (15 RF y 7 RNF) y sus criterios de aceptación: siguen siendo los del
  documento «Requisitos de sistema». El estado de cada uno está en la [matriz](matriz-trazabilidad.md).
- Los **seis módulos del Acta**, la base Debian 12 «bookworm», la reproducibilidad bit a bit, el
  hermetismo (cero conexiones en reposo), LUKS2 desde el instalador y el TPM como script opcional.
- La línea de órdenes de los módulos del Acta (Documentación API): las órdenes, sus opciones y sus
  códigos de salida siguen igual.
