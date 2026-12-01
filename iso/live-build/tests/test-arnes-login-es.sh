#!/usr/bin/env bash
# test-arnes-login-es.sh — las mediciones del arnés entran en la VM aunque el live esté en
# español, y el hermetismo no da OK si no pudo leer los sockets del guest.
#
# Por qué existe (29-nov): con el live en español, el login por serie pregunta «Contraseña:» y
# measure-ram-in-qemu.sh y verify-hermetismo-in-qemu.sh esperaban «Password:». La RAM no se
# pudo medir y, peor, el hermetismo dio «OK, 0 listeners» SIN haber entrado: la línea de
# órdenes tecleada vuelve como eco por la serie con el marcador de inicio, así que el bloque de
# sockets «existía» y solo contenía «Contraseña:». La captura de red (host-side) sí valía.
#
# Cómo prueba: extrae de cada script el patrón con que espera la contraseña y lo compara con
# los dos avisos, como wait_for (grep -Ei); para el hermetismo, ejecuta su comprobación de
# sockets sobre una serie falsa con solo el eco (debe decir «no leídos») y con la salida real
# (debe decir «leídos»). No arranca ninguna VM.
#
# Uso: ./iso/live-build/tests/test-arnes-login-es.sh   (sale con 0 solo si pasa)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$(cd "$HERE/.." && pwd)"

fallos=0
ok()    { echo "  ok    $*"; }
falla() { echo "  FALLA $*"; fallos=$((fallos + 1)); }

echo "== aviso de contraseña (inglés y español)"
for s in measure-ram-in-qemu.sh verify-hermetismo-in-qemu.sh; do
    pat="$(sed -n 's/^if wait_for "\(.*\)" 10; then send "\$PASS_LIVE"; fi$/\1/p' "$SRC/$s")"
    [ -n "$pat" ] || { falla "$s: no se encuentra la espera de la contraseña"; continue; }
    for aviso in "Password: " "password: " "Contraseña: "; do
        printf '%s\n' "$aviso" | grep -Eiq -- "$pat" && ok "$s reconoce '$aviso'" || falla "$s no reconoce '$aviso' (patrón: $pat)"
    done
done

echo "== el hermetismo exige haber leído los sockets"
H="$SRC/verify-hermetismo-in-qemu.sh"
# La comprobación vive en una función, para poder probarla sin VM.
fn="$(sed -n '/^sockets_leidos() {/,/^}/p' "$H")"
if [ -z "$fn" ]; then
    falla "verify-hermetismo-in-qemu.sh no define sockets_leidos()"
else
    eval "$fn"
    eco=$'Contraseña: \r'
    real=$'Netid  State  Recv-Q  Send-Q   Local Address:Port   Peer Address:Port  Process  \r\n--- /proc/net LISTEN (st=0A) ---\r'
    sockets_leidos "$eco" && falla "con solo el eco de la orden, da los sockets por leídos" || ok "solo el eco → no leídos"
    sockets_leidos "$real" && ok "salida real → leídos" || falla "con la salida real, no los da por leídos"
fi
grep -Eq 'if \[ "\$suspect" -eq 0 \] && \[ "\$\{n_listeners:-0\}" -eq 0 \] && sockets_leidos "\$sock_block"' "$H" \
    && ok "el veredicto OK exige sockets leídos" || falla "el veredicto OK no exige haber leído los sockets"

echo
if [ "$fallos" -eq 0 ]; then echo "OK: arnés con login en español"; else echo "FALLAN $fallos comprobaciones"; exit 1; fi
