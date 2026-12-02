# ADR-023 — Wi-Fi y Bluetooth a demanda, con firmware no libre documentado

**Estado:** Aceptado (1-dic: Juan José vio el icono de red y Bluetooth en la ISO de CI de `main`,
[evidencia](../../repro/evidencia/2026-12-01-ci-main-6939853.md); decisiones del 28-nov) · **Dueño:** Juan José (núcleo) · **Corrige:** [ADR-018](ADR-018-firmware-explicito.md) y
[ADR-019](ADR-019-red-a-demanda.md)

## Contexto

- Tras el simulacro, Juan José usó `v1.0.0` como un usuario más (28-nov). Un portátil sin cable
  se queda **sin red**: la única vía es `sudo nimbo-red on` por cable (ADR-019), y ADR-018 dejó
  fuera el firmware que necesitan casi todas las tarjetas Wi-Fi de portátil (está en
  `non-free-firmware`, no en `main`).
- Restricciones que siguen: hermetismo en reposo (RNF-01: 0 sospechosos, 0 listeners), RAM en
  reposo < 500 MB (la ISO estaba en 415), nada sale a la red sin que alguien lo pida, el cable
  sigue siendo de `nimbo-red`.
- Medido en bookworm (snapshot `20260901T000000Z`, sin «Recomienda»): NetworkManager + nm-applet
  traen 32 paquetes; el firmware de Wi-Fi, ~168 MiB instalados.

## Opciones

| Opción | A favor | En contra |
|---|---|---|
| A. Sin Wi-Fi (como `v1.0.0`) | Nada cambia; todo `main` | Un portátil sin cable no tiene red |
| **B. NetworkManager + nm-applet, solo para el Wi-Fi, radios apagadas al arrancar** | Icono en la barra, como cualquier escritorio; el cable no cambia | Un demonio más, `polkitd` en el instalado, firmware no libre, ~150 MiB más de ISO |
| C. `wpa_supplicant` a mano dentro de `nimbo-red` | Sin demonio nuevo | Contraseñas y redes por terminal: no es usable para la persona que lo instala |

## Decisión

**B**, con las condiciones de Juan José (28-nov):

1. **Firmware no libre, como excepción documentada** (corrige ADR-018). La receta añade el área
   `non-free-firmware` (`auto/config`) y lista **a mano**, con su motivo, `firmware-iwlwifi`
   (Intel), `firmware-atheros` (Qualcomm/Atheros), `firmware-brcm80211` (Broadcom) y
   `firmware-realtek` (que además trae `rtl_nic`, la tarjeta de cable de muchos portátiles).
   Nada se deduce de `Contents`. `firmware-misc-nonfree` (MediaTek, 50 MiB) queda fuera hasta que
   un equipo real lo pida.
2. **NetworkManager solo para el Wi-Fi** (`/etc/NetworkManager/conf.d/nimbo.conf`): todo lo que
   no es Wi-Fi queda sin gestionar (`unmanaged-devices=except:type:wifi`): el cable sigue con
   `nimbo-red` y `wg-nimbo` con `nimbo-net`. Sin conexiones automáticas (`no-auto-default=*`).
3. **Sin comprobación de conectividad** (`[connectivity] enabled=false`): no visita ninguna web
   para saber si hay internet.
4. **MAC aleatoria** al buscar redes y en cada conexión; **sin enviar el nombre del equipo** por
   DHCP e IPv6 con direcciones temporales (recomendación de Claude Code aceptada el 29-nov).
5. **Radios apagadas en cada arranque**, en tres capas:
   - el núcleo crea toda radio bloqueada (`options rfkill default_state=0`), también una memoria
     USB Wi-Fi enchufada después;
   - `systemd-rfkill` enmascarado (hook `0110-nimbo-radios`), para que no restaure el estado del
     apagado anterior;
   - NetworkManager arranca con el Wi-Fi desactivado (drop-in que reescribe su estado).
6. **`polkitd` y `pkexec` en el sistema instalado** (antes `nimbo-final.sh` purgaba `polkitd`):
   NetworkManager y nm-applet lo exigen; `pkexec` lo usa `xfce4-power-manager` para el brillo.
