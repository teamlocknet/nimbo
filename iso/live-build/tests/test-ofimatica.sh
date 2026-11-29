#!/usr/bin/env bash
# test-ofimatica.sh — la ISO trae LibreOffice (Writer, Calc, Impress) en español y sin fugas.
#
# Por qué existe (28-nov): al usar la ISO como un usuario más, Juan José no tenía con qué abrir
# un .docx o un .xlsx; las demás distros traen ofimática de serie.
#
# Qué exige:
#   - Writer, Calc e Impress con la integración GTK3 (se ven como el resto del escritorio), los
#     menús en español y el corrector ortográfico en español;
#   - ni Base ni Java: Base necesita un JRE y no hace falta para auditar;
#   - una capa de configuración propia (/etc/libreoffice/registry/, que Debian no marca como
#     conffile) que BLOQUEA las imágenes enlazadas a internet: un documento con una imagen
#     remota avisa al abrirse de quién lo abre y desde dónde (web bug). Va `oor:finalized`
#     para que el usuario no pueda reactivarlo. El LibreOffice de Debian no trae buscador de
#     actualizaciones ni envío de fallos; CrashReport=false lo deja escrito igualmente.
#
# Uso: ./iso/live-build/tests/test-ofimatica.sh   (sale con 0 solo si pasa)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LB="$(cd "$HERE/.." && pwd)"
REPO="$(cd "$LB/../.." && pwd)"
LISTA="$LB/config/package-lists/desktop.list.chroot"
XCD="$LB/config/includes.chroot/etc/libreoffice/registry/nimbo-hermetismo.xcd"

fallos=0
ok()    { echo "  ok    $*"; }
falla() { echo "  FALLA $*"; fallos=$((fallos + 1)); }
versionado() { git -C "$REPO" check-ignore -q "$1" && return 1 || return 0; }

echo "== paquetes"
for p in libreoffice-writer libreoffice-calc libreoffice-impress libreoffice-gtk3 libreoffice-l10n-es hunspell-es; do
    grep -qx "$p" "$LISTA" && ok "lista $p" || falla "desktop.list.chroot no incluye $p"
done
for p in libreoffice libreoffice-base default-jre; do
    grep -qx "$p" "$LISTA" && falla "la lista incluye $p (metapaquete, Base o Java)" || ok "sin $p"
done

echo "== capa de configuración sin fugas"
if [ -f "$XCD" ]; then
    python3 -I - "$XCD" <<'EOF' && ok "XML válido" || falla "nimbo-hermetismo.xcd no es XML válido"
import sys, xml.etree.ElementTree as ET
ET.parse(sys.argv[1])
EOF
    python3 -I - "$XCD" <<'EOF' && ok "imágenes remotas bloqueadas y fijadas (finalized)" \
        || falla "no bloquea las imágenes remotas con oor:finalized"
import sys, xml.etree.ElementTree as ET
O = "{http://openoffice.org/2001/registry}"
r = ET.parse(sys.argv[1]).getroot()
for c in r.iter(O + "component-data"):
    if c.get(O + "package") == "org.openoffice.Office" and c.get(O + "name") == "Common":
        for sec in c.findall("node[@" + O + "name='Security']/node[@" + O + "name='Scripting']"):
            for p in sec.findall("prop"):
                if p.get(O + "name") == "BlockUntrustedRefererLinks" and p.get(O + "finalized") == "true" \
                        and p.findtext("value") == "true":
                    sys.exit(0)
sys.exit(1)
EOF
    grep -q 'oor:name="CrashReport"' "$XCD" && ok "CrashReport escrito" || falla "falta CrashReport=false"
    versionado "$XCD" && ok "versionado" || falla "git ignora nimbo-hermetismo.xcd: no llegaría a la ISO"
else
    falla "falta $XCD"
fi

echo
if [ "$fallos" -eq 0 ]; then echo "OK: ofimática"; else echo "FALLAN $fallos comprobaciones"; exit 1; fi
