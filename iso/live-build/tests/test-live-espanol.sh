#!/usr/bin/env bash
# test-live-espanol.sh — la sesión live arranca en español (Colombia), con teclado
# latinoamericano y la hora de Bogotá; Firefox, también en español.
#
# Por qué existe (28-nov): al usar la ISO como un usuario más, Juan José vio que la sesión live
# salía en inglés (live-config deja en_US.UTF-8 si no se le dice otra cosa) aunque el
# instalador ya proponía es_CO.UTF-8 y America/Bogota (ADR-017). Firefox seguía en inglés incluso
# en un sistema en español: le faltaba su paquete de idioma. Decisión de Juan José (29-nov):
# teclado `latam` y Firefox en es-MX (el español de América que trae Debian).
#
# Cómo prueba: lee auto/config y desktop.list.chroot. No compila ni arranca ninguna VM.
#
# Uso: ./iso/live-build/tests/test-live-espanol.sh   (sale con 0 solo si pasa)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$(cd "$HERE/.." && pwd)"
LISTA="$SRC/config/package-lists/desktop.list.chroot"

fallos=0
ok()    { echo "  ok    $*"; }
falla() { echo "  FALLA $*"; fallos=$((fallos + 1)); }

echo "== parámetros de arranque del live (live-config)"
append="$(sed -n 's/^\s*--bootappend-live "\(.*\)" \\$/\1/p' "$SRC/auto/config")"
[ -n "$append" ] && ok "auto/config pasa --bootappend-live" || falla "no se encuentra --bootappend-live en auto/config"
# Los mismos valores que propone el instalador (locale.conf de Calamares, ADR-017).
for kv in locales=es_CO.UTF-8 keyboard-layouts=latam timezone=America/Bogota; do
    [[ " $append " == *" $kv "* ]] && ok "arranca con $kv" || falla "--bootappend-live no lleva $kv"
done
# Lo que ya estaba no se pierde.
for kv in boot=live components hostname=nimbo-live username=nimbo; do
    [[ " $append " == *" $kv "* ]] && ok "conserva $kv" || falla "--bootappend-live perdió $kv"
done
grep -q '^region: *"America"' "$SRC/config/includes.chroot/etc/calamares/modules/locale.conf" \
    && grep -q '^zone: *"Bogota"' "$SRC/config/includes.chroot/etc/calamares/modules/locale.conf" \
    && ok "el instalador propone la misma zona" || falla "locale.conf de Calamares ya no propone America/Bogota"

echo "== paquetes"
# live-config genera el idioma al arrancar con locale-gen (paquete locales); el teclado lo
# aplica con keyboard-configuration, que trae console-setup (lista del instalador).
grep -qx locales "$LISTA" && ok "lista locales" || falla "desktop.list.chroot no incluye locales"
grep -qx console-setup "$SRC/config/package-lists/installer.list.chroot" \
    && ok "console-setup en el live (trae keyboard-configuration)" || falla "falta console-setup en el live"
grep -qx firefox-esr-l10n-es-mx "$LISTA" && ok "Firefox en español (es-MX)" \
    || falla "desktop.list.chroot no incluye firefox-esr-l10n-es-mx"

echo
if [ "$fallos" -eq 0 ]; then echo "OK: live en español"; else echo "FALLAN $fallos comprobaciones"; exit 1; fi
