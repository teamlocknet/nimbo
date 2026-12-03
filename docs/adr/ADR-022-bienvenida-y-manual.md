# ADR-022 — Recorrido de bienvenida como manual de usuario (`nimbo-bienvenida`)

**Estado:** Aceptado (2-dic: Juan José recorrió las 10 páginas en la ISO de #135 y va en `v1.1.0`; propuesto el 28-nov) · **Dueño:** Juan José ·
**Origen:** uso de la ISO como un usuario más tras el simulacro del 25-nov

## Contexto

- Los requisitos piden un **manual de usuario**. Hoy son guías en `docs/manuales/`, que no
  viajan en la ISO: quien instala nimbo no las ve.
- El profesor pidió en el simulacro mostrar **la ISO**, no solo las herramientas, y con menos
  tecnicismo. Juan José propuso un recorrido como el de Fedora la primera vez que se entra.
- Restricciones: sin red (RNF-01), RAM en reposo < 500 MB (RNF-04), solo bookworm `main`, nada
  que arranque solo como servicio, `--help` sin pantalla (hook 0185, ADR-020).

## Opciones

| Opción | A favor | En contra |
|---|---|---|
| A. Páginas HTML locales abiertas en el navegador | Sin dependencias nuevas | Se ve como una web, no como parte del sistema; el navegador endurecido puede limitar `file://` |
| **B. Ventana propia en GTK 3** (`python3-gi`) | Se ve como el sistema, igual que Fedora; el texto vive en el paquete | Dos dependencias nuevas de Debian (`python3-gi`, `gir1.2-gtk-3.0`) |
| C. `gnome-tour` | Es el de Fedora | GNOME/libadwaita, no está en bookworm, arrastra media sesión de GNOME |

## Decisión

**B** (Juan José, 28-nov). Módulo nuevo `packages/nimbo-bienvenida/` (Python, `.deb`), en la
lista de módulos de la ISO (ADR-020):

- **Ocho páginas** en lenguaje sencillo: qué es nimbo, disco cifrado, red a demanda, navegación
  segura y Tor, auditoría con evidencia, red privada del equipo, actualización sin internet y
  "todo listo". Primero el para qué; la orden, después, en una caja que se puede copiar.
- **Solo la primera vez**, como en Fedora: `/etc/xdg/autostart/` lanza `nimbo-bienvenida
  --inicio`, que la marca como vista en `~/.config/nimbo/bienvenida.conf`. La casilla «Mostrar
  al iniciar sesión» la vuelve a activar. En el live sale en cada arranque (el usuario es nuevo).
- **Menú:** Sistema → «Bienvenida y manual».
- **Sin red y sin inventar:** un test rechaza cualquier importación de red y cualquier orden que
  la ISO no traiga (p. ej. `nimbo-tpm-setup`).

## Cómo se verifica

| Qué | Prueba | Pasa si |
|---|---|---|
| Lógica | 23 tests sin pantalla (rojo primero), en CI con el Python de bookworm | Todos en verde |
| La ventana | Captura en bookworm con pantalla virtual; después, con los ojos en la ISO instalada | Se lee, avanza y cierra |
| Receta | `test-modulos-en-receta.sh`, hook 0185 (`--help` en el chroot) | OK |
| RAM y hermetismo | `measure-ram-in-qemu.sh`, `verify-hermetismo-in-qemu.sh` | < 500 MB; 0 sospechosos, 0 listeners |

## Verificado (2-dic, `v1.1.0`)

- Lógica: 27 tests en verde en CI tras #135 (que añadió las páginas de Wi-Fi y herramientas).
- La ventana: Juan José recorrió las 10 páginas en la ISO de CI de #135 («todo está bien, perfecto»).
- Receta y hook 0185: la ISO de `v1.1.0` compila con MATCH ×2.
- RAM y hermetismo de `v1.1.0` (con la bienvenida abierta): 461 / 473 / 475 MiB; 0 paquetes y 0
  puertos ([evidencia](../../repro/evidencia/2026-12-02-qemu-instalado-a1518f1.md)).

## Consecuencias

- **Gana:** el manual va dentro del sistema y se ve al primer inicio; sirve para la sustentación
  y para el Design Partner (RNF-06).
- **Paga:** dos dependencias de Debian y ~30 MiB de RAM **mientras la ventana está abierta** (se
  cierra y no queda nada en reposo). El texto hay que mantenerlo a la par de los módulos; el test
  de órdenes avisa si una desaparece.
- **Pendiente:** el icono es el genérico del tema; un logo propio llega con el nombre real (D1).
  Cuando entren el Wi-Fi y el Bluetooth (ADR-023), la página de red se actualiza (hecho en #135:
  página propia de Wi-Fi y Bluetooth).

## Fecha

2026-11-28
