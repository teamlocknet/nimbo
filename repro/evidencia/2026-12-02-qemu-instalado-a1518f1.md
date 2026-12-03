# Evidencia — ISO de `a1518f1` instalada en QEMU con Secure Boot y LUKS (2026-12-02)

Aprobación en QEMU del candidato a release `v1.1.0`. Esta ISO es la de CI de `a1518f1` (merge
de #135), con MATCH ×2. Es la primera candidata con todo lo que entró después de `v1.0.0`:

- escritorio usable, sonido y LibreOffice (#124–#126);
- bienvenida y manual (ADR-022, #127), puesto al día en #135;
- Wi-Fi y Bluetooth a demanda (ADR-023, #128);
- live en español (#129);
- atajos y `nimbo-captura` (#132);
- herramientas de auditoría y Tor Browser (ADR-024, #133);
- fondos de escritorio (#134).

Se instaló con el lanzador cifrado y se pasó `verificar-instalado --secure-boot` en el sistema
instalado.

## Aprobación (formato fijo)

`release.yml` comprueba este bloque: que existe en `main` y que nombra el hash exacto que se va
a firmar. No cambies el formato sin cambiar el workflow.

```
NIMBO_APROBACION_QEMU
iso_sha256: 8f965b0a6f4d2e1736a4f563f42357d0a394922696c65b8f8ccb3dd791b2e30d
commit: a1518f1962d82ecec0d2ac31ccd9c731f7b26f71
run_build_iso: 47000355641
run_repro_verify: 47000355854
verificar_instalado: OK — 0 fallos
secure_boot: exigido
fecha: 2026-12-02
aprobado_por: Juan José (@Duque-Londono)
NIMBO_APROBACION_QEMU_FIN
```

## Procedencia del hash

| | |
|---|---|
| Artifact de CI | `nimbo-iso-a1518f1`, run `47000355641` (`build-iso`, push a `main`), caduca el 2026-12-10 00:19 UTC |
| Copia local usada en QEMU | `repro/out/ci-main-a1518f1/nimbo-iso-a1518f1/live-image-amd64.hybrid.iso` (fuera de git), 1 070 596 096 bytes |
| `sha256sum` de esa copia (2-dic) | `8f965b0a6f4d2e1736a4f563f42357d0a394922696c65b8f8ccb3dd791b2e30d` |
| `repro-verify`, run `47000355854` | pierna A y pierna B: el mismo hash, `boot_id` distintos → **MATCH** |

## Cómo se hizo

- Arnés `iso/live-build/install-in-qemu.sh`, variante `v110final`, con `--secure-boot`: OVMF de
  bookworm con las llaves de Microsoft inscritas y SMM. Disco nuevo: la variante no existía.
- **Instalación:** escritorio live → «Instalar nimbo (cifrado, recomendado)». La contraseña
  LUKS y la del usuario las tecleó Juan José en la VM; no pasan por ningún registro.
- **Arranque del instalado** sin ISO: pide la contraseña LUKS y llega al greeter de lightdm sin
  entrar solo (D14). Luego: `sudo mount -o ro /dev/vdb1 /mnt && sudo sh /mnt/verificar-instalado.sh --secure-boot`
  y `sudo sh /mnt/probar-wifi.sh` (ADR-023).
- **ISO live:** `measure-ram-in-qemu.sh` tres veces y `verify-hermetismo-in-qemu.sh`, sobre la
  misma copia.
- Horario: 2-dic, de 19:21 (arranque de la ISO para instalar) a 20:04 (fin del hermetismo), -05:00.

## Resultados

`verificar-instalado`: **VEREDICTO: OK — 0 fallos**, 28 de 28
([informe completo](2026-12-02-qemu-instalado-a1518f1/informe-verificar-instalado.txt)).
`probar-wifi.sh`: sin fallos (visto por Juan José; no escribe en la consola serie).

| Sección | Resultado |
|---|---|
| 1. Cifrado | LUKS2 con PBKDF argon2id; crypttab sin fichero de clave (pide contraseña); `/` sobre el volumen cifrado; `/boot` en claro y separado; arranque UEFI |
| 2. Initramfs | `cryptsetup`, `cryptroot` y el teclado de consola dentro; sin scripts de live-boot |
| 2b. Secure Boot | `SecureBoot=1`, `SetupMode=0` |
| 3. D14 | sin autologin |
| 4. Hermetismo 3B.1 | temporizadores de `apt` enmascarados; ningún listener fuera de loopback |
| 5. Sin instalador ni live | ni Calamares, ni live-boot/config, ni backports; única fuente APT: el pool local; `dracut` y `tpm2-tools` instalables sin red desde el pool |
| 6. 3C.2 | `es_CO.UTF-8`, `America/Bogota`, `/swapfile` de 513 MB dentro del volumen cifrado |
| 7. RAM en reposo | **490 MiB** (MemTotal − MemAvailable), menos de 500 MB. Medida a los 150 s de arranque, con la sesión iniciada y la terminal abierta; el 1-dic, `main` con Wi-Fi/BT instalado dio 464 MiB |
| 8. CLI | `nimbo-audit` 0.1.0-1 instalado, utilizable, con `verify` y el manual |
| 9. Módulos y 3B.2 | `nimbo-red` 0.1.2-1, `nimbo-update-offline` 0.1.2-1, `nimbo-nav` 0.1.5-1, `nimbo-net` 0.1.0-1, `nimbo-bienvenida` 0.1.1-1; `tor`, `nimbo-modo-tor` y `nimbo-leakcheck` no arrancan solos; sin `wg-nimbo` en reposo ni `wg-quick` habilitado; `verify-hardening` **0 fallos (44 comprobaciones)**; `firefox-esr` 140.14.0esr-1~deb12u1 |

El sistema instalado lleva 793 paquetes ([lista](2026-12-02-qemu-instalado-a1518f1/paquetes-instalado.txt)),
frente a 415 en `v1.0.0`. La diferencia son LibreOffice, NetworkManager y BlueZ, PipeWire y las
herramientas de ADR-024.

**ISO live** (misma copia, 2048 MiB de VM, 90 s de reposo, con la bienvenida abierta):

| Medida | Resultado |
|---|---|
| RAM en reposo ×3 | **461 / 473 / 475 MiB**, menos de 500 MB ([1](2026-12-02-qemu-instalado-a1518f1/ram-iso-1.log), [2](2026-12-02-qemu-instalado-a1518f1/ram-iso-2.log), [3](2026-12-02-qemu-instalado-a1518f1/ram-iso-3.log), [escritorio](2026-12-02-qemu-instalado-a1518f1/escritorio-iso.jpg)) |
| Hermetismo, 120 s en reposo | **0 paquetes** capturados (0 DNS, 0 NTP, 0 web, 0 SYN) y **0 listeners** fuera de loopback ([informe](2026-12-02-qemu-instalado-a1518f1/hermetismo-iso.log), [captura](2026-12-02-qemu-instalado-a1518f1/hermetismo-iso.pcap)) |

El margen de RAM es pequeño: según el arranque, la misma ISO varía unos 30–50 MiB en memoria de
procesos (la caché es idéntica). Ninguna de las medidas del 2-dic pasó de 490 MiB.

## Qué se redactó

- **UUID** del volumen LUKS y de la partición GPT → `<UUID-REDACTADO>` (6 apariciones). No son
  secretos, pero identifican un disco concreto.
- **Códigos de color** de la terminal, eliminados.
- No había credenciales que quitar: el informe no contiene ni la contraseña LUKS ni una clave
  de recuperación (esta instalación no tiene TPM).

Los originales están en `repro/out/ci-main-a1518f1/` e `iso/live-build/installed-sb-v110final-*`,
ignorados por git. Hashes de los ficheros versionados:
[`SHA256SUMS`](2026-12-02-qemu-instalado-a1518f1/SHA256SUMS).

## Lo que no cubre

- Hardware real y TPM sobre esta ISO.
- Capturas de red durante la instalación y el arranque del instalado: esta vez no se tomaron
  (`NIMBO_PCAP`). El hermetismo del instalado lo cubre la sección 4; el de la ISO, la captura
  de 120 s.
- Las cinco imágenes de fondo (#134) tienen autoría y licencia sin identificar (`CREDITOS.md`);
  Juan José decidió publicarlas así.

Cualquier cambio en `main` cambia el hash: un release de otro commit necesita su propia
evidencia de QEMU.
