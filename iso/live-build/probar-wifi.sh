#!/bin/sh
# probar-wifi.sh — Wi-Fi a demanda (ADR-023) dentro de la VM, live o instalada.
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
}
trap limpiar EXIT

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
psk="$(od -An -N12 -tx1 /dev/urandom | tr -d ' \n')"
MAC_REAL="$(cat "/sys/class/net/$CL/address")"
nmcli connection add type wifi ifname "$AP" con-name "$AP_CON" autoconnect no ssid "$SSID" \
    802-11-wireless.mode ap 802-11-wireless.band bg ipv4.method manual ipv4.addresses 10.42.0.1/24 \
    ipv6.method disabled wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$psk" >/dev/null \
    && nmcli connection up "$AP_CON" >/dev/null 2>&1 && ok "punto de acceso de prueba en $AP" || ko "no se levantó el punto de acceso"
nmcli connection add type wifi ifname "$CL" con-name "$CL_CON" autoconnect no ssid "$SSID" \
    ipv4.method manual ipv4.addresses 10.42.0.2/24 ipv6.method disabled \
    wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$psk" >/dev/null || ko "no se creó la conexión cliente"
unset psk
conecta() { espera 30 sh -c "nmcli connection up '$CL_CON' >/dev/null 2>&1"; }
if conecta; then
    ok "$CL se conecta a $SSID (WPA2)"
    MAC1="$(cat "/sys/class/net/$CL/address")"
    [ "$MAC1" != "$MAC_REAL" ] && ok "MAC aleatoria: $MAC1 (la de la tarjeta es $MAC_REAL)" || ko "usa la MAC de la tarjeta ($MAC_REAL)"
    nmcli connection down "$CL_CON" >/dev/null 2>&1
    if conecta; then
        MAC2="$(cat "/sys/class/net/$CL/address")"
        [ "$MAC2" != "$MAC1" ] && ok "otra MAC en la conexión siguiente: $MAC2" || ko "repite la MAC $MAC1"
    else ko "no se reconecta"; fi
else ko "$CL no se conecta a $SSID"; fi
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

p ""
p "RESULTADO: $((total-fallos)) de $total OK"
p "NIMBO_WIFI_END"
[ "$fallos" = 0 ]
