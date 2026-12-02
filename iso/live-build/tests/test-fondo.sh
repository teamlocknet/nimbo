#!/usr/bin/env bash
# test-fondo.sh — el escritorio arranca con el fondo de nimbo (la araña), en cualquier monitor.
#
# Por qué existe (1-dic): el escritorio enseñaba el ratón de Xfce. xfdesktop 4.18 tiene su fondo
# por defecto fijado en el código (/usr/share/backgrounds/xfce/xfce-shapes.svg, de
# xfdesktop4-data); configurarlo por xfconf exige saber el nombre de cada monitor. Una
# desviación de dpkg lo cambia para todos los monitores, en el live y en el instalado, y
# sobrevive a una actualización del paquete.
#
# Qué exige:
#   - /usr/share/backgrounds/nimbo/nimbo-fondo.svg: SVG válido, autocontenido (sin imágenes ni
#     enlaces externos, nada que cargar de la red) y con texto solo en DejaVu Sans
#     (fonts-dejavu-core, en la receta);
#   - el hook 0120 desvía xfce-shapes.svg con --rename y deja en su lugar un enlace al nuestro;
#   - CREDITOS.md registra la autoría;
#   - todo versionado.
#
# Uso: ./iso/live-build/tests/test-fondo.sh   (sale con 0 solo si pasa)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LB="$(cd "$HERE/.." && pwd)"
REPO="$(cd "$LB/../.." && pwd)"
SVG="$LB/config/includes.chroot/usr/share/backgrounds/nimbo/nimbo-fondo.svg"
HOOK="$LB/config/hooks/normal/0120-nimbo-fondo.hook.chroot"

fallos=0
ok()    { echo "  ok    $*"; }
falla() { echo "  FALLA $*"; fallos=$((fallos + 1)); }
versionado() { git -C "$REPO" check-ignore -q "$1" && return 1 || return 0; }

echo "== el fondo"
if [ -f "$SVG" ]; then
    python3 -I - "$SVG" <<'PY' && ok "SVG válido, 1920×1080, autocontenido, texto en DejaVu Sans" || falla "el SVG no cumple"
import re, sys, xml.etree.ElementTree as ET
texto = open(sys.argv[1], encoding="utf-8").read()
r = ET.fromstring(texto)
assert r.get("viewBox") == "0 0 1920 1080"
assert "<image" not in texto, "imagen incrustada"
for ref in re.findall(r'(?:href|src)="([^"]+)"', texto):
    assert ref.startswith("#"), f"referencia externa: {ref}"
assert "url(" not in re.sub(r"url\(#[^)]+\)", "", texto), "url() externa"
fuentes = set(re.findall(r'font-family="([^"]+)"', texto))
assert fuentes <= {"DejaVu Sans"}, fuentes
PY
    versionado "$SVG" && ok "versionado" || falla "git ignora nimbo-fondo.svg"
else
    falla "falta $SVG"
fi
grep -qx fonts-dejavu-core "$LB/config/package-lists/desktop.list.chroot" && ok "fonts-dejavu-core en la receta" \
    || falla "la receta no trae DejaVu"

echo "== hook 0120: desvía el fondo de Xfce"
if [ -f "$HOOK" ]; then
    [ -x "$HOOK" ] && ok "ejecutable" || falla "el hook no es ejecutable"
    grep -q 'dpkg-divert --package nimbo --rename --divert /usr/share/backgrounds/xfce/xfce-shapes.svg.debian --add /usr/share/backgrounds/xfce/xfce-shapes.svg' "$HOOK" \
        && ok "dpkg-divert --rename de xfce-shapes.svg" || falla "no desvía xfce-shapes.svg"
    grep -q 'ln -s /usr/share/backgrounds/nimbo/nimbo-fondo.svg /usr/share/backgrounds/xfce/xfce-shapes.svg' "$HOOK" \
        && ok "enlace al fondo de nimbo" || falla "no enlaza el fondo de nimbo"
    sh -n "$HOOK" && ok "sintaxis sh" || falla "sintaxis"
    versionado "$HOOK" && ok "versionado" || falla "git ignora el hook 0120"
else
    falla "falta $HOOK"
fi

echo "== procedencia"
grep -q 'usr/share/backgrounds/nimbo/nimbo-fondo.svg' "$REPO/CREDITOS.md" && ok "CREDITOS.md lo registra" \
    || falla "CREDITOS.md no registra el fondo"

echo
if [ "$fallos" -eq 0 ]; then echo "OK: fondo"; else echo "FALLAN $fallos comprobaciones"; exit 1; fi
