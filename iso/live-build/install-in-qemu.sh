#!/usr/bin/env bash
# install-in-qemu.sh — arnés HOST-SIDE de instalación (Paso 3C.1, ADR-006).
#
# NO se hornea en la ISO. Levanta una VM UEFI (OVMF) con un disco qcow2 vacío para que
# la instalación se haga CON LOS OJOS, y después arranca el disco instalado.
#
#   ./install-in-qemu.sh instalar [ISO]   # arranca la ISO live con el disco destino vacío
#   ./install-in-qemu.sh arrancar         # arranca el disco YA instalado (pide la clave LUKS)
#   ./install-in-qemu.sh informe          # extrae del log serie el informe de verificación
#   ./install-in-qemu.sh limpiar          # borra disco, NVRAM y logs del arnés
#   ./install-in-qemu.sh evidencia        # extrae la evidencia de probar-tpm.sh (todas las pasadas)
#
# DOS VARIANTES (ADR-006), cada una con su propio disco y sus logs, para tener las dos
# instalaciones a la vez. Antepón --sin-cifrar a cualquier orden para la segunda:
#   ./install-in-qemu.sh instalar              -> lanzador "Instalar nimbo (cifrado, recomendado)"
#   ./install-in-qemu.sh --sin-cifrar instalar -> lanzador "Instalar nimbo sin cifrar (avanzado)"
# Con --sin-cifrar los ficheros llevan el sufijo -sincifrar y el verificador se lanza con
# `--sin-cifrar` (salta solo los chequeos de LUKS).
#
# SECURE BOOT: antepón --secure-boot (combinable con --sin-cifrar, en cualquier orden):
#   ./install-in-qemu.sh --secure-boot instalar
# Arranca con OVMF Secure Boot + llaves de Microsoft (shim se valide de verdad) y SMM. El
# firmware es el de Debian bookworm, del snapshot anclado (ver lib-qemu.sh): HOST-SIDE,
# NO entra en la ISO ni es dependencia del producto. Ficheros con sufijo -sb, y el
# verificador se lanza con `--secure-boot` (exige SecureBoot=1 y SetupMode=0).
#
# TPM 2.0 EMULADO: antepón --tpm (combinable con las demás) para conectar un swtpm
# (Paso 4, nimbo-tpm-setup). Su estado vive en nimbo-install<sufijo>-tpmstate/ y PERSISTE
# entre arranques, como un chip real: borrarlo equivale a un TPM limpiado. Ficheros con
# sufijo -tpm. Requiere swtpm en el host.
#
# VARIANTE LIBRE: NIMBO_VARIANTE=<nombre> separa disco y logs de otras instalaciones; la RAM
# se fija con NIMBO_VM_MB (instalar, def. 4096) y NIMBO_VM_MB_INST (arrancar, def. 2048).
#
# CAPTURA DE RED: NIMBO_PCAP=<fichero.pcap> guarda todo el tráfico del guest (instalar o
# arrancar). Analizar con: tcpdump -nn -r <fichero.pcap>
#
# SIN RED (RNF-03): NIMBO_SIN_RED=1 arranca la VM SIN tarjeta de red (instalar o arrancar).
# Con NIMBO_LOTES=<dir>, `arrancar` lleva además esos lotes de nimbo-update-offline al disco
# de herramientas (en el guest: /mnt/lotes). Dentro: sudo sh /mnt/rnf03-en-vm.sh
#
# DOS VMs EN LA MISMA RED (nimbo-net): NIMBO_RED_ENLACE=escuchar:PUERTO en la primera y
# NIMBO_RED_ENLACE=conectar:PUERTO en la segunda, con el mismo puerto y en ese orden. Es una
# red privada sin salida a internet (solo DHCP); si se apaga la primera, la segunda se queda
# sin red.
#
# SONIDO: la VM lleva una tarjeta HDA conectada al sonido del anfitrión si este tiene
# PipeWire; NIMBO_AUDIO=pipewire|pa|no lo fuerza.
#
# AUTOMATIZACIÓN (evidencia): NIMBO_QEMU_MONITOR=<ruta.sock> expone el monitor de QEMU
# (screendump, sendkey) y NIMBO_QEMU_SERIAL=<espec> sustituye la consola serie a fichero
# (p. ej. unix:<ruta.sock>,server,nowait). Sin ellas, el arnés se comporta como antes.
#
# QUÉ DEJA (todo regenerable, ignorado por git):
#   nimbo-install.qcow2        disco destino (20 GiB, crece bajo demanda)
#   nimbo-install-vars.fd      NVRAM de OVMF del guest (guarda la entrada de arranque UEFI)
#   install-serial.log         consola serie de la sesión live durante la instalación
#   installed-serial.log       consola serie del sistema instalado (aquí cae el informe)
#   installed-informe.txt      informe de verificar-instalado.sh, extraído del serie
#   installed-paquetes.txt     lista de paquetes del sistema instalado
#
# VERIFICACIÓN DEL INSTALADO: `arrancar` conecta un segundo disco de SOLO LECTURA con
# verificar-instalado.sh. Dentro del sistema instalado, en una terminal:
#       sudo mount -o ro /dev/vdb1 /mnt && sudo sh /mnt/verificar-instalado.sh
# El script escribe también por la consola serie; `informe` lo recoge en el host.
#
# Requisitos del host: qemu-system-x86_64 + qemu-img, firmware OVMF y KVM.
#   Arch/Omarchy : pacman -S qemu-desktop edk2-ovmf
#   Fedora       : dnf install qemu-kvm edk2-ovmf
#   Debian/Ubuntu: apt install qemu-system-x86 qemu-utils ovmf
# Con --secure-boot además: curl y bsdtar (libarchive) para traer el OVMF de Debian.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib-qemu.sh
. "$HERE/lib-qemu.sh"

