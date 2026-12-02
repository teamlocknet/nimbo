#!/usr/bin/env bash
# test-fondo.sh — el escritorio arranca con el fondo de nimbo (el Fuji), en cualquier monitor.
#
# Por qué existe (1-dic): el escritorio enseñaba el ratón de Xfce. xfdesktop 4.18 tiene su fondo
# por defecto fijado en el código (/usr/share/backgrounds/xfce/xfce-shapes.svg, de
# xfdesktop4-data); configurarlo por xfconf exige saber el nombre de cada monitor. Una
# desviación de dpkg lo cambia para todos los monitores, en el live y en el instalado, y
# sobrevive a una actualización del paquete.
#
# Qué exige:
#   - /usr/share/backgrounds/nimbo/nimbo-fuji.jpg (elegido por Juan José el 2-dic): JPEG de
#     exactamente 1920×1080, sin metadatos Exif. Más grande no se ve mejor y xfdesktop lo
#     descomprime entero en memoria: a 2392×1344 la RAM en reposo llegó a 497 MiB (techo 500);
#     xfdesktop lo abre aunque el nombre desviado acabe en .svg, porque gdk-pixbuf reconoce el
#     formato por el contenido (comprobado en bookworm);
#   - cuatro fondos más para elegir en Configuración → Escritorio (volcán, barco, pradera y
#     moto, elegidos por Juan José el 2-dic), con las mismas condiciones: solo se carga en
#     memoria el fondo puesto, así que no suben la RAM;
#   - el hook 0120 desvía xfce-shapes.svg con --rename y deja en su lugar un enlace al nuestro;
#   - CREDITOS.md registra la autoría;
#   - todo versionado.
#
# Uso: ./iso/live-build/tests/test-fondo.sh   (sale con 0 solo si pasa)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LB="$(cd "$HERE/.." && pwd)"
REPO="$(cd "$LB/../.." && pwd)"
DIR="$LB/config/includes.chroot/usr/share/backgrounds/nimbo"
FONDOS="fuji volcan barco pradera moto"
HOOK="$LB/config/hooks/normal/0120-nimbo-fondo.hook.chroot"

fallos=0
ok()    { echo "  ok    $*"; }
falla() { echo "  FALLA $*"; fallos=$((fallos + 1)); }
versionado() { git -C "$REPO" check-ignore -q "$1" && return 1 || return 0; }

echo "== los fondos"
for f in $FONDOS; do
    IMG="$DIR/nimbo-$f.jpg"
    if [ ! -f "$IMG" ]; then falla "falta nimbo-$f.jpg"; continue; fi
    tipo="$(file -b --mime-type "$IMG")"
    [ "$tipo" = image/jpeg ] && ok "nimbo-$f.jpg: JPEG" || falla "nimbo-$f.jpg no es JPEG: $tipo"
    python3 -I - "$IMG" <<'PY' && ok "nimbo-$f.jpg: 1920×1080 y sin Exif" || falla "nimbo-$f.jpg: resolución o metadatos"
import struct, sys
d = open(sys.argv[1], "rb").read()
i = 2
while i < len(d):
    m = d[i + 1]
    if m == 0xE1:
        assert d[i + 4:i + 8] != b"Exif", "lleva Exif"
    if m in (0xC0, 0xC1, 0xC2):
        h, w = struct.unpack(">HH", d[i + 5:i + 9])
        break
    i += 2 + struct.unpack(">H", d[i + 2:i + 4])[0]
assert (w, h) == (1920, 1080), (w, h)
PY
    versionado "$IMG" && ok "nimbo-$f.jpg: versionado" || falla "git ignora nimbo-$f.jpg"
    grep -q "usr/share/backgrounds/nimbo/nimbo-$f.jpg" "$REPO/CREDITOS.md" && ok "nimbo-$f.jpg: en CREDITOS.md" \
        || falla "CREDITOS.md no registra nimbo-$f.jpg"
done

echo "== hook 0120: desvía el fondo de Xfce"
if [ -f "$HOOK" ]; then
    [ -x "$HOOK" ] && ok "ejecutable" || falla "el hook no es ejecutable"
    grep -q 'dpkg-divert --package nimbo --rename --divert /usr/share/backgrounds/xfce/xfce-shapes.svg.debian --add /usr/share/backgrounds/xfce/xfce-shapes.svg' "$HOOK" \
        && ok "dpkg-divert --rename de xfce-shapes.svg" || falla "no desvía xfce-shapes.svg"
    grep -q 'ln -s /usr/share/backgrounds/nimbo/nimbo-fuji.jpg /usr/share/backgrounds/xfce/xfce-shapes.svg' "$HOOK" \
        && ok "enlace al fondo de nimbo" || falla "no enlaza el fondo de nimbo"
    sh -n "$HOOK" && ok "sintaxis sh" || falla "sintaxis"
    versionado "$HOOK" && ok "versionado" || falla "git ignora el hook 0120"
else
    falla "falta $HOOK"
fi

echo
if [ "$fallos" -eq 0 ]; then echo "OK: fondo"; else echo "FALLAN $fallos comprobaciones"; exit 1; fi
