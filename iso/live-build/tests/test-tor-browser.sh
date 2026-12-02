#!/usr/bin/env bash
# test-tor-browser.sh — Tor Browser fijado dentro de la ISO (ADR-024).
#
# Qué exige:
#   - iso/tor-browser/version.env con versión, URL del archivo del Tor Project, SHA-256 y la
#     huella de la clave de firma; la clave pública versionada al lado y con esa huella;
#   - tor-browser.sh instalar rechaza un paquete alterado, uno firmado por otra clave y uno
#     cuyo SHA-256 no es el fijado (paquete falso firmado con una clave de prueba que se
#     genera aquí y se borra al salir: ninguna clave entra al repo);
#   - el lanzador nimbo-tor-browser: no abre como root ni con el modo Tor apagado; la primera
#     vez comprueba el SHA, descomprime en ~/.local/share, apunta el proxy al Tor del sistema
#     (127.0.0.1:9050), apaga el actualizador y arranca sin su propio Tor (TOR_PROVIDER=none);
#   - build-in-container.sh descarga e instala el paquete; el .tar.xz no se versiona.
#
# Uso: ./iso/live-build/tests/test-tor-browser.sh   (sale con 0 solo si pasa)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LB="$(cd "$HERE/.." && pwd)"
REPO="$(cd "$LB/../.." && pwd)"
TBD="$REPO/iso/tor-browser"
SCRIPT="$TBD/tor-browser.sh"
INC="$LB/config/includes.chroot"
LANZ="$INC/usr/bin/nimbo-tor-browser"
DESK="$INC/usr/share/applications/nimbo-tor-browser.desktop"
HUELLA_TOR_PROJECT="EF6E286DDA85EA2A4BA7DE684E2C6E8793298290"

fallos=0
ok()    { echo "  ok    $*"; }
falla() { echo "  FALLA $*"; fallos=$((fallos + 1)); }
versionado() { git -C "$REPO" check-ignore -q "$1" && return 1 || return 0; }

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT

echo "== versión fijada"
if [ -f "$TBD/version.env" ]; then
    # shellcheck disable=SC1091
    ( . "$TBD/version.env"
      [[ "${TB_VERSION:-}" =~ ^[0-9]+(\.[0-9]+)+$ ]] && echo "  ok    versión $TB_VERSION" || echo "  FALLA versión"
      [[ "${TB_SHA256:-}" =~ ^[0-9a-f]{64}$ ]] && echo "  ok    SHA-256 fijado" || echo "  FALLA SHA-256"
      [ "${TB_URL:-}" = "https://archive.torproject.org/tor-package-archive/torbrowser/$TB_VERSION/tor-browser-linux-x86_64-$TB_VERSION.tar.xz" ] \
          && echo "  ok    URL permanente del archivo del Tor Project" || echo "  FALLA URL"
      [ "${TB_KEY_FPR:-}" = "$HUELLA_TOR_PROJECT" ] && echo "  ok    huella de la clave del Tor Project" \
          || echo "  FALLA huella de la clave"
    ) > "$T/env.out"
    cat "$T/env.out"; fallos=$((fallos + $(grep -c FALLA "$T/env.out" || true)))
    versionado "$TBD/version.env" && ok "versionado version.env" || falla "git ignora version.env"
else
    falla "falta $TBD/version.env"
fi
if [ -f "$TBD/tor-browser-developers.gpg" ]; then
    fpr="$(gpg --show-keys --with-colons "$TBD/tor-browser-developers.gpg" 2>/dev/null | awk -F: '/^fpr/{print $10; exit}')"
    [ "$fpr" = "$HUELLA_TOR_PROJECT" ] && ok "la clave versionada es la del Tor Project" \
        || falla "la clave versionada tiene otra huella: $fpr"
else
    falla "falta $TBD/tor-browser-developers.gpg"
fi

