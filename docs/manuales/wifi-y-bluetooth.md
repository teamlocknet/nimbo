# Manual — Wi-Fi y Bluetooth a demanda

**Para:** quien usa nimbo en un portátil, live o instalado. **Requisitos:** RNF-01, RNF-06.
**Diseño:** [ADR-023](../adr/ADR-023-wifi-bluetooth-a-demanda.md).

El Wi-Fi y el Bluetooth **arrancan apagados, siempre**: la radio nace bloqueada y nimbo no
recuerda el estado del apagado anterior. En reposo el equipo no busca redes ni anuncia su
presencia. Los enciendes tú cuando los necesitas, y al reiniciar vuelven a quedar apagados.

| Quiero… | Cómo |
|---|---|
| Conectarme a un Wi-Fi | Clic derecho en el **icono de red** de la barra → **«Activar inalámbrica»**. Después, clic izquierdo en el icono y elige la red |
| Apagar el Wi-Fi | Clic derecho en el icono de red → desmarcar «Activar inalámbrica» |
| Usar Bluetooth (auriculares, ratón…) | Menú → Configuración → **«Gestor de conexiones Bluetooth»**: enciende el adaptador y empareja el dispositivo |
| Red por cable | No va por aquí: `sudo nimbo-red on` ([red por cable](red-por-cable.md)) |

## Bueno saber

- **Sin comprobación de conectividad:** al conectarte, nimbo no visita ninguna web para saber
  si hay internet.
- **MAC aleatoria** al buscar redes y en cada conexión, y sin enviar el nombre del equipo por
  DHCP: la red no puede reconocer el equipo de una vez para otra.
- **No se conecta solo** a ninguna red, ni siquiera a una que ya usaste.
- **Contraseña del Wi-Fi:** nimbo no trae llavero, así que se guarda como configuración del
  sistema (un fichero que solo lee root) o se vuelve a pedir.
- El **Bluetooth** solo se activa si el equipo tiene adaptador. Su programa no arranca solo al
  iniciar sesión: ocupa unos 50 MB de RAM y se abre cuando hace falta.
- **Firmware no libre:** para que funcionen las tarjetas Wi-Fi y Bluetooth más comunes, la ISO
  trae firmware de los fabricantes. Es la única excepción al principio «todo FOSS», decidida
  y escrita en ADR-023.

## Con los otros módulos

- **Modo Tor** y **red privada del equipo** funcionan igual sobre Wi-Fi que sobre cable:
  conéctate primero y después `sudo nimbo-tor on` o `sudo nimbo-net join`.
- Con Wi-Fi y cable a la vez, el último que conecta decide el DNS.