SUF=""; VERIF_ARG=""; LANZADOR="Instalar nimbo (cifrado, recomendado)"; SB=0; TPM=0; CIFRADO=1
while [ $# -gt 0 ]; do
    case "$1" in
        --sin-cifrar)
            SUF="$SUF-sincifrar"; VERIF_ARG="$VERIF_ARG --sin-cifrar"; CIFRADO=0
            LANZADOR="Instalar nimbo sin cifrar (avanzado)"; shift ;;
        --secure-boot)
            SB=1; SUF="$SUF-sb"; VERIF_ARG="$VERIF_ARG --secure-boot"; shift ;;
        --tpm)
            TPM=1; SUF="$SUF-tpm"; shift ;;
        *) break ;;
    esac
done
# NIMBO_VARIANTE=<nombre> añade un sufijo libre (disco, NVRAM, logs y TPM propios), para
# instalaciones de prueba que no deben pisar otras (p. ej. H-002: VM de 1 GiB).
[ -n "${NIMBO_VARIANTE:-}" ] && SUF="$SUF-$NIMBO_VARIANTE"
DISK="$HERE/nimbo-install$SUF.qcow2"
VARS="$HERE/nimbo-install$SUF-vars.fd"
LOG_LIVE="$HERE/install$SUF-serial.log"
LOG_INST="$HERE/installed$SUF-serial.log"
INFORME="$HERE/installed$SUF-informe.txt"
PAQUETES="$HERE/installed$SUF-paquetes.txt"
TPMDIR="$HERE/nimbo-install$SUF-tpmstate"
TPM_SCRIPT="$HERE/../../security/luks-tpm/nimbo-tpm-setup"
SERIAL_APPEND=0   # arrancar: el log serie se ACUMULA entre arranques (pruebas con reinicios)
YO="$0"
case "$SUF" in *-sincifrar*) YO="$YO --sin-cifrar" ;; esac
if [ "$SB" = 1 ]; then YO="$YO --secure-boot"; fi
if [ "$TPM" = 1 ]; then YO="$YO --tpm"; fi
if [ -n "${NIMBO_VARIANTE:-}" ]; then YO="NIMBO_VARIANTE=$NIMBO_VARIANTE $YO"; fi
BASE="$HERE/paquetes-linea-base-3b1.txt"

