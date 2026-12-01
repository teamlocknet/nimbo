#!/bin/sh
# probar-wifi.sh — Wi-Fi y Bluetooth a demanda (ADR-023) dentro de la VM, live o instalada.
#
# NO se hornea en la ISO. Viaja en el disco de herramientas del arnés
# (`install-in-qemu.sh arrancar`); dentro del guest, en una terminal:
#       sudo mount -o ro /dev/vdb1 /mnt && sudo sh /mnt/probar-wifi.sh
#
# La VM no tiene tarjeta Wi-Fi: el núcleo de Debian trae mac80211_hwsim, que crea radios Wi-Fi
# de mentira. Con dos, una hace de punto de acceso (lo crea el propio NetworkManager) y la otra
# se conecta a él. Se comprueba: radios apagadas al arrancar y al aparecer, que se encienden
# desde NetworkManager, MAC aleatoria (distinta de la de la tarjeta y en cada conexión), sin
# comprobación de conectividad ni nombre del equipo, y que el cable sigue siendo de nimbo-red.
#
# Bluetooth: si el disco de herramientas trae `btvirt` (de bluez-test-tools, la misma versión que
# bluez; el arnés lo copia si existe iso/live-build/btvirt-prueba), crea un adaptador de mentira
# y comprueba que nace con la radio bloqueada, que Blueman no la enciende y que se enciende solo
# al desbloquearla.
#
# La contraseña del punto de acceso la genera este script al azar y no se imprime nunca
# (CLAUDE.md §5.7). Salida por pantalla y por la consola serie (el arnés la guarda en el host),
# entre NIMBO_WIFI_BEGIN y NIMBO_WIFI_END.
set -u

SALIDA=/dev/null
[ -w /dev/ttyS0 ] && SALIDA=/dev/ttyS0
fallos=0; total=0
p()  { printf '%s\n' "$*"; printf '%s\r\n' "$*" > "$SALIDA" 2>/dev/null || true; }
ok() { total=$((total+1)); p "  OK     $*"; }
ko() { total=$((total+1)); fallos=$((fallos+1)); p "  FALLO  $*"; }
sec(){ p ""; p "== $* =="; }

[ "$(id -u)" = 0 ] || { echo "Ejecuta como root (sudo)."; exit 2; }

AP_CON=nimbo-prueba-ap
CL_CON=nimbo-prueba-cliente
SSID=nimbo-prueba
limpiar() {
    nmcli connection delete "$AP_CON" >/dev/null 2>&1 || true
    nmcli connection delete "$CL_CON" >/dev/null 2>&1 || true
    nmcli radio wifi off >/dev/null 2>&1 || true
    modprobe -r mac80211_hwsim 2>/dev/null || true
    [ -n "${BTVIRT_PID:-}" ] && kill "$BTVIRT_PID" 2>/dev/null || true
    rm -f /tmp/nimbo-btvirt
}
trap limpiar EXIT
# dash no ejecuta el trap EXIT si lo mata una señal: Ctrl+C sale «normal» y así limpia.
trap 'exit 130' INT TERM

# Radios Wi-Fi bloqueadas por software: 1 si todas lo están, 0 si alguna no, vacío si no hay.
radios_wlan_bloqueadas() {
    hay=0; todas=1
    for r in /sys/class/rfkill/rfkill*; do
        [ -e "$r/type" ] && [ "$(cat "$r/type")" = wlan ] || continue
        hay=1; [ "$(cat "$r/soft")" = 1 ] || todas=0
    done
    [ "$hay" = 1 ] && echo "$todas"
}
# espera <segundos> <orden...>: repite la orden hasta que salga con 0.
espera() { _t="$1"; shift; while [ "$_t" -gt 0 ]; do "$@" && return 0; sleep 1; _t=$((_t-1)); done; return 1; }

p "NIMBO_WIFI_BEGIN"
p "fecha: $(date -u +%Y-%m-%dT%H:%M:%SZ) · kernel: $(uname -r) · NetworkManager $(NetworkManager --version 2>/dev/null)"

