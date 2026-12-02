#!/usr/bin/env bash
# test-menu-auditoria.sh — las herramientas de auditoría tienen su propio apartado en el menú
# (ADR-024), como en Kali.
#
# Por qué existe (1-dic): con las herramientas en la ISO, Juan José pidió verlas en el menú de
# aplicaciones, en un apartado propio, y no solo desde la terminal.
#
# Qué exige:
#   - /etc/xdg/menus/applications-merged/nimbo-auditoria.menu (garcon lee applications-merged;
#     así no se toca xfce-applications.menu, que es un conffile de Debian): XML válido, un
#     submenú «Auditoria» con la categoría X-Nimbo-Auditoria y Wireshark, que sale de «Internet»;
#   - el .directory con el nombre «Auditoría»;
#   - una entrada por herramienta de terminal, en X-Nimbo-Auditoria, Terminal=true, que abre la
#     ayuda y deja la terminal abierta; cada programa sale de la receta;
#   - todo versionado.
#
# Uso: ./iso/live-build/tests/test-menu-auditoria.sh   (sale con 0 solo si pasa)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LB="$(cd "$HERE/.." && pwd)"
REPO="$(cd "$LB/../.." && pwd)"
INC="$LB/config/includes.chroot"
LISTAS="$LB/config/package-lists"
MENU="$INC/etc/xdg/menus/applications-merged/nimbo-auditoria.menu"
DIRF="$INC/usr/local/share/desktop-directories/nimbo-auditoria.directory"
APPS="$INC/usr/local/share/applications"

fallos=0
ok()    { echo "  ok    $*"; }
falla() { echo "  FALLA $*"; fallos=$((fallos + 1)); }
versionado() { git -C "$REPO" check-ignore -q "$1" && return 1 || return 0; }
en_receta() { grep -hv '^#' "$LISTAS"/*.list.chroot | grep -qx "$1"; }

echo "== submenú Auditoría"
if [ -f "$MENU" ]; then
    python3 -I - "$MENU" <<'PY' && ok "XML válido; Auditoria con X-Nimbo-Auditoria y Wireshark; Wireshark fuera de Internet" || falla "nimbo-auditoria.menu no hace lo esperado"
import sys, xml.etree.ElementTree as ET
r = ET.parse(sys.argv[1]).getroot()
menus = {m.findtext("Name"): m for m in r.findall("Menu")}
a = menus["Auditoria"]
assert a.findtext("Directory") == "nimbo-auditoria.directory"
inc = ET.tostring(a.find("Include"), encoding="unicode")
assert "<Category>X-Nimbo-Auditoria</Category>" in inc
assert "<Filename>org.wireshark.Wireshark.desktop</Filename>" in inc
exc = ET.tostring(menus["Network"].find("Exclude"), encoding="unicode")
assert "<Filename>org.wireshark.Wireshark.desktop</Filename>" in exc
PY
    versionado "$MENU" && ok "versionado" || falla "git ignora nimbo-auditoria.menu"
else
    falla "falta $MENU"
fi
if [ -f "$DIRF" ]; then
    grep -qx 'Name=Auditoría' "$DIRF" && grep -qx 'Type=Directory' "$DIRF" && ok "nombre «Auditoría»" \
        || falla "el .directory no se llama Auditoría"
    versionado "$DIRF" && ok "versionado .directory" || falla "git ignora nimbo-auditoria.directory"
else
    falla "falta $DIRF"
fi

echo "== una entrada por herramienta de terminal"
# entrada -> paquete de la receta que trae el programa
declare -A HERRAMIENTAS=(
    [nmap]=nmap [tcpdump]=tcpdump [netcat]=netcat-openbsd [john]=john
    [hydra]=hydra [sqlmap]=sqlmap [nimbo-audit]=nimbo-audit
)
for h in "${!HERRAMIENTAS[@]}"; do
    f="$APPS/nimbo-auditoria-$h.desktop"
    if [ ! -f "$f" ]; then falla "falta nimbo-auditoria-$h.desktop"; continue; fi
    grep -q '^Categories=.*X-Nimbo-Auditoria;' "$f" && grep -qx 'Terminal=true' "$f" \
        && grep -q '^Exec=sh -c ".*; exec bash"$' "$f" \
        && ok "$h: en Auditoría, abre la ayuda y deja la terminal" || falla "$h: Categories/Terminal/Exec"
    p="${HERRAMIENTAS[$h]}"
    if [ "$p" = nimbo-audit ]; then
        grep -qx nimbo-audit "$INC/usr/share/nimbo/modulos.list" && ok "$h: módulo propio" || falla "$h: no es un módulo"
    else
        en_receta "$p" && ok "$h: $p en la receta" || falla "$h: $p no está en la receta"
    fi
    versionado "$f" && ok "$h: versionado" || falla "git ignora nimbo-auditoria-$h.desktop"
done

echo
if [ "$fallos" -eq 0 ]; then echo "OK: menú de auditoría"; else echo "FALLAN $fallos comprobaciones"; exit 1; fi