DISK_GB="${NIMBO_DISK_GB:-20}"
VM_MB="${NIMBO_VM_MB:-4096}"
# RAM del sistema instalado: 2048 MiB, igual que measure-ram-in-qemu.sh, para que la
# cifra de RAM idle sea comparable con la de la sesión live.
VM_MB_INST="${NIMBO_VM_MB_INST:-2048}"
# zoom-to-fit: al maximizar la ventana, la imagen se escala; la resolución de la VM no cambia.
DISPLAY_OPT="${NIMBO_QEMU_DISPLAY:-gtk,zoom-to-fit=on}"
# Tarjeta de vídeo emulada. Con --secure-boot se usa virtio, NO std: el OVMF de Debian
# (2022.11) con la VGA `std` de QEMU (11.1 en el anfitrión de 2026-10) deja la consola
# del kernel ilegible (texto aplastado en una franja) hasta que arranca X — el prompt de
# la contraseña LUKS parece roto aunque funciona. Medido con el MISMO disco: OVMF Debian
# + std → roto, con y sin Secure Boot; OVMF Debian + virtio/bochs-display/qxl → limpio;
# OVMF de Arch (202608) + std → limpio. Es del arnés (firmware emulado + tarjeta
# emulada), no del producto. 10-nov: virtio → bochs-display con resolución fija
# (NIMBO_QEMU_RES, def. 1280x800), porque virtio sigue el tamaño de la ventana GTK.
# La elección vive en nimbo_video_args (lib-qemu.sh). Sobreescribible con NIMBO_QEMU_VGA.
VIDEO_ARGS=()

# --- Firmware OVMF (lib-qemu.sh: resuelto, nunca con ruta fija) ---------------------------
# Sin Secure Boot: el OVMF del host (descriptores de QEMU). Con Secure Boot: el par de
# Debian bookworm del snapshot, con SHA-256 fijado. La máquina con Secure Boot necesita
# SMM y la flash de variables marcada como segura, o el firmware se niega a arrancar.
OVMF_CODE_ENV="${OVMF_CODE:-}"; OVMF_CODE=""; OVMF_VARS_TPL=""; OVMF_ORIGEN=""
MACHINE=(-machine q35)
ovmf_preparar() {
    if [ "$SB" = 1 ]; then
        nimbo_ovmf_secboot || exit 1
        MACHINE=(-machine q35,smm=on -global driver=cfi.pflash01,property=secure,value=on)
    else
        OVMF_CODE="$OVMF_CODE_ENV"
        nimbo_ovmf_resolver || { echo "ERROR: no encuentro OVMF (instala edk2-ovmf / ovmf, o exporta OVMF_CODE y OVMF_VARS)"; exit 1; }
    fi
    local video; video="$(nimbo_video_args "$SB")" || { echo "$video"; exit 1; }
    mapfile -t VIDEO_ARGS <<< "$video"
}

need() { command -v "$1" >/dev/null || { echo "ERROR: falta '$1' en el host (ver Requisitos en la cabecera)"; exit 1; }; }

# --- TPM 2.0 emulado (swtpm) -------------------------------------------------------------
# swtpm escucha en un socket UNIX (ruta corta: el límite es 108 bytes) y termina solo cuando
# QEMU cierra la conexión (--terminate). El estado en $TPMDIR sobrevive a los reinicios.
TPM_ARGS=()
tpm_preparar() {
    [ "$TPM" = 1 ] || return 0
    need swtpm
    mkdir -p "$TPMDIR"
    local sock="${XDG_RUNTIME_DIR:-/tmp}/nimbo-swtpm-$$.sock"
    rm -f "$sock"
    swtpm socket --tpm2 --terminate \
        --tpmstate dir="$TPMDIR" \
        --ctrl type=unixio,path="$sock" \
        --log file="$TPMDIR/swtpm.log",level=1 &
    local i; for i in $(seq 1 50); do [ -S "$sock" ] && break; sleep 0.1; done
    [ -S "$sock" ] || { echo "ERROR: swtpm no levantó su socket ($sock)"; exit 1; }
    TPM_ARGS=(-chardev socket,id=chrtpm,path="$sock" -tpmdev emulator,id=tpm0,chardev=chrtpm -device tpm-tis,tpmdev=tpm0)
    echo ">> TPM    : swtpm (TPM 2.0), estado persistente en $TPMDIR"
}