echo "== instalar: solo un paquete íntegro y firmado"
if [ -x "$SCRIPT" ]; then
    export GNUPGHOME="$T/gnupg"; mkdir -m 700 "$GNUPGHOME"
    gpg -q --batch --passphrase '' --pinentry-mode loopback --quick-gen-key "Prueba <prueba@nimbo.invalid>" ed25519 sign never
    gpg -q --batch --passphrase '' --pinentry-mode loopback --quick-gen-key "Otra <otra@nimbo.invalid>" ed25519 sign never
    fpr_p="$(gpg --with-colons --list-keys prueba@nimbo.invalid | awk -F: '/^fpr/{print $10; exit}')"
    gpg -q --export "$fpr_p" > "$T/clave.gpg"
    mkdir -p "$T/fuente/tor-browser/Browser/TorBrowser/Data/Browser/profile.default" "$T/srv"
    printf '#!/bin/sh\nenv > "$HOME/arranque.env"; echo "$@" > "$HOME/arranque.args"\n' \
        > "$T/fuente/tor-browser/Browser/start-tor-browser"
    chmod +x "$T/fuente/tor-browser/Browser/start-tor-browser"
    tar -C "$T/fuente" -cJf "$T/srv/tb.tar.xz" tor-browser
    gpg -q --batch -u "$fpr_p" --armor --detach-sign -o "$T/srv/tb.tar.xz.asc" "$T/srv/tb.tar.xz"
    sha="$(sha256sum "$T/srv/tb.tar.xz" | cut -d' ' -f1)"
    printf 'TB_VERSION=9.9.9\nTB_URL=file://%s/srv/tb.tar.xz\nTB_SHA256=%s\nTB_KEY_FPR=%s\n' "$T" "$sha" "$fpr_p" > "$T/version.env"
    corre() { TB_ENV="$T/version.env" TB_KEYRING="$T/clave.gpg" "$SCRIPT" "$@"; }

    corre descargar "$T/cache" >/dev/null && corre instalar "$T/cache" "$T/raiz" >/dev/null \
        && ok "paquete íntegro y firmado: instalado" || falla "rechazó un paquete correcto"
    P="$T/raiz/usr/share/nimbo/tor-browser"
    [ -f "$P/tor-browser.tar.xz" ] && cmp -s "$P/tor-browser.tar.xz" "$T/srv/tb.tar.xz" \
        && ok "queda comprimido y sin tocar en /usr/share/nimbo/tor-browser" || falla "no está el paquete en la raíz"
    [ -f "$P/version.env" ] && ok "version.env junto al paquete (lo lee el lanzador)" || falla "falta version.env en la raíz"

    cp "$T/cache/$sha.tar.xz" "$T/bueno"; printf 'x' >> "$T/cache/$sha.tar.xz"
    corre instalar "$T/cache" "$T/raiz2" >/dev/null 2>&1 && falla "instaló un paquete alterado" || ok "paquete alterado: rechazado"
    cp "$T/bueno" "$T/cache/$sha.tar.xz"
    gpg -q --batch -u otra@nimbo.invalid --armor --detach-sign -o "$T/cache/$sha.tar.xz.asc" --yes "$T/cache/$sha.tar.xz"
    corre instalar "$T/cache" "$T/raiz3" >/dev/null 2>&1 && falla "aceptó la firma de otra clave" || ok "firmado por otra clave: rechazado"
    sed -i "s/^TB_SHA256=.*/TB_SHA256=$(printf '0%.0s' $(seq 64))/" "$T/version.env"
    corre instalar "$T/cache" "$T/raiz4" >/dev/null 2>&1 && falla "aceptó un SHA distinto del fijado" || ok "SHA distinto del fijado: rechazado"
    unset GNUPGHOME
else
    falla "falta $SCRIPT (ejecutable)"
fi

