#!/usr/bin/env bash
# test-herramientas.sh — la ISO trae las herramientas de auditoría del set básico (ADR-024).
#
# Qué exige:
#   - herramientas.list.chroot con nmap, wireshark, tcpdump, netcat-openbsd, john, sqlmap e
#     hydra, versionada;
#   - sin hashcat (decisión de Juan José, 1-dic: +474 MiB por OpenCL; john cubre la CPU);
#   - xz-utils, que necesita el lanzador de Tor Browser.
# Que ninguna arranque un servicio ni abra puertos lo comprueba verify-hermetismo-in-qemu.sh.
#
# Uso: ./iso/live-build/tests/test-herramientas.sh   (sale con 0 solo si pasa)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LB="$(cd "$HERE/.." && pwd)"
REPO="$(cd "$LB/../.." && pwd)"
LISTA="$LB/config/package-lists/herramientas.list.chroot"

fallos=0
ok()    { echo "  ok    $*"; }
falla() { echo "  FALLA $*"; fallos=$((fallos + 1)); }

echo "== lista de herramientas"
if [ -f "$LISTA" ]; then
    for p in nmap wireshark tcpdump netcat-openbsd john sqlmap hydra xz-utils; do
        grep -qx "$p" "$LISTA" && ok "$p" || falla "falta $p"
    done
    grep -qx hashcat "$LISTA" && falla "hashcat no entra (ADR-024)" || ok "sin hashcat"
    git -C "$REPO" check-ignore -q "$LISTA" && falla "git ignora herramientas.list.chroot" \
        || ok "versionada"
else
    falla "falta $LISTA"
fi

echo
if [ "$fallos" -eq 0 ]; then echo "OK: herramientas"; else echo "FALLAN $fallos comprobaciones"; exit 1; fi