qemu_base() {
    # $1 = RAM en MiB, $2 = fichero de log serie; el resto, argumentos extra de QEMU.
    local mem="$1" log="$2"; shift 2
    local kvm=()
    if [ -w /dev/kvm ]; then kvm=(-enable-kvm -cpu host); else echo ">> AVISO: sin KVM, irá muy lento"; fi
    local serie
    if [ -n "${NIMBO_QEMU_SERIAL:-}" ]; then
        serie=(-serial "$NIMBO_QEMU_SERIAL")
    elif [ "$SERIAL_APPEND" = 1 ]; then
        printf '\n=== arranque %s (host) ===\n' "$(date -Is)" >> "$log"
        serie=(-chardev file,id=ser0,path="$log",append=on -serial chardev:ser0)
    else
        : > "$log"
        serie=(-serial file:"$log")
    fi
    # Red user-mode (SLIRP). Con NIMBO_PCAP=<fichero> se captura TODO el tráfico del guest
    # (mismo mecanismo que verify-hermetismo-in-qemu.sh): sirve para demostrar que el
    # instalador (p. ej. la pantalla de idioma/zona, 3C.2) no sale a la red. Con
    # NIMBO_SIN_RED=1 la VM no tiene tarjeta (RNF-03). La elección vive en nimbo_red_args.
    local red RED_ARGS
    red="$(nimbo_red_args)" || { echo "$red"; exit 1; }
    mapfile -t RED_ARGS <<< "$red"
    [ -n "${NIMBO_PCAP:-}" ] && echo ">> Captura: $NIMBO_PCAP (todo el tráfico del guest)"
    [ "${NIMBO_SIN_RED:-}" = 1 ] && echo ">> Red    : NINGUNA (-nic none, RNF-03)"
    [ -n "${NIMBO_RED_ENLACE:-}" ] && echo ">> Red    : enlace con otra VM ($NIMBO_RED_ENLACE, 127.0.0.1), sin internet"
    local audio AUDIO_ARGS=()
    audio="$(nimbo_audio_args)" || { echo "$audio"; exit 1; }
    [ -n "$audio" ] && mapfile -t AUDIO_ARGS <<< "$audio"
    if [ -n "$audio" ]; then echo ">> Sonido : tarjeta HDA conectada al sonido del anfitrión"
    else echo ">> Sonido : sin tarjeta (NIMBO_AUDIO=pipewire|pa para tenerla)"; fi
    qemu-system-x86_64 \
        "${kvm[@]}" \
        "${MACHINE[@]}" -m "$mem" -smp 2 \
        -drive if=pflash,format=raw,readonly=on,file="$OVMF_CODE" \
        -drive if=pflash,format=raw,file="$VARS" \
        -drive file="$DISK",if=virtio,format=qcow2 \
        "${VIDEO_ARGS[@]}" -display "$DISPLAY_OPT" \
        "${serie[@]}" \
        ${NIMBO_QEMU_MONITOR:+-monitor unix:"$NIMBO_QEMU_MONITOR",server,nowait} \
        "${RED_ARGS[@]}" \
        "${TPM_ARGS[@]}" \
        "${AUDIO_ARGS[@]}" \
        "$@"
}