echo "== lanzador nimbo-tor-browser"
if [ -x "$LANZ" ] && [ -f "$T/raiz/usr/share/nimbo/tor-browser/tor-browser.tar.xz" ]; then
    mkdir -p "$T/bin" "$T/home"
    printf '#!/bin/sh\n[ "$MODO_TOR" = on ]\n' > "$T/bin/systemctl"
    printf '#!/bin/sh\necho "$@" >> "%s/avisos"\n' "$T" > "$T/bin/notify-send"
    printf '#!/bin/sh\n[ "$1" = -u ] && { echo "${UID_FALSO:-1000}"; exit 0; }; exec /usr/bin/id "$@"\n' > "$T/bin/id"
    chmod +x "$T/bin/"*
    lanza() { env -u XDG_DATA_HOME HOME="$T/home" PATH="$T/bin:/usr/bin:/bin" NIMBO_TB_PAQ="$T/raiz/usr/share/nimbo/tor-browser" "$@" sh "$LANZ"; }
    D="$T/home/.local/share/nimbo/tor-browser"

    lanza env MODO_TOR=off >/dev/null 2>&1 && falla "abrió con el modo Tor apagado" || ok "modo Tor apagado: no abre"
    grep -q "nimbo-tor on" "$T/avisos" 2>/dev/null && ok "avisa cómo encender el modo Tor" || falla "no avisa"
    [ -e "$D" ] && falla "descomprimió sin modo Tor" || ok "no descomprime sin modo Tor"
    lanza env MODO_TOR=on UID_FALSO=0 >/dev/null 2>&1 && falla "abrió como root" || ok "como root: no abre"

    lanza env MODO_TOR=on >/dev/null 2>&1 && ok "con modo Tor: abre" || falla "con modo Tor no abrió"
    U="$D/Browser/TorBrowser/Data/Browser/profile.default/user.js"
    grep -q 'user_pref("network.proxy.socks_port", 9050);' "$U" 2>/dev/null \
        && grep -q 'user_pref("network.proxy.socks_remote_dns", true);' "$U" \
        && ok "proxy al Tor del sistema (127.0.0.1:9050, DNS por Tor)" || falla "user.js sin el proxy del sistema"
    grep -q '"DisableAppUpdate": true' "$D/Browser/distribution/policies.json" 2>/dev/null \
        && ok "actualizador apagado (policies.json)" || falla "sin DisableAppUpdate"
    grep -qx 'TOR_PROVIDER=none' "$T/home/arranque.env" 2>/dev/null && grep -qx 'TOR_SKIP_LAUNCH=1' "$T/home/arranque.env" \
        && ok "arranca sin su propio Tor" || falla "arranca su propio Tor"
    grep -q -- '--detach' "$T/home/arranque.args" 2>/dev/null && ok "start-tor-browser --detach" || falla "sin --detach"
    echo marca > "$D/marca"
    lanza env MODO_TOR=on >/dev/null 2>&1; [ -f "$D/marca" ] && ok "segunda vez: no vuelve a descomprimir" \
        || falla "volvió a descomprimir"

    rm -rf "$T/home/.local"; printf 'x' >> "$T/raiz/usr/share/nimbo/tor-browser/tor-browser.tar.xz"
    lanza env MODO_TOR=on >/dev/null 2>&1 && falla "abrió un paquete alterado" || ok "paquete alterado: no abre"
    [ -e "$D" ] && falla "descomprimió un paquete alterado" || ok "no descomprime un paquete alterado"
else
    falla "falta $LANZ (ejecutable) o no se pudo preparar el paquete de prueba"
fi

echo "== receta"
if [ -f "$DESK" ]; then
    grep -qx 'Exec=nimbo-tor-browser' "$DESK" && ok "menú: Tor Browser abre nimbo-tor-browser" || falla "el .desktop no abre nimbo-tor-browser"
else
    falla "falta $DESK"
fi
for f in "$LANZ" "$DESK" "$SCRIPT" "$TBD/tor-browser-developers.gpg"; do
    versionado "$f" && ok "versionado ${f#"$REPO"/}" || falla "git ignora ${f#"$REPO"/}"
done
versionado "$INC/usr/share/nimbo/tor-browser/tor-browser.tar.xz" \
    && falla "el .tar.xz se versionaría" || ok "el .tar.xz no se versiona"
B="$LB/build-in-container.sh"
grep -q 'tor-browser.sh" descargar' "$B" && grep -q 'tor-browser.sh instalar' "$B" \
    && ok "build-in-container.sh descarga e instala Tor Browser" || falla "build-in-container.sh no prepara Tor Browser"

echo
if [ "$fallos" -eq 0 ]; then echo "OK: Tor Browser"; else echo "FALLAN $fallos comprobaciones"; exit 1; fi
