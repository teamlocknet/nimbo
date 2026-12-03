# Matriz de trazabilidad — requisitos de nimbo `v1.1.0`

**Corte:** 2-dic-2026. **Fuente de los criterios:** documento "Requisitos de sistema" (15 RF y
7 RNF). **Versión:** `v1.1.0`, commit `a1518f1`, ISO `8f965b0a…e30d`. La versión anterior,
`v1.0.0` (commit `94f9b8f`, ISO `63eeb31a…0f10`), sigue publicada. Lo que cambió desde los
documentos de los hitos está en [Cambios respecto a los hitos](cambios-desde-los-hitos.md).

| Estado | Significa | Requisitos |
|---|---|---|
| ✅ | Criterio de aceptación cumplido y con evidencia versionada | **19** |
| 🟡 | Parte cumplida; se dice exactamente qué falta | **3** |
| 🔴 | Sin cumplir | **0** |

La columna **"Medido sobre"** importa: cada commit cambia el SHA de la ISO, así que no todo se midió
sobre la ISO exacta del release. Cuando es otra, se dice cuál. Lo que no se repitió sobre `v1.1.0`
se midió sobre `v1.0.0` o sobre commits anteriores, con los mismos módulos salvo donde se indica.

## Requisitos funcionales

| Requisito | Prioridad | Criterio de aceptación | Estado | Resultado | Medido sobre | Evidencia |
|---|---|---|---|---|---|---|
| **RF-CORE-01** Arranque live | Alta | Llega al escritorio en VM UEFI | ✅ | Escritorio Xfce, en español, con la bienvenida | `v1.1.0` | [2-dic](../../repro/evidencia/2026-12-02-qemu-instalado-a1518f1.md) |
| **RF-CORE-02** Instalador | Alta | Ambos modos instalan y arrancan sin restos del instalador | ✅ | Cifrado: `verificar-instalado` 28 de 28, 0 fallos, sin restos del instalador. Sin cifrar: 0 fallos | Cifrado: `v1.1.0` · Sin cifrar: `v1.0.0` | [Cifrado](../../repro/evidencia/2026-12-02-qemu-instalado-a1518f1.md), [sin cifrar](../../repro/evidencia/2026-11-21-qemu-sincifrar-94f9b8f.md) |
| **RF-CORE-03** Inicio de sesión | Alta | Muestra la pantalla de acceso y no entra solo | ✅ | Sin autologin | `v1.1.0` | [2-dic](../../repro/evidencia/2026-12-02-qemu-instalado-a1518f1.md) |
| **RF-CORE-04** Endurecimiento | Alta | La verificación confirma cada ajuste en ISO e instalado | ✅ | `verify-hardening` 0 de 44 | Instalado: `v1.1.0` · Live: `7e405746` | [2-dic](../../repro/evidencia/2026-12-02-qemu-instalado-a1518f1.md), [#83](../../repro/evidencia/2026-11-12-qemu-pr83.md) |
| **RF-CORE-05** LUKS2 | Alta | LUKS2 con argon2id; el arranque pide la contraseña | ✅ | LUKS2, `aes-xts-plain64`, argon2id | `v1.1.0` | [2-dic](../../repro/evidencia/2026-12-02-qemu-instalado-a1518f1.md) |
| **RF-CORE-06** TPM | Media | En VM con TPM emulado abre solo y la contraseña sigue valiendo; sin LUKS2, mensaje claro | 🟡 | Criterio cumplido en QEMU, con el arreglo de GRUB. **El script no va dentro de la ISO** (se entrega por USB) y falta hardware real | `v1.0.0` + script de `main` (el del tag `v1.1.0` ya lleva el arreglo) · Sin LUKS2: `a4af6b8` | [21-nov](../../security/luks-tpm/evidencia/2026-11-21-pcr8-grub.md), [V3–V8](../../security/luks-tpm/evidencia/2026-11-04-V3-V8.md) |
| **RF-NAV-01** Navegador | Alta | No genera conexiones al abrirse en reposo | ✅ | 0 sospechosos en 120 s | `eb3bc36` | [16-nov](../../packages/nimbo-nav/evidencia/2026-11-16-iso-rf-nav.md) |
| **RF-NAV-02** Tor y fugas | Alta | Cero fugas durante la navegación | ✅ | 7 105 paquetes, 0 DNS, 0 fuera del túnel; fuga provocada detectada y avisada | `eb3bc36`; aviso: `42e95ae` | [16-nov](../../packages/nimbo-nav/evidencia/2026-11-16-iso-rf-nav.md), [19-nov](../../repro/evidencia/2026-11-19-medicion-101-103.md) |
| **RF-RED-01** Red privada | Alta | Dos equipos en un túnel cifrado con un comando cada uno | ✅ | 64/64 comprobaciones en dos instalaciones | `d114b8e` | [Resultados](../../packages/nimbo-net/pruebas/laboratorio/RESULTADOS-INTEGRADA.md) |
| **RF-AUD-01** `init` | Alta | Caso con estructura y metadatos, con pruebas automáticas | ✅ | 95 pruebas de `nimbo-audit` en CI | CI + ISO instalada | [Manual](../manuales/auditoria-con-evidencia.md) |
| **RF-AUD-02** `capture` | Alta | Cada evidencia queda con su hash | ✅ | SHA-256 en `index.json` | CI + ISO instalada | [Manual](../manuales/auditoria-con-evidencia.md) |
| **RF-AUD-03** `report` | Alta | Detecta el 100 % de las alteraciones de las pruebas | ✅ | OK, MODIFICADO y AUSENTE probados | CI + ISO instalada | [Manual](../manuales/auditoria-con-evidencia.md) |
| **RF-AUD-04** `verify` | Media | Un caso alterado falla y uno íntegro pasa | ✅ | Pasa. **Límite:** el índice no va firmado | CI + ISO instalada | [Validación](../manuales/validacion-verify.md) |
| **RF-UPD-01** Actualización | Alta | Rechaza el 100 % de las firmas inválidas | ✅ | 14 de 14 lotes inválidos rechazados, sin red | `7d0da21c` (#89) | [16-nov](../../repro/evidencia/2026-11-16-rnf03-sin-red.md) |
| **RF-DIST-01** Distribución | Media | La 1.0 se descarga, se verifica y se instala desde el repositorio | ✅ | Cinco paquetes instalados desde Pages en Debian 12 limpio, 37/37 comprobaciones. `InRelease`, `.deb` y clave alterados: rechazados con código 100 | APT `v1.0.0` publicado, VM Debian 12 | [22-nov](../../apt-repo/evidencia/2026-11-22-v1.0.0/RESULTADOS.md), [Release](https://github.com/teamlocknet/nimbo/releases/tag/v1.0.0), [APT](https://teamlocknet.github.io/nimbo/apt/) |

## Requisitos no funcionales

| Requisito | Prioridad | Criterio de aceptación | Estado | Resultado | Medido sobre | Evidencia |
|---|---|---|---|---|---|---|
| **RNF-01** Hermetismo | Alta | Cero conexiones salientes y cero puertos en reposo | ✅ | Live: 0 paquetes y 0 listeners. Instalado: ningún listener fuera de loopback; con captura de tráfico, 0 DNS, NTP, web o SYN | Live e instalado: `v1.1.0` · Captura del instalado: `v1.0.0` | [2-dic](../../repro/evidencia/2026-12-02-qemu-instalado-a1518f1.md), [20-nov](../../repro/evidencia/2026-11-20-qemu-instalado-94f9b8f.md) |
| **RNF-02** RAM | Alta | Menos de 500 MB en reposo, live e instalado | ✅ | Live **461 / 473 / 475 MiB** · Instalado **490 MiB**. Cumple con poco margen (en `v1.0.0`: 376 y 395) | `v1.1.0` | [2-dic](../../repro/evidencia/2026-12-02-qemu-instalado-a1518f1.md) |
| **RNF-03** Sin internet | Alta | Instalación y uso de cada módulo en VM sin red | ✅ | Instalación sin red y 5 módulos, 0 fallos de 37 | `7d0da21c` (#89) | [16-nov](../../repro/evidencia/2026-11-16-rnf03-sin-red.md) |
| **RNF-04** Software libre, costo cero | Alta | Todo con licencia libre y costo de infraestructura cero | 🟡 | Costo cero: sí. Licencia libre: `v1.0.0` sí (557 + 38 paquetes, todos en `main`); **`v1.1.0` no del todo**: firmware no libre para el Wi-Fi y el Bluetooth (excepción de ADR-023) y cinco fondos sin licencia identificada (`CREDITOS.md`) | Recuento: `v1.0.0` · Excepciones: `v1.1.0` | [21-nov](../../repro/evidencia/2026-11-21-live-y-licencias-v1.0.0.md), [ADR-023](../adr/ADR-023-wifi-bluetooth-a-demanda.md), [ISO de uso diario](iso-uso-diario.md) |
| **RNF-05** Plataforma | Alta | Pruebas en Python 3.11 y arranque en VM UEFI | ✅ | 311 pruebas de Python + 8 de compilación, en Python 3.11.2 | CI de `main` + `v1.0.0` | [21-nov](../../repro/evidencia/2026-11-21-live-y-licencias-v1.0.0.md) |
| **RNF-06** Usabilidad | Media | El Design Partner instala y usa solo con la guía, en una jornada | 🟡 | Cada módulo tiene guía (CA-2). **Falta la validación de una persona externa** (CA-1) | — | [Guías](../manuales/guias-de-uso.md) |
| **RNF-SEC-07** Reproducibilidad | Alta | Mismo SHA-256 en dos compilaciones independientes | ✅ | MATCH ×2 de la ISO del release | `v1.1.0` (y antes `v1.0.0`) | [Run 47000355854](https://github.com/teamlocknet/nimbo/actions/runs/47000355854), [2-dic](../../repro/evidencia/2026-12-02-qemu-instalado-a1518f1.md) |

## Qué falta para cerrar los tres 🟡

| Requisito | Falta | Quién |
|---|---|---|
| RF-CORE-06 | Prueba en hardware real. Decidir si el script entra en una versión posterior de la ISO | Juan José |
| RNF-06 | Validación con una persona externa | Juan José |
| RNF-04 | Identificar la licencia de los fondos o cambiarlos por obras libres. El firmware no libre es una excepción decidida: se mantiene mientras haga falta el Wi-Fi | Juan José |

## Límites declarados

- Todo lo anterior se midió en QEMU o VM. **Ningún requisito se ha verificado aún en hardware real.**
- Sobre `v1.1.0` no se repitieron la instalación sin cifrar, el uso sin red (RNF-03), Tor y fugas
  (RF-NAV), la red privada (RF-RED-01) ni el recuento de licencias. Los módulos de esas pruebas
  son los mismos, salvo `nimbo-red` (0.1.2: ahora remite al icono de red si hay Wi-Fi).
- RF-AUD-04: el índice de evidencias no va firmado, así que `verify` compara contra lo registrado.
- RF-UPD-01: un lote viejo pero bien firmado sigue siendo válido; `apt` se niega a bajar de versión,
  pero falta repetir esa prueba con un lote firmado y sin red.
- RF-NAV-02: evita fugas de red; no protege frente a la huella del navegador.
- RF-DIST-01: la VM es Debian 12 limpio, no la ISO de nimbo. Los rechazos se probaron con APT real
  sobre repositorios locales con claves efímeras. El APT caduca el 20-dic-2026 y hay que renovarlo
  si se usa después.