cmd_instalar() {
    local iso="${1:-$HERE/live-image-amd64.hybrid.iso}"
    need qemu-system-x86_64; need qemu-img
    [ -f "$iso" ] || { echo "ERROR: no existe la ISO: $iso"; exit 1; }
    ovmf_preparar

    if [ -e "$DISK" ]; then
        echo "ERROR: ya existe $DISK (¿una instalación previa?)."
        echo "       Usa '$YO arrancar' para arrancarla, o '$YO limpiar' para empezar de cero."
        exit 1
    fi
    qemu-img create -f qcow2 "$DISK" "${DISK_GB}G" >/dev/null
    cp "$OVMF_VARS_TPL" "$VARS"

    echo ">> ISO    : $iso ($(du -h "$iso" | cut -f1)) sha256=$(sha256sum "$iso" | cut -c1-16)…"
    echo ">> Disco  : $DISK (${DISK_GB} GiB, vacío)"
    echo ">> OVMF   : $OVMF_CODE"
    echo ">> Origen : $OVMF_ORIGEN"
    echo ">> Secure Boot: $([ "$SB" = 1 ] && echo 'ACTIVO (llaves MS inscritas, SMM)' || echo 'apagado')  ·  vídeo: ${VIDEO_ARGS[*]}"
    echo ">> Serie  : $LOG_LIVE"
    echo
    echo "   EN LA VM: escritorio live -> icono '$LANZADOR'"
    echo "   (o menú Aplicaciones > Sistema)."
    if [ "$CIFRADO" = 1 ]; then
        echo "   El cifrado es obligatorio en este lanzador: pon una contraseña LUKS que recuerdes."
    else
        echo "   En este lanzador NO debe aparecer la casilla de cifrado."
    fi
    echo "   Al terminar, apaga la VM y ejecuta:  $YO arrancar"
    echo
    tpm_preparar
    qemu_base "$VM_MB" "$LOG_LIVE" -cdrom "$iso" -boot menu=on
}

cmd_arrancar() {
    need qemu-system-x86_64
    [ -f "$DISK" ] && [ -f "$VARS" ] || { echo "ERROR: no hay instalación ($DISK). Ejecuta primero '$YO instalar'."; exit 1; }
    ovmf_preparar

    # Disco auxiliar de solo lectura con el verificador (vvfat: un directorio del host
    # servido como FAT). No toca ni la ISO ni el disco instalado.
    local tools; tools="$(mktemp -d "${TMPDIR:-/tmp}/nimbo-verif.XXXXXX")"
    # La ruta se expande AHORA (printf %q): `tools` es local y ya no existe cuando el trap corre
    # al salir; con set -u, 'rm -rf "$tools"' fallaba y la carpeta (con la copia de la clave de
    # prueba) quedaba en /tmp. Test: tests/test-arnes-limpia-temporales.sh.
    trap "rm -rf -- $(printf '%q' "$tools")" EXIT
    cp "$HERE/verificar-instalado.sh" "$tools/"
    [ -f "$BASE" ] && cp "$BASE" "$tools/"
    # Paso 4: nimbo-tpm-setup viaja por el mismo disco auxiliar (se valida sin tocar la ISO).
    [ -f "$TPM_SCRIPT" ] && cp "$TPM_SCRIPT" "$HERE/probar-tpm.sh" "$tools/"
    # H-002 (ADR-009): los tres ficheros de la receta + su instalador de prueba (probar-h002.sh).
    local ic="$HERE/config/includes.chroot"
    if [ -f "$ic/usr/lib/nimbo/initramfs/cryptsetup-envoltorio" ]; then
        cp "$HERE/probar-h002.sh" "$tools/"
        cp "$ic/usr/lib/nimbo/initramfs/cryptsetup-envoltorio" "$tools/h002-cryptsetup-envoltorio"
        cp "$ic/etc/initramfs-tools/hooks/nimbo-cryptsetup-honesto" "$tools/h002-nimbo-cryptsetup-honesto"
        cp "$ic/etc/initramfs-tools/scripts/local-top/nimbo-aviso-ram" "$tools/h002-nimbo-aviso-ram"
    fi
    # RNF-03 (16-nov): la prueba sin red y, con NIMBO_LOTES=<dir>, los lotes de
    # nimbo-update-offline que genera preparar-lotes-rnf03.py (solo lectura, como el resto).
    cp "$HERE/rnf03-en-vm.sh" "$tools/"
    # ADR-023 (29-nov): Wi-Fi a demanda con radios de mentira (mac80211_hwsim).
    cp "$HERE/probar-wifi.sh" "$tools/"
    # Bluetooth sin hardware: btvirt de bluez-test-tools (fuera de git; ver probar-wifi.sh).
    [ -f "$HERE/btvirt-prueba" ] && cp "$HERE/btvirt-prueba" "$tools/btvirt"
    # Bluetooth sin hardware: btvirt de bluez-test-tools (fuera de git; ver probar-wifi.sh).
    [ -f "$HERE/btvirt-prueba" ] && cp "$HERE/btvirt-prueba" "$tools/btvirt"
    if [ -n "${NIMBO_LOTES:-}" ]; then
        [ -d "$NIMBO_LOTES" ] || { echo "ERROR: NIMBO_LOTES=$NIMBO_LOTES no es un directorio"; exit 1; }
        cp -r "$NIMBO_LOTES" "$tools/lotes"
    fi
    # Clave LUKS GENERADA para pruebas (.gitignore): viaja al guest para añadirla como
    # keyslot de prueba con `cryptsetup luksAddKey … /mnt/clave-prueba.txt`, de modo que la
    # persona solo teclea SU contraseña y las mediciones automáticas usan la de prueba.
    [ -f "$HERE/.clave-prueba-luks" ] && cp "$HERE/.clave-prueba-luks" "$tools/clave-prueba.txt"

    echo ">> Disco  : $DISK (sin ISO: arranca lo instalado)"
    echo ">> Secure Boot: $([ "$SB" = 1 ] && echo 'ACTIVO' || echo 'apagado')  ·  OVMF: $OVMF_ORIGEN"
    echo ">> Serie  : $LOG_INST"
    echo
    if [ "$CIFRADO" = 1 ]; then
        echo "   CON LOS OJOS: debe pedir la CONTRASEÑA LUKS antes de arrancar, y llegar al"
    else
        echo "   CON LOS OJOS: NO debe pedir contraseña de disco, y debe llegar al"
    fi
    echo "   greeter de lightdm SIN entrar solo (D14). Luego, en una terminal del guest:"
    echo "       sudo mount -o ro /dev/vdb1 /mnt && sudo sh /mnt/verificar-instalado.sh$VERIF_ARG"
    echo "   (para la RAM idle, espera ~90 s tras iniciar sesión antes de lanzarlo)."
    echo "   Wi-Fi (ADR-023):  sudo mount -o ro /dev/vdb1 /mnt && sudo sh /mnt/probar-wifi.sh"
    echo "   Al terminar, apaga la VM y ejecuta:  $YO informe"
    echo
    if [ "$TPM" = 1 ]; then
        echo "   PASO 4 (TPM): en una terminal del guest, como root:"
        echo "       sudo mount -o ro /dev/vdb1 /mnt && sudo sh /mnt/probar-tpm.sh"
        echo "   (tras un reinicio: sudo sh /mnt/probar-tpm.sh --solo-evidencia)"
        echo "   La salida queda en $LOG_INST; al apagar:  $YO evidencia"
        echo
    fi
    tpm_preparar
    SERIAL_APPEND=1
    qemu_base "$VM_MB_INST" "$LOG_INST" \
        -drive file=fat:ro:"$tools",if=virtio,format=raw,readonly=on
}

