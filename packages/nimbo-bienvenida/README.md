# nimbo-bienvenida

Recorrido de bienvenida y manual de usuario de nimbo ([ADR-022](../../docs/adr/ADR-022-bienvenida-y-manual.md)).

Al iniciar sesión por primera vez se abre una ventana de varias páginas, al estilo del
recorrido de Fedora, que explica en lenguaje sencillo para qué sirve nimbo y cómo usar cada
módulo: disco cifrado, red a demanda, Wi-Fi y Bluetooth, navegación segura y Tor Browser,
herramientas de auditoría, auditoría con evidencia, red privada del equipo y actualización sin
internet. Cada página enseña sus órdenes en una caja
que se puede copiar.

```
nimbo-bienvenida            # abre el recorrido (menú: Sistema → Bienvenida y manual)
nimbo-bienvenida --inicio   # lo que lanza el inicio de sesión: solo la primera vez
```

- **Solo la primera vez:** al abrirse sola queda marcada como vista
  (`~/.config/nimbo/bienvenida.conf`). La casilla «Mostrar al iniciar sesión» la vuelve a activar.
- **Sin red:** ningún módulo importa `socket`, `urllib`, `http` ni `ssl` (lo comprueba un test).
- **Solo órdenes que la ISO trae:** un test rechaza cualquier otra (p. ej. `nimbo-tpm-setup`,
  que no va en la ISO).
- GTK 3 (`python3-gi`, `gir1.2-gtk-3.0`) se importa solo al abrir la ventana: `--help` funciona
  sin pantalla, como exige el hook 0185.

Tests (sin pantalla): `CONTAINER_ENGINE=docker ./ci/test-modulo-en-bookworm.sh packages/nimbo-bienvenida`.