sec "1. Al arrancar"
[ "$(systemctl is-enabled systemd-rfkill.service 2>&1)" = masked ] \
    && ok "systemd-rfkill enmascarado (no restaura el estado anterior)" || ko "systemd-rfkill: $(systemctl is-enabled systemd-rfkill.service 2>&1)"
[ "$(systemctl is-active NetworkManager 2>&1)" = active ] && ok "NetworkManager activo" || ko "NetworkManager no está activo"
[ "$(nmcli radio wifi 2>&1)" = disabled ] && ok "Wi-Fi desactivado en NetworkManager" || ko "nmcli radio wifi: $(nmcli radio wifi 2>&1)"
conf="$(NetworkManager --print-config 2>/dev/null)"
for k in "unmanaged-devices=except:type:wifi" "no-auto-default=\\*" "wifi.scan-rand-mac-address=yes" \
         "wifi.cloned-mac-address=random" "ipv4.dhcp-send-hostname=false" "ipv6.dhcp-send-hostname=false"; do
    printf '%s\n' "$conf" | grep -q "^$k" && ok "config: $k" || ko "config sin $k"
done
printf '%s\n' "$conf" | sed -n '/^\[connectivity\]/,/^\[/p' | grep -q '^enabled=false' \
    && ok "sin comprobación de conectividad" || ko "[connectivity] no tiene enabled=false"
[ "$(nmcli -t -f CONNECTIVITY general 2>&1)" != full ] && ok "NetworkManager no dice «internet» (no lo comprueba)" \
    || ko "NetworkManager comprobó la conectividad"
cons="$(nmcli -t -f NAME connection show 2>/dev/null)"
[ -z "$cons" ] && ok "ninguna conexión guardada ni automática" || ko "conexiones: $(echo "$cons" | tr '\n' ' ')"
cable="$(nmcli -t -f DEVICE,TYPE,STATE device 2>/dev/null | awk -F: '$2=="ethernet"')"
if [ -z "$cable" ]; then p "  INFO   sin tarjeta de cable en la VM"
elif printf '%s\n' "$cable" | grep -qv ':unmanaged$'; then ko "NetworkManager gestiona el cable: $cable"
else ok "cable sin gestionar por NetworkManager ($(echo "$cable" | cut -d: -f1 | tr '\n' ' '))"; fi

sec "2. Aparecen dos radios Wi-Fi (mac80211_hwsim)"
modprobe mac80211_hwsim radios=2 || { ko "no se pudo cargar mac80211_hwsim"; p "NIMBO_WIFI_END"; exit 1; }
listar_wifi() { nmcli -t -f DEVICE,TYPE device 2>/dev/null | awk -F: '$2=="wifi"{print $1}'; }
dos_wifi() { [ "$(listar_wifi | wc -l)" -ge 2 ]; }
espera 20 dos_wifi && ok "NetworkManager ve dos radios: $(listar_wifi | tr '\n' ' ')" || ko "NetworkManager no ve dos radios Wi-Fi"
AP="$(listar_wifi | sed -n 1p)"; CL="$(listar_wifi | sed -n 2p)"
[ "$(cat /sys/module/rfkill/parameters/default_state 2>/dev/null)" = 0 ] \
    && ok "rfkill default_state=0" || ko "rfkill default_state=$(cat /sys/module/rfkill/parameters/default_state 2>&1)"
[ "$(radios_wlan_bloqueadas)" = 1 ] && ok "las radios nuevas nacen bloqueadas" || ko "hay radios Wi-Fi sin bloquear al aparecer"
rfkill 2>/dev/null | while IFS= read -r l; do p "         | $l"; done

