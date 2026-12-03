# ISO de uso diario — lo que trae `v1.1.0` además de los requisitos

**Responsable:** Juan José. **Versión:** [`v1.1.0`](https://github.com/teamlocknet/nimbo/releases/tag/v1.1.0)
(2-dic).

Tras el simulacro del 25-nov, el profesor pidió ver **la ISO**, no solo las herramientas. Juan José
usó `v1.0.0` como un usuario más y de ahí salieron estos cambios. No responden a un requisito
nuevo: hacen que el equipo se pueda usar de verdad sin romper los que ya había (hermetismo, RAM,
reproducibilidad).

## Qué hace

- **Escritorio usable** (#124–#126): barra con el navegador y la configuración, la tecla Super abre
  el menú, sonido con PipeWire y LibreOffice con las imágenes remotas bloqueadas.
- **Bienvenida y manual** (ADR-022, #127 y #135): al iniciar sesión se abre un recorrido de 10
  páginas en lenguaje sencillo, uno por módulo, con sus órdenes.
- **Wi-Fi y Bluetooth a demanda** (ADR-023, #128): **arrancan apagados siempre**; se encienden desde
  el icono de red o el gestor de Bluetooth. MAC aleatoria, sin comprobación de conectividad y sin
  conectarse solo a ninguna red.
- **Sesión live en español** (#129): español de Colombia, teclado latinoamericano y hora de Bogotá.
- **Herramientas de auditoría** (ADR-024, #133): Wireshark, Nmap, tcpdump, Netcat, John, Hydra y
  sqlmap, en un apartado «Auditoría» del menú. Sin `hashcat`. Capturar tráfico requiere `sudo`.
- **Tor Browser 16.0.3 dentro de la ISO** (ADR-024): su SHA-256 y la firma del Tor Project se
  comprueban al compilar. **Sale siempre por el modo Tor de nimbo**, así que el cortafuegos y
  `nimbo-leakcheck` lo vigilan; con el modo Tor apagado no abre.
- **Fondos de escritorio** (#134): el Fuji por defecto y cuatro más para elegir.

## Cómo se prueba

Cada cambio entró con su prueba en rojo antes del código, su ISO de CI con MATCH ×2 y su medida de
RAM y hermetismo en VM. Juan José lo vio con los ojos en la VM antes de mergear.

## Qué se midió

| Medida | Resultado |
|---|---|
| ISO de `v1.1.0` | MATCH ×2 (`8f965b0a…e30d`); instalada con LUKS y Secure Boot: `verificar-instalado` 28 de 28 |
| Wi-Fi (`probar-wifi.sh`, Wi-Fi simulado) | 36 de 36 en la ISO de #128 instalada con Secure Boot; sin fallos en `v1.1.0` instalada (2-dic) |
| RAM en reposo | Live 461 / 473 / 475 MiB · Instalado 490 MiB (límite: 500 MB) |
| Hermetismo en reposo | 0 paquetes y 0 puertos (live); ningún puerto fuera de loopback (instalado) |
| Tor Browser | Probado en VM con red y el modo Tor encendido (2-dic); con el modo apagado el lanzador se niega |

## Hallazgos

1. **Blueman encendía el Bluetooth al iniciar sesión** aunque la radio naciera bloqueada. Se fija con
   una configuración compilada y su test.
2. **El programa de Bluetooth subía la RAM a 499–507 MiB.** Ya no arranca solo: se abre desde el
   menú.
3. **El orden de ficheros del squashfs ignoraba desde siempre un fichero** con `\x2d` en el nombre y
   no admitía carpetas con espacios (las trae Wireshark). Corregido en `auto/build`, con su test.
4. **El fondo a 2392×1344 llevaba la RAM a 497 MiB.** A 1920×1080 bajó unos 40 MiB.
5. **El test del repositorio APT esperaba 5 paquetes;** desde la bienvenida son 6. Estaba latente
   porque ese workflow solo corre al cambiar `release/` o `apt-repo/` (#136).
6. **John the Ripper está en `/usr/sbin`,** fuera del PATH del usuario: en `v1.1.0` su entrada del
   menú responde «john: not found». Funciona con `/usr/sbin/john`. Se encontró al verificar ADR-024
   sobre la ISO publicada; el arreglo va en la siguiente versión
   ([evidencia](../../repro/evidencia/2026-12-02-adr024-herramientas-a1518f1.md)).

## Lo que se paga, dicho tal cual

- **RNF-04 deja de cumplirse por completo (🟡):**
  - **Firmware no libre.** Para que funcionen las tarjetas Wi-Fi y Bluetooth más comunes, la ISO
    trae firmware de los fabricantes: binarios que no se pueden auditar. Es una excepción
    decidida por Juan José y escrita en ADR-023.
  - **Fondos sin licencia identificada.** Las cinco imágenes de fondo se descargaron de Pinterest;
    autor y licencia sin identificar. Están registradas con su SHA-256 en `CREDITOS.md`, y Juan
    José decidió publicarlas así en `v1.1.0`.
- **RAM al límite:** de 376 MiB en `v1.0.0` a 461–490 MiB. Sigue por debajo de 500, con poco margen.
- **ISO más grande:** de 546 MiB a 1021 MiB.
- **Tor Browser se queda en 16.0.3** hasta la siguiente versión de nimbo (no se actualiza solo).

## Lo que falta

- Corregir el lanzador de John (ruta completa) en la siguiente versión.
- Identificar la licencia de los fondos o sustituirlos por obras libres.
- Probar el Wi-Fi y el Bluetooth en un portátil real (en VM se simularon).

*Evidencia:* `repro/evidencia/2026-12-02-qemu-instalado-a1518f1.md` y
`repro/evidencia/2026-12-01-ci-main-6939853.md` · *Diseño:* ADR-022, ADR-023 y ADR-024 ·
*Manuales:* `docs/manuales/wifi-y-bluetooth.md` y `docs/manuales/herramientas-de-auditoria.md`
