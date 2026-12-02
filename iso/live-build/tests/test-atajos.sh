#!/usr/bin/env bash
# test-atajos.sh — cada atajo de teclado del escritorio abre un programa que la ISO trae.
#
# Por qué existe (1-dic): Imprimir pantalla (xfce4-screenshooter), Ctrl+Mayús+Esc
# (xfce4-taskmanager), Ctrl+Alt+Esc (xkill), Alt+Super+S (orca) y la tecla Correo apuntaban a
# programas que no están en la receta: la tecla no hacía nada.
#
# Qué exige:
#   - el programa de cada atajo sale de un paquete de la receta (tabla de abajo; un programa
#     que no esté en la tabla falla, así un atajo nuevo obliga a decir de dónde sale);
#   - las capturas usan nimbo-captura (maim, sin red), no xfce4-screenshooter, que ofrece
#     subir la imagen a Imgur;
#   - sin atajos a orca ni al lector de correo;
#   - nimbo-captura ejecutable y versionado.
#
# Uso: ./iso/live-build/tests/test-atajos.sh   (sale con 0 solo si pasa)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LB="$(cd "$HERE/.." && pwd)"
REPO="$(cd "$LB/../.." && pwd)"
INC="$LB/config/includes.chroot"
LISTAS="$LB/config/package-lists"
ATAJOS="$INC/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-keyboard-shortcuts.xml"
CAPTURA="$INC/usr/bin/nimbo-captura"

fallos=0
ok()    { echo "  ok    $*"; }
falla() { echo "  FALLA $*"; fallos=$((fallos + 1)); }
en_receta() { grep -hv '^#' "$LISTAS"/*.list.chroot | grep -qx "$1"; }
versionado() { git -C "$REPO" check-ignore -q "$1" && return 1 || return 0; }

# programa -> paquete de la receta que lo trae (directo o como dependencia declarada).
declare -A ORIGEN=(
    [xfce4-popup-applicationsmenu]=xfce4-panel
    [xfce4-session-logout]=xfce4-session
    [xflock4]=xfce4-session
    [exo-open]=xfce4-settings          # exo-utils es dependencia de xfce4-settings y thunar
    [xfce4-display-settings]=xfce4-settings
    [xfdesktop]=xfdesktop4
    [thunar]=thunar
    [nimbo-captura]=maim
    [xkill]=x11-utils
    [xfce4-taskmanager]=xfce4-taskmanager
)

echo "== cada atajo abre algo que la ISO trae"
[ -f "$ATAJOS" ] || { echo "falta $ATAJOS"; exit 1; }
mapfile -t programas < <(grep -o 'type="string" value="[^"]*"' "$ATAJOS" | sed 's/.*value="//; s/"$//' \
    | awk '{print $1}' | sort -u)
for prog in "${programas[@]}"; do
    paquete="${ORIGEN[$prog]:-}"
    if [ -z "$paquete" ]; then
        falla "$prog: no se sabe de qué paquete sale (añádelo a la tabla o quita el atajo)"
    elif en_receta "$paquete"; then
        ok "$prog ($paquete)"
    else
        falla "$prog: $paquete no está en la receta"
    fi
done

echo "== capturas de pantalla sin red"
grep -q 'xfce4-screenshooter' "$ATAJOS" && falla "un atajo usa xfce4-screenshooter (ofrece subir a Imgur)" \
    || ok "ningún atajo usa xfce4-screenshooter"
for a in 'name="Print" type="string" value="nimbo-captura pantalla"' \
         'name="&lt;Alt&gt;Print" type="string" value="nimbo-captura ventana"' \
         'name="&lt;Shift&gt;Print" type="string" value="nimbo-captura zona"'; do
    grep -Fq "$a" "$ATAJOS" && ok "atajo ${a%% type=*}" || falla "falta el atajo: $a"
done
for p in maim xdotool ristretto; do
    en_receta "$p" && ok "receta: $p" || falla "nimbo-captura necesita $p y no está en la receta"
done
if [ -f "$CAPTURA" ]; then
    [ -x "$CAPTURA" ] && ok "nimbo-captura ejecutable" || falla "nimbo-captura no es ejecutable"
    versionado "$CAPTURA" && ok "nimbo-captura versionado" || falla "git ignora usr/bin/nimbo-captura"
else
    falla "falta $CAPTURA"
fi

echo "== nimbo-captura con maim, xdotool y ristretto falsos"
if [ -x "$CAPTURA" ]; then
    T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
    mkdir -p "$T/bin" "$T/home"
    printf '#!/bin/sh\necho "maim $*" >> "%s/log"; for a; do f="$a"; done; : > "$f"\n' "$T" > "$T/bin/maim"
    printf '#!/bin/sh\necho 4242\n' > "$T/bin/xdotool"
    printf '#!/bin/sh\necho "ristretto $*" >> "%s/log"\n' "$T" > "$T/bin/ristretto"
    printf '#!/bin/sh\necho 2026-12-01_120000\n' > "$T/bin/date"
    chmod +x "$T/bin/"*
    corre() { HOME="$T/home" PATH="$T/bin:/usr/bin:/bin" sh "$CAPTURA" "$@"; }
    corre pantalla && corre ventana && corre zona || falla "nimbo-captura falló"
    C="$T/home/Capturas"
    [ -f "$C/2026-12-01_120000.png" ] && [ -f "$C/2026-12-01_120000-2.png" ] && [ -f "$C/2026-12-01_120000-3.png" ] \
        && ok "tres capturas en el mismo segundo: ninguna se sobrescribe" || falla "se sobrescribió una captura"
    grep -q -- '--window=4242' "$T/log" && ok "ventana: la activa (xdotool)" || falla "ventana no usa la activa"
    grep -q -- 'maim --hidecursor --select' "$T/log" && ok "zona: selección" || falla "zona no selecciona"
    [ "$(grep -c '^ristretto ' "$T/log")" -eq 3 ] && ok "abre cada captura en el visor" || falla "no abre el visor"
    corre otra 2>/dev/null && falla "acepta un modo desconocido" || ok "modo desconocido: error"
fi

echo "== sin atajos a programas que no vienen"
for p in orca MailReader; do
    grep -q "$p" "$ATAJOS" && falla "sigue el atajo a $p" || ok "sin atajo a $p"
done
en_receta xfce4-screenshooter && falla "xfce4-screenshooter en la receta" || ok "xfce4-screenshooter fuera"

echo
if [ "$fallos" -eq 0 ]; then echo "OK: atajos"; else echo "FALLAN $fallos comprobaciones"; exit 1; fi
