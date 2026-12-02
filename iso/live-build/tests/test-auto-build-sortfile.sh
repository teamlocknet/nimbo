#!/usr/bin/env bash
# test-auto-build-sortfile.sh — el sortfile del squashfs admite rutas con espacios (ADR-002).
#
# Por qué existe (1-dic): wireshark trae /usr/share/wireshark/profiles/No Reassembly/…. El
# guardia de auto/build buscaba espacios con -name, que solo mira el último componente: el
# espacio de la CARPETA pasó, y mksquashfs 4.5.1 se paró con «can't find priority in entry».
# mksquashfs 4.5.1 acepta el espacio escapado («\ »): comprobado en bookworm que la entrada se
# resuelve, se aplica (cambiar su prioridad cambia la imagen) y es determinista.
#
# Qué exige:
#   - con un espacio en una carpeta y otro en un fichero, auto/build termina con 0 y el
#     sortfile los escribe como «\ », con el separador « 0» intacto;
#   - un árbol sin espacios da EXACTAMENTE el sortfile de antes (mismo SHA de ISO);
#   - la barra invertida se escribe «\\» (systemd trae system-systemd\x2dcryptsetup.slice: sin
#     escapar, mksquashfs se comía la barra y la entrada se ignoraba con «Cannot stat»);
#   - un tabulador o un salto de línea en cualquier parte de la ruta abortan el build.
#
# Cómo prueba: como test-auto-build-mtimes.sh, una copia de auto/build con un `lb` falso
# que crea el rootfs en la etapa chroot. Sin contenedor, red ni root.
#
# Uso: ./iso/live-build/tests/test-auto-build-sortfile.sh   (sale con 0 solo si pasa)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AUTO_BUILD="$HERE/../auto/build"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fallos=0
ok()    { echo "  ok    $*"; }
falla() { echo "  FALLA $*"; fallos=$((fallos + 1)); }

mkdir -p "$TMP/bin"
cat > "$TMP/bin/lb" <<'LB'
#!/bin/sh
if [ "$1" = chroot ]; then
    while IFS= read -r f; do mkdir -p "chroot/${f%/*}"; : > "chroot/$f"; done < "$LB_ARBOL"
    [ -z "${LB_RARO:-}" ] || : > "chroot/usr/share/$LB_RARO"
fi
exit 0
LB
chmod +x "$TMP/bin/lb"

# corre <nombre> <fichero-con-rutas> [nombre-raro]  -> deja $TMP/<nombre>/{rc,salida,sort}
corre() {
    local d="$TMP/$1"
    mkdir -p "$d/auto" "$d/config"
    cp "$AUTO_BUILD" "$d/auto/build"
    local rc=0
    ( cd "$d" && PATH="$TMP/bin:$PATH" LB_ARBOL="$2" LB_RARO="${3:-}" SOURCE_DATE_EPOCH=1 \
        sh auto/build ) > "$d/salida" 2>&1 || rc=$?
    echo "$rc" > "$d/rc"
    cp "$d/config/rootfs/squashfs.sort" "$d/sort" 2>/dev/null || : > "$d/sort"
}

echo "== árbol sin espacios: el sortfile no cambia"
printf '%s\n' usr/bin/algo usr/lib/a-b usr/lib/a usr/share/x.y etc/z > "$TMP/lista-normal"
corre normal "$TMP/lista-normal"
[ "$(cat "$TMP/normal/rc")" = 0 ] && ok "auto/build termina con 0" || falla "auto/build falló: $(tail -3 "$TMP/normal/salida")"
( cd "$TMP/normal" && find chroot -xdev -type f -printf '%p 0\n' | LC_ALL=C sort ) > "$TMP/antes.sort"
cmp -s "$TMP/antes.sort" "$TMP/normal/sort" && ok "idéntico al sortfile de antes (byte a byte)" \
    || falla "el sortfile de un árbol sin espacios cambió"

echo "== espacios en una carpeta y en un fichero"
printf '%s\n' usr/bin/algo "usr/share/wireshark/profiles/No Reassembly/preferences" "usr/share/doc/con espacio.txt" \
    'usr/lib/systemd/system/system-systemd\x2dcryptsetup.slice' > "$TMP/lista-espacios"
corre espacios "$TMP/lista-espacios"
[ "$(cat "$TMP/espacios/rc")" = 0 ] && ok "auto/build termina con 0" || falla "auto/build falló: $(tail -3 "$TMP/espacios/salida")"
grep -qxF 'chroot/usr/share/wireshark/profiles/No\ Reassembly/preferences 0' "$TMP/espacios/sort" \
    && ok "espacio de carpeta escapado" || falla "falta «No\\ Reassembly/preferences 0»"
grep -qxF 'chroot/usr/share/doc/con\ espacio.txt 0' "$TMP/espacios/sort" \
    && ok "espacio de fichero escapado" || falla "falta «con\\ espacio.txt 0»"
n="$(find "$TMP/espacios/chroot" -type f | wc -l)"
[ "$(wc -l < "$TMP/espacios/sort")" -eq "$n" ] && ok "una línea por fichero ($n)" \
    || falla "líneas: $(wc -l < "$TMP/espacios/sort"), ficheros: $n"
grep -qxF 'chroot/usr/lib/systemd/system/system-systemd\\x2dcryptsetup.slice 0' "$TMP/espacios/sort" \
    && ok "barra invertida escapada (\\\\)" || falla "falta «system-systemd\\\\x2dcryptsetup.slice 0»"
grep -v '[^\\] 0$' "$TMP/espacios/sort" | grep -q . && falla "hay líneas sin separador « 0» final" \
    || ok "separador « 0» intacto en todas"

echo "== nombres que no se pueden escapar: el build se para"
for raro in "$(printf 'con\ttab')" "$(printf 'con\nsalto')"; do
    corre raro "$TMP/lista-normal" "$raro"
    [ "$(cat "$TMP/raro/rc")" != 0 ] && ok "aborta con $(printf '%q' "$raro")" \
        || falla "no abortó con $(printf '%q' "$raro")"
    rm -rf "$TMP/raro"
done

echo
if [ "$fallos" -eq 0 ]; then echo "OK: sortfile"; else echo "FALLAN $fallos comprobaciones"; exit 1; fi
