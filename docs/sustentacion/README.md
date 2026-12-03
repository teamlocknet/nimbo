# Material de sustentación

Una página por módulo para la presentación final: **qué hace, cómo se prueba, qué se midió y
qué hallazgos salieron**. Cada cifra sale de una evidencia versionada en el repositorio (se cita
al pie de cada página). Lo que todavía no se ha medido sobre la ISO integrada se dice así.

| Página | Requisitos |
|---|---|
| [**Matriz de trazabilidad**](matriz-trazabilidad.md) | Los 22 requisitos, con su estado y su evidencia |
| [**Cambios respecto a los documentos de los hitos**](cambios-desde-los-hitos.md) | Qué cambió desde los entregables de Drive y por qué |
| [Navegación segura](navegacion-segura.md) | RF-NAV-01, RF-NAV-02 |
| [Endurecimiento del sistema (3B.2)](endurecimiento-3b2.md) | RF-CORE-04 |
| [Actualización sin conexión](actualizacion-sin-conexion.md) | RF-UPD-01 |
| [Núcleo y reproducibilidad](nucleo-reproducibilidad.md) | RF-CORE-01/02/03/05, RNF-01/02/03/05, RNF-SEC-07 |
| [Desbloqueo con TPM](desbloqueo-tpm.md) | RF-CORE-06 |
| [Auditoría con evidencia](auditoria.md) | RF-AUD-01 a RF-AUD-04 |
| [Red privada del equipo](red-privada.md) | RF-RED-01 |
| [Distribución firmada](distribucion.md) | RF-DIST-01 |
| [ISO de uso diario](iso-uso-diario.md) | Más allá de los requisitos: bienvenida, Wi-Fi y Bluetooth, herramientas, Tor Browser (RNF-04 🟡) |

Las páginas de navegación, endurecimiento y actualización son obra de **Emmanuel Cardozo**
([créditos](../../CREDITOS.md)).

**Hilo para contarlo en la sustentación:** en esos tres módulos, la prueba se escribió antes que
el código (rojo → verde), y cada vez que se probó en un Debian real apareció algo que las
pruebas unitarias no podían ver: rutas que Firefox no leía, un fichero de `procps` que pisaba un
parámetro, un falso positivo de DHCP. Encontrarlos y corregirlos con evidencia es la garantía.

## Versión que se presenta

[`v1.1.0`](https://github.com/teamlocknet/nimbo/releases/tag/v1.1.0), publicada y firmada el 2-dic:
commit `a1518f1`, ISO `8f965b0a6f4d2e1736a4f563f42357d0a394922696c65b8f8ccb3dd791b2e30d`, con
MATCH ×2. Instalada en QEMU con Secure Boot y LUKS el 2-dic: `verificar-instalado` 28 de 28, 0
fallos, `verify-hardening` 0 de 44 y 490 MiB en reposo
([evidencia](../../repro/evidencia/2026-12-02-qemu-instalado-a1518f1.md)). Lo que trae de más frente a `v1.0.0`
está en [ISO de uso diario](iso-uso-diario.md).

La versión anterior, [`v1.0.0`](https://github.com/teamlocknet/nimbo/releases/tag/v1.0.0)
(commit `94f9b8f`, ISO `63eeb31a…0f10`), sigue publicada. Varias medidas de esta carpeta se
hicieron sobre ella o sobre commits anteriores; la [matriz](matriz-trazabilidad.md) dice sobre qué
ISO se midió cada requisito.

## Huella de la clave de release

Segundo canal independiente de la huella (ADR-015); el primero es el README del repositorio.
Quien verifique un release compara la huella de su `release-key.asc` con esta:

- Huella primaria: `0C50 B739 1A9B 8CFF 8A36  A627 D3B9 111F EC57 48C6`
