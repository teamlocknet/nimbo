#!/usr/bin/env bash
# test-wifi.sh — Wi-Fi y Bluetooth a demanda (ADR-023): NetworkManager solo para el Wi-Fi, radios
# apagadas en cada arranque (también el Bluetooth), MAC aleatoria, sin comprobación de
# conectividad y sin enviar el nombre del equipo; el cable sigue siendo de nimbo-red.
#
# Por qué existe (29-nov): la ISO solo tenía red por cable con `sudo nimbo-red on` (ADR-019) y
# un portátil sin cable se quedaba sin red. Juan José decidió el 28-nov traer el Wi-Fi con
# NetworkManager y nm-applet, con firmware no libre como excepción documentada (corrige
# ADR-018) y con polkitd también en el sistema instalado.
#
# Cómo prueba: lee la receta (auto/config, listas, includes.chroot, hooks) y los scripts del
# instalado. No compila ni arranca ninguna VM.
#
# Uso: ./iso/live-build/tests/test-wifi.sh   (sale con 0 solo si pasa)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$(cd "$HERE/.." && pwd)"
REPO="$(cd "$SRC/../.." && pwd)"
INC="$SRC/config/includes.chroot"
LISTA="$SRC/config/package-lists/desktop.list.chroot"
NM_CONF="$INC/etc/NetworkManager/conf.d/nimbo.conf"
MODPROBE="$INC/etc/modprobe.d/nimbo-radios.conf"
NM_DROPIN="$INC/etc/systemd/system/NetworkManager.service.d/nimbo-radios.conf"
HOOK="$SRC/config/hooks/normal/0110-nimbo-radios.hook.chroot"
BT_OVERRIDE="$INC/usr/share/glib-2.0/schemas/90_nimbo-bluetooth.gschema.override"
BT_AUTOSTART="$INC/etc/skel/.config/autostart/blueman.desktop"