sec "3. Encender y conectar (contraseña generada, no se muestra)"
nmcli radio wifi on
espera 10 sh -c '[ "$(nmcli radio wifi)" = enabled ]' && ok "nmcli radio wifi on" || ko "no se encendió"
desbloq() { [ "$(radios_wlan_bloqueadas)" = 0 ]; }
espera 10 desbloq && ok "NetworkManager desbloqueó las radios" || ko "las radios siguen bloqueadas"
# Tras encender, NetworkManager deja cada radio unos segundos en «unavailable» mientras
# wpa_supplicant la prepara: pedir el punto de acceso antes falla (VM radios2, 30-nov).
lista() { [ "$(nmcli -t -f DEVICE,STATE device 2>/dev/null | awk -F: -v d="$1" '$1==d{print $2}')" = disconnected ]; }
espera 30 lista "$AP" && espera 30 lista "$CL" && ok "las dos radios listas en NetworkManager" \
    || ko "radios sin preparar: $(nmcli -t -f DEVICE,STATE device 2>&1 | tr '\n' ' ')"
# Las últimas líneas de NetworkManager, para que un fallo diga su causa (no escribe la contraseña).
registro_nm() { journalctl -b -u NetworkManager --no-pager -o short-monotonic 2>/dev/null | grep -vi psk \
    | tail -n 40 | while IFS= read -r l; do p "         | $l"; done; }
psk="$(od -An -N12 -tx1 /dev/urandom | tr -d ' \n')"
MAC_REAL="$(cat "/sys/class/net/$CL/address")"
ap_ok=0; err=""
if nmcli connection add type wifi ifname "$AP" con-name "$AP_CON" autoconnect no ssid "$SSID" \
    802-11-wireless.mode ap 802-11-wireless.band bg ipv4.method manual ipv4.addresses 10.42.0.1/24 \
    ipv6.method disabled wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$psk" >/dev/null; then
    for _i in 1 2 3; do
        err="$(nmcli -w 30 connection up "$AP_CON" 2>&1 >/dev/null)" && { ap_ok=1; break; }
        sleep 3
    done
else err="no se creó la conexión"; fi
if [ "$ap_ok" = 1 ]; then
    ok "punto de acceso de prueba en $AP"
    nmcli connection add type wifi ifname "$CL" con-name "$CL_CON" autoconnect no ssid "$SSID" \
        ipv4.method manual ipv4.addresses 10.42.0.2/24 ipv6.method disabled \
        wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$psk" >/dev/null || ko "no se creó la conexión cliente"
    # Dos intentos como mucho: el primero puede no ver aún el punto de acceso en la búsqueda.
    conecta() { nmcli -w 45 connection up "$CL_CON" >/dev/null 2>&1 || { sleep 3; nmcli -w 45 connection up "$CL_CON" >/dev/null 2>&1; }; }
    if conecta; then
        ok "$CL se conecta a $SSID (WPA2)"
        MAC1="$(cat "/sys/class/net/$CL/address")"
        [ "$MAC1" != "$MAC_REAL" ] && ok "MAC aleatoria: $MAC1 (la de la tarjeta es $MAC_REAL)" || ko "usa la MAC de la tarjeta ($MAC_REAL)"
        nmcli connection down "$CL_CON" >/dev/null 2>&1
        if conecta; then
            MAC2="$(cat "/sys/class/net/$CL/address")"
            [ "$MAC2" != "$MAC1" ] && ok "otra MAC en la conexión siguiente: $MAC2" || ko "repite la MAC $MAC1"
        else ko "no se reconecta"; registro_nm; fi
    else ko "$CL no se conecta a $SSID"; registro_nm; fi
else
    ko "no se levantó el punto de acceso: $(printf '%s' "$err" | tr '\n' ' ')"
    registro_nm
    p "  INFO   sin punto de acceso: se salta la conexión del cliente y la MAC"
fi
unset psk
[ "$(nmcli -t -f CONNECTIVITY general 2>&1)" != full ] && ok "sigue sin comprobar la conectividad" || ko "comprobó la conectividad"

sec "4. Apagar"
nmcli connection delete "$AP_CON" "$CL_CON" >/dev/null 2>&1
nmcli radio wifi off
espera 10 sh -c '[ "$(nmcli radio wifi)" = disabled ]' && ok "nmcli radio wifi off" || ko "no se apagó"

