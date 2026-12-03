# Manual — Herramientas de auditoría y Tor Browser

**Para:** quien audita con un equipo nimbo, live o instalado. **Requisitos:** RNF-03, RNF-06.
**Diseño:** [ADR-024](../adr/ADR-024-herramientas-y-tor-browser.md).

nimbo trae un juego básico de herramientas de auditoría, **sin descargar nada**: vienen en la
ISO y funcionan sin internet. Están en el menú **Aplicaciones → Auditoría**. Wireshark abre su
ventana; las de terminal abren su ayuda.

> **Úsalas solo contra sistemas que tengas permiso escrito de auditar.**

| Herramienta | Para qué | Ejemplo |
|---|---|---|
| **Wireshark** | Ver el tráfico de red con interfaz gráfica | `sudo wireshark` |
| **tcpdump** | Capturar tráfico desde la terminal | `sudo tcpdump -i any -w captura.pcap` |
| **Nmap** | Descubrir equipos y servicios en una red | `nmap 192.168.1.0/24` |
| **Netcat** | Abrir conexiones a mano, probar un puerto | `nc -vz 192.168.1.10 22` |
| **John the Ripper** | Probar la fuerza de contraseñas (por CPU) | `/usr/sbin/john hashes.txt` |
| **Hydra** | Probar contraseñas contra servicios de red | `hydra -l usuario -P lista.txt ssh://192.168.1.10` |
| **sqlmap** | Buscar inyección SQL en una web | `sqlmap -u "http://objetivo/pagina?id=1"` |

## Bueno saber

- **nimbo arranca sin red.** Antes de escanear o capturar, enciéndela: `sudo nimbo-red on`
  ([red por cable](red-por-cable.md)) o el Wi-Fi ([Wi-Fi y Bluetooth](wifi-y-bluetooth.md)).
- **Capturar tráfico requiere `sudo`**, también en Wireshark: así lo deja Debian por defecto
  y nimbo no da ese permiso a usuarios normales.
- **Ninguna herramienta arranca sola ni deja puertos abiertos.** El hermetismo en reposo no
  cambia.
- **John va con la ruta completa** (`/usr/sbin/john`): Debian lo instala fuera del PATH del
  usuario, y en `v1.1.0` su entrada del menú responde «john: not found». Se corrige en la
  siguiente versión.
- **Sin `hashcat`:** pesaba cerca de 474 MiB y necesita GPU; `john` cubre las contraseñas por
  CPU.
- **Guarda lo que encuentres como evidencia** con `nimbo-audit capture`
  ([auditoría con evidencia](auditoria-con-evidencia.md)): le toma una huella y detecta si
  alguien lo cambia después.

## Tor Browser

Tor Browser (16.0.3) viene **dentro de la ISO**: se comprobaron su SHA-256 y la firma del Tor
Project al compilar, y no se actualiza solo. **Siempre sale por el modo Tor de nimbo**, nunca
por su cuenta, así que el cortafuegos del modo Tor y `nimbo-leakcheck` lo vigilan como al
resto.

```
sudo nimbo-red on        # o el Wi-Fi
sudo nimbo-tor on
nimbo-tor-browser        # o Aplicaciones → Internet → Tor Browser
sudo nimbo-leakcheck     # opcional: confirma que nada sale por fuera de Tor
# al terminar: cierra Tor Browser y después
sudo nimbo-tor off
```

- **Con el modo Tor apagado no abre:** el lanzador lo dice y explica cómo encenderlo.
- La primera vez tarda unos segundos (se prepara en tu carpeta personal) y pregunta una vez si
  pedir las páginas en inglés. También avisa de que la conexión no la gestiona él: es lo
  esperado, porque la gestiona nimbo.
- No tiene «Nuevo circuito» ni el mapa del circuito: los dos necesitan el puerto de control
  del Tor del sistema, que nimbo no abre.
- Para navegar **sin** Tor está el «Navegador seguro» ([navegación segura](navegacion-segura.md)).
