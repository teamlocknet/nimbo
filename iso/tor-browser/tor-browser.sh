#!/usr/bin/env bash
# tor-browser.sh — Tor Browser fijado dentro de la ISO (ADR-024).
#
#   tor-browser.sh descargar <caché>          (anfitrión, antes del contenedor)
#       Deja en <caché>/<sha256>.tar.xz y .asc el paquete de version.env. Si ya está y su
#       SHA-256 es el fijado, no descarga nada.
#   tor-browser.sh instalar <caché> <raíz>    (dentro del contenedor, antes de lb build)
#       Comprueba el SHA-256 fijado y la firma con la clave del Tor Project (gpgv, y la huella
#       de la clave primaria debe ser TB_KEY_FPR). Solo entonces copia el paquete, SIN
#       descomprimir, y version.env a <raíz>/usr/share/nimbo/tor-browser/. Si algo no cuadra,
#       sale con error y el build se para.
#
# TB_ENV y TB_KEYRING cambian version.env y la clave (solo para las pruebas).
set -euo pipefail

AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${TB_ENV:-$AQUI/version.env}"
KEYRING="${TB_KEYRING:-$AQUI/tor-browser-developers.gpg}"
# shellcheck disable=SC1090
. "$ENV_FILE"
: "${TB_VERSION:?}" "${TB_URL:?}" "${TB_SHA256:?}" "${TB_KEY_FPR:?}"

error() { echo "tor-browser.sh: $*" >&2; exit 1; }
sha_ok() { echo "$TB_SHA256  $1" | sha256sum -c --quiet >/dev/null 2>&1; }

descargar() {
    local cache="$1" tar asc tmp
    mkdir -p "$cache"
    tar="$cache/$TB_SHA256.tar.xz"; asc="$tar.asc"
    if [ -f "$tar" ] && [ -f "$asc" ] && sha_ok "$tar"; then
        echo ">> Tor Browser $TB_VERSION: en caché ($tar)"
        return 0
    fi
    echo ">> Tor Browser $TB_VERSION: descargando $TB_URL"
    tmp="$(mktemp -d "$cache/.descarga.XXXXXX")"
    curl -fsSL --retry 5 -o "$tmp/tb.tar.xz" "$TB_URL"
    curl -fsSL --retry 5 -o "$tmp/tb.tar.xz.asc" "$TB_URL.asc"
    sha_ok "$tmp/tb.tar.xz" || { rm -rf "$tmp"; error "el SHA-256 descargado no es el fijado en version.env"; }
    mv "$tmp/tb.tar.xz" "$tar"; mv "$tmp/tb.tar.xz.asc" "$asc"; rm -rf "$tmp"
}

instalar() {
    local cache="$1" raiz="$2" tar asc primaria destino
    tar="$cache/$TB_SHA256.tar.xz"; asc="$tar.asc"
    [ -f "$tar" ] && [ -f "$asc" ] || error "falta el paquete en $cache (¿se ejecutó «descargar»?)"
    sha_ok "$tar" || error "SHA-256 distinto del fijado ($TB_SHA256): paquete alterado"
    case "$KEYRING" in /*) ;; *) KEYRING="$PWD/$KEYRING" ;; esac
    # VALIDSIG <huella-subclave> … <huella-primaria>: el último campo es la clave primaria.
    primaria="$(gpgv --keyring "$KEYRING" --status-fd 1 "$asc" "$tar" 2>/dev/null \
        | awk '$2 == "VALIDSIG" {print $NF}')" || true
    [ "$primaria" = "$TB_KEY_FPR" ] || error "firma no válida o de otra clave (esperada $TB_KEY_FPR)"
    destino="$raiz/usr/share/nimbo/tor-browser"
    install -D -m 0644 "$tar" "$destino/tor-browser.tar.xz"
    install -D -m 0644 "$ENV_FILE" "$destino/version.env"
    echo ">> Tor Browser $TB_VERSION: SHA-256 y firma del Tor Project correctos; en $destino"
}

case "${1:-}" in
    descargar) [ $# -eq 2 ] || error "uso: tor-browser.sh descargar <caché>"; descargar "$2" ;;
    instalar)  [ $# -eq 3 ] || error "uso: tor-browser.sh instalar <caché> <raíz>"; instalar "$2" "$3" ;;
    *) error "uso: tor-browser.sh descargar <caché> | instalar <caché> <raíz>" ;;
esac