sec "5. El cable sigue con nimbo-red"
if [ -z "$cable" ]; then p "  INFO   sin tarjeta de cable: se salta"
elif ! command -v nimbo-red >/dev/null; then ko "no está nimbo-red"
else
    if timeout 60 nimbo-red on > /tmp/nimbo-red-on.txt 2>&1; then ok "nimbo-red on"
    else ko "nimbo-red on falló: $(tail -n 2 /tmp/nimbo-red-on.txt | tr '\n' ' ')"; fi
    nmcli -t -f DEVICE,TYPE,STATE device | awk -F: '$2=="ethernet"' | grep -qv ':unmanaged$' \
        && ko "NetworkManager tomó el cable tras nimbo-red on" || ok "NetworkManager no toca el cable levantado por nimbo-red"
    timeout 30 nimbo-red off >/dev/null 2>&1 && ok "nimbo-red off" || ko "nimbo-red off falló"
    rm -f /tmp/nimbo-red-on.txt
fi

sec "6. Bluetooth (adaptador de mentira con btvirt)"
DIR="$(dirname "$0")"
radio_bt() { for r in /sys/class/rfkill/rfkill*; do
    [ -e "$r/type" ] && [ "$(cat "$r/type")" = bluetooth ] && cat "$r/soft" && return; done; }
powered() { bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2}'; }
if [ ! -f "$DIR/btvirt" ]; then p "  INFO   sin btvirt en el disco de herramientas: se salta"
else
    # bluetooth.service solo arranca si hay adaptador (ConditionPathIsDirectory=/sys/class/bluetooth).
    if [ ! -d /sys/class/bluetooth ]; then
        [ "$(systemctl is-active bluetooth 2>&1)" != active ] && ok "sin adaptador, bluetoothd no arranca" \
            || ko "bluetoothd activo sin adaptador"
    fi
    cp "$DIR/btvirt" /tmp/nimbo-btvirt && chmod 755 /tmp/nimbo-btvirt
    modprobe hci_vhci
    /tmp/nimbo-btvirt -l1 >/dev/null 2>&1 & BTVIRT_PID=$!
    hay_bt() { [ -n "$(radio_bt)" ]; }
    if espera 15 hay_bt; then
        ok "aparece un adaptador Bluetooth"
        espera 10 sh -c '[ "$(systemctl is-active bluetooth)" = active ]' && ok "bluetoothd activo al aparecer el adaptador" \
            || ko "bluetooth.service: $(systemctl is-active bluetooth 2>&1)"
        [ "$(radio_bt)" = 1 ] && ok "nace con la radio bloqueada" || ko "nace con la radio sin bloquear"
        p "         (12 s para que Blueman, si está en la sesión, intente encenderlo)"
        sleep 12
        [ "$(radio_bt)" = 1 ] && ok "Blueman no la encendió" || ko "alguien desbloqueó la radio Bluetooth"
        [ "$(powered)" != yes ] && ok "adaptador apagado (Powered: $(powered))" || ko "el adaptador está encendido"
        rfkill unblock bluetooth
        n=0; while [ "$(powered)" != yes ] && [ "$n" -lt 10 ]; do
            bluetoothctl power on >/dev/null 2>&1; sleep 1; n=$((n+1)); done
        [ "$(powered)" = yes ] && ok "al desbloquearla, se enciende" || ko "no se enciende tras desbloquear (Powered: $(powered))"
        rfkill block bluetooth
        sleep 2
        [ "$(radio_bt)" = 1 ] && ok "se vuelve a apagar" || ko "no se apaga"
    else ko "btvirt no creó ningún adaptador"; fi
    kill "$BTVIRT_PID" 2>/dev/null; BTVIRT_PID=""
    modprobe -r hci_vhci 2>/dev/null || true
fi

p ""
p "RESULTADO: $((total-fallos)) de $total OK"
p "NIMBO_WIFI_END"
[ "$fallos" = 0 ]
