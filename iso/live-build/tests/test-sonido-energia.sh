#!/usr/bin/env bash
# test-sonido-energia.sh — la ISO suena y la barra muestra volumen y energía; la VM del arnés
# tiene tarjeta de sonido.
#
# Por qué existe (28-nov): al usar la ISO como un usuario más, Juan José abrió el navegador y no
# sonaba nada, y la esquina de la barra no tenía volumen, batería ni brillo. Dos causas: la VM
# del arnés nunca tuvo tarjeta de sonido, y la ISO solo traía libasound2 (sin servidor de
# sonido). La barra de Debian ya reserva los huecos de `pulseaudio` y `power-manager-plugin`,
# pero sus paquetes no estaban.
#
# Cómo prueba: lee desktop.list.chroot y carga lib-qemu.sh para llamar a nimbo_audio_args.
# No arranca ninguna VM.
#
# Uso: ./iso/live-build/tests/test-sonido-energia.sh   (sale con 0 solo si pasa)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$HERE/.."
LISTA="$SRC/config/package-lists/desktop.list.chroot"

fallos=0
ok()    { echo "  ok    $*"; }
falla() { echo "  FALLA $*"; fallos=$((fallos + 1)); }

echo "== paquetes de sonido y energía"
# pipewire-pulse: Firefox y el control de volumen hablan el protocolo de PulseAudio.
# pavucontrol: el mezclador que abre el control de volumen. upower: la batería.
# dbus-user-session: sin bus de sesión para los servicios de usuario, WirePlumber muere al
# arrancar ("Cannot autolaunch D-Bus without X11 $DISPLAY") y solo queda "Dummy Output" (visto
# en la VM el 28-nov). Es "Recomienda" de pipewire-bin, y la receta no instala recomendados.
for p in pipewire pipewire-pulse wireplumber dbus-user-session xfce4-pulseaudio-plugin pavucontrol \
         xfce4-power-manager xfce4-power-manager-plugins upower; do
    grep -qx "$p" "$LISTA" && ok "lista $p" || falla "desktop.list.chroot no incluye $p"
done
grep -qx pulseaudio "$LISTA" && falla "pulseaudio y pipewire-pulse no conviven" || ok "sin pulseaudio"

echo "== tarjeta de sonido del arnés"
# shellcheck source=../lib-qemu.sh
. "$SRC/lib-qemu.sh"
args() { (unset NIMBO_AUDIO; for kv in "$@"; do export "${kv?}"; done
          nimbo_audio_args 2>&1 | tr '\n' ' ') || true; }
if ! declare -F nimbo_audio_args >/dev/null; then
    falla "lib-qemu.sh no define nimbo_audio_args"
else
    a="$(args NIMBO_AUDIO=pipewire)"
    [[ "$a" == "-audiodev pipewire,id=snd0 -device intel-hda -device hda-duplex,audiodev=snd0 " ]] \
        && ok "NIMBO_AUDIO=pipewire: tarjeta HDA con el sonido del anfitrión" || falla "pipewire: '$a'"
    a="$(args NIMBO_AUDIO=pa)"
    [[ "$a" == "-audiodev pa,id=snd0 -device intel-hda -device hda-duplex,audiodev=snd0 " ]] \
        && ok "NIMBO_AUDIO=pa" || falla "pa: '$a'"
    a="$(args NIMBO_AUDIO=no)"
    [[ -z "${a// /}" ]] && ok "NIMBO_AUDIO=no: sin tarjeta" || falla "no: '$a'"
    a="$(args NIMBO_AUDIO=altavoz)"
    [[ "$a" == *ERROR* ]] && ok "valor desconocido → ERROR" || falla "acepta NIMBO_AUDIO=altavoz: '$a'"
    # Por defecto: el de PipeWire si el anfitrión lo tiene; si no, sin tarjeta (QEMU no arranca
    # con un backend que no existe, y el arnés también se usa en WSL2).
    a="$(XDG_RUNTIME_DIR=/nonexistent args)"
    [[ -z "${a// /}" ]] && ok "por defecto sin PipeWire en el anfitrión: sin tarjeta" || falla "por defecto sin pipewire: '$a'"
    d="$(mktemp -d)"; : > "$d/pipewire-0"
    a="$(XDG_RUNTIME_DIR="$d" args)"; rm -rf -- "$d"
    [[ "$a" == "-audiodev pipewire,id=snd0"* ]] && ok "por defecto con PipeWire en el anfitrión: pipewire" \
        || falla "por defecto con pipewire: '$a'"
fi
grep -q 'nimbo_audio_args' "$SRC/install-in-qemu.sh" \
    && ok "install-in-qemu.sh usa nimbo_audio_args" || falla "install-in-qemu.sh no conecta el sonido"

echo
if [ "$fallos" -eq 0 ]; then echo "OK: sonido y energía"; else echo "FALLAN $fallos comprobaciones"; exit 1; fi