cmd_informe() {
    [ -s "$LOG_INST" ] || { echo "ERROR: no hay log serie del instalado ($LOG_INST)."; exit 1; }
    tr -d '\r' < "$LOG_INST" | awk '/NIMBO_VERIF_BEGIN/{f=1} f{print} /NIMBO_VERIF_END/{f=0}' > "$INFORME"
    [ -s "$INFORME" ] || { echo "ERROR: el log serie no contiene el informe. ¿Se ejecutó verificar-instalado.sh como root?"; exit 1; }
    awk '/NIMBO_PKGS_BEGIN/{f=1;next} /NIMBO_PKGS_END/{f=0} f' "$INFORME" > "$PAQUETES"

    sed '/^== 7\./,$d' "$INFORME" | grep -v '^NIMBO_'
    echo
    echo "== Paquetes: instalado vs línea base 3B.1 =="
    echo "   instalado : $(wc -l < "$PAQUETES") paquetes"
    if [ -f "$BASE" ]; then
        # Nombres sin sufijo de arquitectura (":amd64") y orden de bytes en AMBAS listas.
        local b i; b="$(mktemp)"; i="$(mktemp)"
        grep -v '^#' "$BASE" | cut -f1 | sed 's/:.*//' | LC_ALL=C sort -u > "$b"
        cut -f1 "$PAQUETES" | sed 's/:.*//' | LC_ALL=C sort -u > "$i"
        echo "   base 3B.1 : $(wc -l < "$b") paquetes"
        echo "   -- en el instalado y NO en la base (deberían ser solo arranque/cifrado/teclado):"
        LC_ALL=C comm -23 "$i" "$b" | sed 's/^/      + /'
        echo "   -- en la base y NO en el instalado (deberían ser solo paquetes live):"
        LC_ALL=C comm -13 "$i" "$b" | sed 's/^/      - /'
        rm -f "$b" "$i"
    fi
    echo
    grep '^VEREDICTO' "$INFORME" || true
    echo ">> Informe completo: $INFORME"
    echo ">> Lista de paquetes: $PAQUETES"
}