7. **Bluetooth** (mismo PR, decisión de Juan José del 29-nov): BlueZ + Blueman y
   `libspa-0.2-bluetooth` (auriculares con PipeWire). `bluetoothd` solo arranca si el equipo tiene
   adaptador (condición de su unidad en Debian; en la VM sin Bluetooth no hay demonio) y la radio
   nace bloqueada por la misma capa del núcleo. **Hallazgo:** sin configurar, Blueman trata
   `auto-power-on` como `True` y, con su regla de polkit (grupos `sudo` y `netdev` sin
   contraseña), desbloquea la radio al iniciar sesión. Se fija a `false` con
   `90_nimbo-bluetooth.gschema.override`, compilado en el hook 0110 con `--strict`
   (determinista: mismo `gschemas.compiled` en dos compilaciones). `bluetoothd` solo atiende al
   grupo `bluetooth`: Calamares lo añade al usuario. `/etc/bluetooth/main.conf` (conffile de
   Debian) no se toca. **RAM (medida el 29-nov):** con el applet de Blueman en la sesión, la ISO
   llegaba a 499–507 MiB en reposo (techo 500); el applet solo, 51 MB. Por eso **no arranca
   solo**: Bluetooth se abre desde el menú (copia oculta en `/etc/skel/.config/autostart/`).

Se dejan fuera a propósito `modemmanager` y `ppp` («Recomienda» de NetworkManager).

## Cómo se verifica

| Qué | Prueba | Pasa si |
|---|---|---|
| Receta | `tests/test-wifi.sh` (rojo primero), en CI | Verde |
| En reposo no sale nada | `verify-hermetismo-in-qemu.sh` sobre la ISO de CI | 0 sospechosos, 0 listeners |
| RAM | `measure-ram-in-qemu.sh` | < 500 MB |
| Reproducible | `repro-verify` | MATCH ×2 |
| Wi-Fi de punta a punta | VM instalada con `mac80211_hwsim` (dos radios: una como punto de acceso del propio NetworkManager, la otra se conecta) | Radios bloqueadas al arrancar; conecta tras encenderlas; MAC distinta de la real |
| Bluetooth sin hardware | `btvirt` (de `bluez-test-tools`, misma versión que `bluez`; solo en el disco de herramientas) | Nace bloqueado; Blueman no lo enciende; se enciende al desbloquearlo |
| El cable sigue igual | `sudo nimbo-red on` en la misma VM | DHCP por cable como antes; NetworkManager no toca la interfaz |
| Instalado | `verificar-instalado.sh` | 0 fallos, `polkitd` presente |

## Consecuencias

- **Gana:** un portátil tiene red sin cable desde el icono de la barra; la red sigue existiendo
  solo cuando alguien la enciende, y el equipo no se deja reconocer por la MAC ni por el nombre.
- **Paga:**
  - **Firmware no libre** en la ISO: blobs binarios que no se pueden auditar. Es la excepción al
    principio «todo FOSS», decidida por Juan José y escrita aquí.
  - Vuelve `libcurl3-gnutls`, que ADR-018 había sacado: `network-manager` **depende** de ella
    (la usa la comprobación de conectividad, que está apagada).
  - `polkitd` y `pkexec` (setuid) quedan en el instalado: más superficie local. Un comando del
    sistema sin `sudo` (p. ej. `nimbo-tor on`) ahora pide la contraseña de administrador en vez
    de fallar con «Access denied».
  - ~150 MiB más de ISO y un demonio más en reposo (sin puertos abiertos).
  - Sin llavero (`gnome-keyring` no viene), nm-applet guarda la contraseña del Wi-Fi como «del
    sistema» (fichero que solo lee root) o la vuelve a pedir; se comprueba en la VM.
  - Con Wi-Fi y cable a la vez, el último que conecta escribe `/etc/resolv.conf`.
- **No cambia:** `v1.0.0` (versión firmada y publicada) sigue igual; esto va a una versión nueva.

## Fecha

2026-11-29 · Aceptado el 2026-12-01