fallos=0
ok()    { echo "  ok    $*"; }
falla() { echo "  FALLA $*"; fallos=$((fallos + 1)); }
versionado() { git -C "$REPO" check-ignore -q "$1" && return 1 || return 0; }
# Valor de una clave dentro de una sección de un .ini (sin espacios alrededor del '=').
ini() { [ -f "$1" ] && awk -v s="[$2]" -v k="$3" '
    /^\[/ { dentro = ($0 == s); next }
    dentro && index($0, k "=") == 1 { print substr($0, length(k) + 2); exit }' "$1"; }

echo "== firmware no libre (excepción de ADR-023 a ADR-018)"
grep -Eq -- '^\s*--archive-areas "main non-free-firmware"' "$SRC/auto/config" \
    && ok "auto/config usa main + non-free-firmware" || falla "auto/config no añade non-free-firmware"
# Solo el área de firmware: nada de non-free ni contrib.
grep -Eq -- '--archive-areas .*(contrib|non-free[^-])' "$SRC/auto/config" \
    && falla "auto/config añade contrib o non-free" || ok "sin contrib ni non-free"
for p in firmware-iwlwifi firmware-realtek firmware-atheros firmware-brcm80211 wireless-regdb; do
    grep -qx "$p" "$LISTA" && ok "lista $p" || falla "desktop.list.chroot no incluye $p"
done

echo "== paquetes del Wi-Fi"
# wpasupplicant y wireless-regdb son «Recomienda» de network-manager: la receta no los trae sola.
# rfkill: para que el usuario (y la VM de prueba) vean el estado de las radios.
for p in network-manager network-manager-gnome wpasupplicant polkitd pkexec rfkill; do
    grep -qx "$p" "$LISTA" && ok "lista $p" || falla "desktop.list.chroot no incluye $p"
done
# «Recomienda» de network-manager que no se quieren: módem móvil y marcado telefónico.
for p in modemmanager ppp; do
    grep -qx "$p" "$LISTA" && falla "desktop.list.chroot incluye $p" || ok "sin $p"
done

echo "== polkitd se queda en el instalado"
# nimbo-final.sh hace `apt-get autoremove <lista>`: con polkitd en ella, apt se llevaría
# también network-manager, que depende de él.
SOLO="$INC/usr/lib/nimbo/calamares/solo-instalador.list"
grep -qx polkitd "$SOLO" && falla "solo-instalador.list purga polkitd" || ok "solo-instalador.list no purga polkitd"
grep -Eq '^for pk in .*\bpolkitd\b' "$SRC/verificar-instalado.sh" \
    && falla "verificar-instalado.sh exige que polkitd no esté" || ok "verificar-instalado.sh no exige quitar polkitd"

echo "== NetworkManager: solo Wi-Fi, sin fugas"
# Todo lo que no es Wi-Fi queda sin gestionar: el cable es de nimbo-red (ADR-019) y la
# interfaz de nimbo-net (wg-nimbo), de nimbo-net.
[ "$(ini "$NM_CONF" keyfile unmanaged-devices)" = "except:type:wifi" ] \
    && ok "solo gestiona el Wi-Fi" || falla "[keyfile] unmanaged-devices≠except:type:wifi"
[ "$(ini "$NM_CONF" main no-auto-default)" = "*" ] \
    && ok "no crea conexiones solas" || falla "[main] no-auto-default≠*"
[ "$(ini "$NM_CONF" connectivity enabled)" = "false" ] \
    && ok "sin comprobación de conectividad" || falla "[connectivity] enabled≠false"
[ "$(ini "$NM_CONF" device wifi.scan-rand-mac-address)" = "yes" ] \
    && ok "MAC aleatoria al buscar redes" || falla "[device] wifi.scan-rand-mac-address≠yes"
[ "$(ini "$NM_CONF" connection wifi.cloned-mac-address)" = "random" ] \
    && ok "MAC aleatoria en cada conexión" || falla "[connection] wifi.cloned-mac-address≠random"
for k in ipv4.dhcp-send-hostname ipv6.dhcp-send-hostname; do
    [ "$(ini "$NM_CONF" connection "$k")" = "false" ] \
        && ok "no envía el nombre del equipo ($k)" || falla "[connection] $k≠false"
done
[ "$(ini "$NM_CONF" connection ipv6.ip6-privacy)" = "2" ] \
    && ok "IPv6 con direcciones temporales" || falla "[connection] ipv6.ip6-privacy≠2"

echo "== radios apagadas en cada arranque"
# El núcleo crea toda radio (también una memoria USB Wi-Fi enchufada después) bloqueada.
grep -qx 'options rfkill default_state=0' "$MODPROBE" 2>/dev/null \
    && ok "rfkill default_state=0" || falla "falta 'options rfkill default_state=0' en modprobe.d"
# systemd-rfkill guarda el estado al apagar y lo restaura al arrancar: se enmascara.
grep -q 'ln -sf /dev/null "/etc/systemd/system/${unit}"' "$HOOK" 2>/dev/null \
    && ok "el hook 0110 enmascara con symlinks a /dev/null" || falla "el hook 0110 no enmascara unidades"
for u in systemd-rfkill.service systemd-rfkill.socket; do
    grep -Eq "^for unit in .*\b$u\b" "$HOOK" 2>/dev/null && ok "enmascara $u" || falla "el hook 0110 no enmascara $u"
done
# NetworkManager recuerda «Wi-Fi activado» en su estado; se reescribe antes de cada arranque.
grep -q '^ExecStartPre=.*WirelessEnabled=false' "$NM_DROPIN" 2>/dev/null \
    && ok "NetworkManager arranca con el Wi-Fi desactivado" || falla "el drop-in no fija WirelessEnabled=false"

echo "== Bluetooth"
# BlueZ + Blueman (applet en la barra) y el códec de PipeWire para auriculares.
for p in bluez blueman libspa-0.2-bluetooth; do
    grep -qx "$p" "$LISTA" && ok "lista $p" || falla "desktop.list.chroot no incluye $p"
done
grep -qx pulseaudio-module-bluetooth "$LISTA" && falla "pulseaudio-module-bluetooth no va con PipeWire" \
    || ok "sin pulseaudio-module-bluetooth"
# Blueman, sin configurar, enciende el Bluetooth al iniciar sesión (auto-power-on vale True si
# no tiene valor) y su regla de polkit le deja desbloquear la radio sin contraseña: se fija a
# false con un override del esquema, compilado en el hook 0110.
[ "$(ini "$BT_OVERRIDE" org.blueman.plugins.powermanager auto-power-on)" = "false" ] \
    && ok "Blueman no enciende el Bluetooth al iniciar sesión" || falla "falta auto-power-on=false para Blueman"
grep -q 'glib-compile-schemas' "$HOOK" 2>/dev/null && ok "el hook 0110 compila los esquemas" \
    || falla "el hook 0110 no compila los esquemas (el override no tendría efecto)"
# RAM (29-nov): con blueman-applet en la sesión la ISO medía 499–507 MiB (techo 500); el applet
# solo, 51 MB. No arranca solo: se abre desde el menú. Se oculta con una copia en el autostart del
# usuario nuevo (/etc/skel), sin tocar el conffile /etc/xdg/autostart/blueman.desktop.
grep -qx 'Hidden=true' "$BT_AUTOSTART" 2>/dev/null && ok "blueman-applet no arranca solo (RAM)" \
    || falla "falta /etc/skel/.config/autostart/blueman.desktop con Hidden=true"
# bluetoothd solo atiende al grupo bluetooth (dbus-1/system.d/bluetooth.conf).
grep -Eq '^ +- bluetooth$' "$INC/etc/calamares/modules/users.conf" \
    && ok "el usuario instalado entra en el grupo bluetooth" || falla "users.conf no añade el grupo bluetooth"

echo "== versionado (el .gitignore de live-build ignora includes.chroot/**)"
for f in "$NM_CONF" "$MODPROBE" "$NM_DROPIN" "$HOOK" "$BT_OVERRIDE" "$BT_AUTOSTART"; do
    if [ ! -f "$f" ]; then falla "no existe ${f#"$REPO"/}"
    elif versionado "$f"; then ok "versionado ${f#"$SRC"/}"
    else falla "ignorado por git: ${f#"$REPO"/}"; fi
done

echo "== prueba en la VM (arnés)"
# probar-wifi.sh viaja por el disco de herramientas, como rnf03-en-vm.sh: no entra en la ISO.
PRUEBA="$SRC/probar-wifi.sh"
[ -f "$PRUEBA" ] && bash -n "$PRUEBA" && ok "probar-wifi.sh existe y es sh válido" || falla "falta probar-wifi.sh"
grep -q 'cp "$HERE/probar-wifi.sh" "$tools/"' "$SRC/install-in-qemu.sh" \
    && ok "install-in-qemu.sh lo copia al disco de herramientas" || falla "install-in-qemu.sh no copia probar-wifi.sh"
# La contraseña del punto de acceso de prueba se genera en la VM y no se imprime (CLAUDE.md §5.7).
grep -q '/dev/urandom' "$PRUEBA" 2>/dev/null && ok "contraseña de prueba generada al azar" \
    || falla "probar-wifi.sh no genera su contraseña"
grep -Eq 'echo.*\$(psk|PSK)|printf.*\$(psk|PSK)' "$PRUEBA" 2>/dev/null \
    && falla "probar-wifi.sh imprime la contraseña" || ok "no imprime la contraseña"
[ -f "$PRUEBA" ] && versionado "$PRUEBA" && ok "probar-wifi.sh versionado" || falla "probar-wifi.sh no versionado"
# 30-nov, VM radios2: el punto de acceso no se levantó (nmcli lo pidió con wlan0 aún sin
# preparar) y el cliente reintentó 30 veces con esperas de hasta 90 s: más de una hora en bucle.
grep -q 'espera 30 sh -c "nmcli connection up' "$PRUEBA" \
    && falla "probar-wifi.sh reintenta la conexión del cliente en bucle" || ok "sin bucle de reintentos del cliente"
grep 'nmcli .*connection up' "$PRUEBA" | grep -qv 'nmcli -w [0-9]' \
    && falla "hay un 'nmcli connection up' sin tiempo máximo (-w)" || ok "cada 'nmcli connection up' tiene tiempo máximo"
grep -q '^lista() {' "$PRUEBA" && grep -q 'espera 30 lista "$AP"' "$PRUEBA" \
    && ok "espera a que la radio del punto de acceso esté lista" || falla "no espera a que la radio del punto de acceso esté lista"
grep -q 'if \[ "$ap_ok" = 1 \]; then' "$PRUEBA" \
    && ok "sin punto de acceso, se salta el cliente" || falla "sin punto de acceso, intenta igual el cliente"
grep -q 'journalctl -b -u NetworkManager' "$PRUEBA" \
    && ok "si falla, vuelca el registro de NetworkManager" || falla "si falla, no vuelca el registro de NetworkManager"
# 30-nov: tras un Ctrl+C quedaron sus conexiones de prueba (dash no ejecuta el trap EXIT al
# morir por una señal) y la siguiente pasada falló en «ninguna conexión guardada».
grep -q "^trap 'exit 130' INT TERM" "$PRUEBA" \
    && ok "limpia también tras Ctrl+C" || falla "tras Ctrl+C deja sus conexiones de prueba"
# bluetooth.service solo arranca con un adaptador (ConditionPathIsDirectory=/sys/class/bluetooth):
# se comprueba que no arranca sin él y que está activo una vez aparece.
grep -q 'sin adaptador, bluetoothd no arranca' "$PRUEBA" \
    && ok "comprueba que sin adaptador no hay bluetoothd" || falla "no comprueba bluetoothd sin adaptador"
l_adapt="$(grep -n 'ok "aparece un adaptador Bluetooth"' "$PRUEBA" | cut -d: -f1)"
l_activo="$(grep -n 'ok "bluetoothd activo' "$PRUEBA" | cut -d: -f1)"
[ -n "$l_adapt" ] && [ -n "$l_activo" ] && [ "$l_activo" -gt "$l_adapt" ] \
    && ok "bluetoothd se exige activo después de aparecer el adaptador" || falla "exige bluetoothd activo antes de que haya adaptador"

echo
if [ "$fallos" -eq 0 ]; then echo "OK: Wi-Fi y Bluetooth a demanda"; else echo "FALLAN $fallos comprobaciones"; exit 1; fi
