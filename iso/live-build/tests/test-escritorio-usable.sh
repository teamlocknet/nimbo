#!/usr/bin/env bash
# test-escritorio-usable.sh — el escritorio de la ISO se puede usar como el de cualquier distro.
#
# Por qué existe (28-nov): al usar v1.0.0 como un usuario más, Juan José encontró que la
# rueda de la barra no hacía nada (era el buscador de aplicaciones, que no está instalado),
# que el planeta y "Firefox ESR" abrían el mismo navegador endurecido sin decirlo, que el
# menú ofrecía un lector de correo inexistente y que no había con qué abrir un texto, un PDF
# o una imagen con doble clic.
#
# Qué exige:
#   - editor, visor de PDF y visor de imágenes en la lista del escritorio;
#   - barra del usuario nuevo (/etc/skel) con el navegador de nimbo y "Configuración";
#     ningún lanzador a programas que la ISO no trae;
#   - la tecla Super abre el menú de aplicaciones y ningún atajo llama al buscador;
#   - el escritorio no muestra el icono "Sistema de archivos";
#   - una sola entrada de navegador ("Navegador seguro") que no reclama imágenes;
#     "Navegador web" y "Lector de correo" fuera del menú.
# Todo va en /etc/skel y /usr/local/share: ningún conffile de Debian se modifica, así que una
# actualización por USB no se queda esperando una pregunta de dpkg.
#
# Uso: ./iso/live-build/tests/test-escritorio-usable.sh   (sale con 0 solo si pasa)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LB="$(cd "$HERE/.." && pwd)"
REPO="$(cd "$LB/../.." && pwd)"
INC="$LB/config/includes.chroot"
LISTA="$LB/config/package-lists/desktop.list.chroot"
XFCONF="$INC/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml"
APPS="$INC/usr/local/share/applications"

fallos=0
ok()    { echo "  ok    $*"; }
falla() { echo "  FALLA $*"; fallos=$((fallos + 1)); }
tiene() { [ -f "$1" ] && grep -Fq -- "$2" "$1"; }
versionado() { git -C "$REPO" check-ignore -q "$1" && return 1 || return 0; }

echo "== aplicaciones para abrir archivos"
for p in mousepad evince ristretto; do
    grep -qx "$p" "$LISTA" && ok "lista $p" || falla "desktop.list.chroot no incluye $p"
done

echo "== barra del usuario nuevo"
PANEL="$XFCONF/xfce4-panel.xml"
if [ -f "$PANEL" ]; then
    for d in xfce4-terminal-emulator.desktop xfce4-file-manager.desktop firefox-esr.desktop xfce-settings-manager.desktop; do
        tiene "$PANEL" "value=\"$d\"" && ok "lanzador $d" || falla "la barra no lanza $d"
    done
    for d in xfce4-appfinder.desktop xfce4-web-browser.desktop; do
        tiene "$PANEL" "$d" && falla "la barra aún lanza $d" || ok "sin $d"
    done
    tiene "$PANEL" 'value="applicationsmenu"' && ok "menú de aplicaciones en la barra" \
        || falla "la barra no tiene el menú de aplicaciones (lo abre Super)"
else
    falla "falta $PANEL"
fi

echo "== atajos de teclado"
ATAJOS="$XFCONF/xfce4-keyboard-shortcuts.xml"
if [ -f "$ATAJOS" ]; then
    tiene "$ATAJOS" '<property name="Super_L" type="string" value="xfce4-popup-applicationsmenu"/>' \
        && ok "Super abre el menú" || falla "Super no abre el menú de aplicaciones"
    tiene "$ATAJOS" '<property name="override" type="bool" value="true"/>' \
        && ok "lista propia completa (override)" || falla "sin override: xfce ignoraría la lista"
    tiene "$ATAJOS" 'xfce4-appfinder' && falla "un atajo llama a xfce4-appfinder (no instalado)" \
        || ok "ningún atajo llama al buscador"
    tiene "$ATAJOS" '&lt;Primary&gt;&lt;Alt&gt;t' && ok "se conservan los atajos de Xfce (Ctrl+Alt+T)" \
        || falla "se perdieron los atajos por defecto de Xfce"
else
    falla "falta $ATAJOS"
fi

echo "== iconos del escritorio"
tiene "$XFCONF/xfce4-desktop.xml" '<property name="show-filesystem" type="bool" value="false"/>' \
    && ok "sin icono Sistema de archivos" || falla "el escritorio muestra Sistema de archivos"

echo "== una sola entrada de navegador"
NAV="$APPS/firefox-esr.desktop"
if [ -f "$NAV" ]; then
    tiene "$NAV" 'Name=Navegador seguro' && ok "se llama Navegador seguro" || falla "el navegador no se distingue"
    tiene "$NAV" 'Exec=/usr/lib/firefox-esr/firefox-esr %u' && ok "abre Firefox ESR (políticas de nimbo-nav)" \
        || falla "Exec no es el Firefox ESR de Debian"
    grep -E '^MimeType=' "$NAV" | grep -q 'image/' && falla "el navegador reclama imágenes" \
        || ok "las imágenes van al visor"
else
    falla "falta $NAV (sustituye por ID a la entrada de Debian)"
fi
for d in xfce4-web-browser xfce4-mail-reader; do
    tiene "$APPS/$d.desktop" 'NoDisplay=true' && ok "$d oculto en el menú" || falla "$d sigue en el menú"
done

echo "== bienvenida en el escritorio (28-nov)"
# Para reabrir el manual sin buscarlo en el menú. /etc/skel se copia al crear cada usuario (el
# live y el del instalador). Sin xdg-user-dirs en la ISO, el escritorio es ~/Desktop. Ejecutable,
# como los lanzadores del instalador en el live (0160-nimbo-instalador).
BIEN="$INC/etc/skel/Desktop/nimbo-bienvenida.desktop"
if [ -f "$BIEN" ]; then
    [ -x "$BIEN" ] && ok "icono de la bienvenida ejecutable" || falla "el icono de la bienvenida no es ejecutable"
    tiene "$BIEN" 'Exec=nimbo-bienvenida' && ! tiene "$BIEN" '--inicio' \
        && ok "abre la bienvenida siempre (sin --inicio)" || falla "el icono no abre nimbo-bienvenida"
    versionado "$BIEN" && ok "versionado etc/skel/Desktop/nimbo-bienvenida.desktop" \
        || falla "git ignora etc/skel/Desktop/nimbo-bienvenida.desktop"
else
    falla "falta $BIEN"
fi

echo "== versionados (el .gitignore de live-build ignora includes.chroot y toda carpeta local/)"
for f in "$XFCONF"/xfce4-panel.xml "$XFCONF"/xfce4-keyboard-shortcuts.xml "$XFCONF"/xfce4-desktop.xml \
         "$APPS"/firefox-esr.desktop "$APPS"/xfce4-web-browser.desktop "$APPS"/xfce4-mail-reader.desktop; do
    versionado "$f" && ok "versionado ${f#"$INC"/}" || falla "git ignora ${f#"$INC"/}: no llegaría a la ISO"
done

echo
if [ "$fallos" -eq 0 ]; then echo "OK: escritorio usable"; else echo "FALLAN $fallos comprobaciones"; exit 1; fi
