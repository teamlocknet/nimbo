#!/usr/bin/env bash
# comprobar-adr024.sh — filas de ADR-024 «Herramientas» y «se niega sin modo Tor», sobre la ISO
# live, por la consola serie (mismo método que verify-hermetismo-in-qemu.sh). Sin tarjeta de red.
set -euo pipefail
ISO="$1"; OUT="$2"
D="$(mktemp -d /tmp/claude-1000/adr024.XXXXXX)"
SER="$D/ser.sock"; MON="$D/mon.sock"; LOG="$OUT/serie.log"
qemu-system-x86_64 -enable-kvm -cpu host -m 2048 -smp 2 -display none -vga std -nic none \
    -serial "unix:$SER,server,nowait" -monitor "unix:$MON,server,nowait" \
    -cdrom "$ISO" -boot d -no-reboot &
QPID=$!
trap 'kill $QPID 2>/dev/null || true; rm -rf "$D"' EXIT
mon() { printf '%s\n' "$1" | socat - "UNIX-CONNECT:$MON" >/dev/null 2>&1 || true; }
for _ in $(seq 1 40); do [ -S "$MON" ] && [ -S "$SER" ] && break; sleep 0.5; done
mkfifo "$D/in"; socat "UNIX-CONNECT:$SER" - <"$D/in" >"$LOG" 2>/dev/null & exec 3>"$D/in"
send() { local s="$1" i; for ((i=0;i<${#s};i++)); do printf '%s' "${s:$i:1}" >&3; sleep 0.02; done; printf '\r' >&3; }
wait_for() { local i; for i in $(seq 1 "$2"); do grep -Eaiq "$1" "$LOG" && return 0; sleep 1; done; return 1; }
for t in 3 5 8; do sleep "$t"; mon "sendkey ret"; done
wait_for "login:" 240 || { echo "sin login"; exit 1; }
sleep 60
printf '\r' >&3; sleep 1; wait_for "login:" 10 || true
send nimbo; wait_for "(password|contraseña):" 10 && send live; sleep 3
M=ADR024MARK
send "echo ADR024MARK_I''NI; uname -r; echo '## getcap dumpcap:'; /usr/sbin/getcap /usr/bin/dumpcap; echo \"getcap_rc=\$?\"; echo '## nmap:'; sudo -n nmap --version | head -1; sudo -n nmap -sT -p 1-1024 127.0.0.1 | tail -3; echo '## tcpdump:'; sudo -n tcpdump --version 2>&1 | head -1; sudo -n timeout 5 tcpdump -i lo -c 2 2>&1 | tail -2; echo '## dumpcap (motor de captura de Wireshark):'; sudo -n dumpcap -D 2>&1 | head -5; dpkg -l wireshark | tail -1 | cut -c1-60; echo '## netcat john hydra sqlmap:'; for b in nc john hydra sqlmap; do command -v \$b; done; echo '## sockets tras usarlas:'; ss -tulpn; echo '## Tor Browser con el modo Tor apagado:'; nimbo-tor estado; nimbo-tor-browser; echo \"tor_browser_rc=\$?\"; echo ADR024MARK_F''IN"
wait_for "^ADR024MARK_FIN" 180 || echo "AVISO: no llegó el marcador final"
sleep 1; exec 3>&-; mon quit; sleep 2
sed -n "/^ADR024MARK_INI/,/^ADR024MARK_FIN/p" "$LOG" | tr -d '\r' | grep -av "echo ${M}" > "$OUT/resultado.txt"
cat "$OUT/resultado.txt"