cmd_evidencia() {
    # Ejecuciones de probar-tpm.sh (NIMBO_TPM_RUN_*) y volcados (NIMBO_TPM_EVID_*) del log
    # serie acumulado → un fichero con el nombre de la última evidencia.
    [ -s "$LOG_INST" ] || { echo "ERROR: no hay log serie del instalado ($LOG_INST)."; exit 1; }
    local limpio n out
    limpio="$(mktemp)"; tr -d '\r' < "$LOG_INST" > "$limpio"
    n="$(grep -ao 'NIMBO_TPM_EVID_BEGIN [0-9TZ]*' "$limpio" | tail -1 | awk '{print $2}')"
    [ -n "$n" ] || { rm -f "$limpio"; echo "ERROR: el log serie no tiene evidencia de probar-tpm.sh."; exit 1; }
    out="$HERE/installed$SUF-evidencia-$n.txt"
    # TODOS los bloques del log acumulado, en orden, con las marcas de arranque entre medias
    # (una validación como V2 tiene evidencia antes y después del reinicio).
    # Los marcadores pueden no empezar la línea: GRUB deja secuencias de escape sin salto de
    # línea en la serie. Se busca el marcador en cualquier posición y se recorta lo previo.
    awk '/^=== arranque /{print; next}
         /NIMBO_TPM_(RUN|EVID)_BEGIN /{sub(/.*NIMBO_TPM_/, "NIMBO_TPM_"); f=1}
         f{print}
         /NIMBO_TPM_(RUN_END|EVID_END)/{f=0; print ""}' "$limpio" > "$out"
    rm -f "$limpio"
    # CREDENCIALES: la fase 2 imprime la clave de recuperación del volumen de PRUEBA, así que
    # el fichero original lleva una credencial. Regla del proyecto: ninguna credencial entra
    # al repo ni a la evidencia de sustentación. Ambos ficheros están en .gitignore; si hay
    # que versionar o mostrar algo, se usa SOLO la copia -redactada.
    # Formato de systemd: 8 bloques de 8 caracteres "modhex" separados por guiones.
    local red="${out%.txt}-redactada.txt" patron='([cbdefghijklnrtuv]{8}-){7}[cbdefghijklnrtuv]{8}'
    sed -E "s/$patron/[CLAVE DE RECUPERACIÓN REDACTADA]/g" "$out" > "$red"
    if grep -qE "$patron" "$red"; then
        rm -f "$red"; echo "ERROR: la redacción no eliminó la clave de recuperación; no hay copia redactada."; exit 1
    fi
    cat "$red"
    echo
    echo ">> Evidencia (original, con credenciales de prueba; NO se versiona): $out"
    echo ">> Copia redactada (la única que se puede versionar o mostrar):      $red"
}

cmd_limpiar() {
    rm -f "$DISK" "$VARS" "$LOG_LIVE" "$LOG_INST" "$INFORME" "$PAQUETES"
    rm -rf "$TPMDIR"
    echo ">> Arnés limpio."
}

case "${1:-}" in
    instalar) shift; cmd_instalar "$@" ;;
    arrancar) cmd_arrancar ;;
    informe)  cmd_informe ;;
    evidencia) cmd_evidencia ;;
    limpiar)  cmd_limpiar ;;
    *) sed -n '2,38p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
