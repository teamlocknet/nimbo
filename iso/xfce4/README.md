# iso/xfce4

Personalización y hardening del entorno de escritorio **Xfce4** para la ISO (Core OS).

**Dueño:** Juan José

---

## Estado: Paso 3A — escritorio mínimo (hecho) · escritorio usable (28-nov, en curso)

El escritorio Xfce4 **entra en la ISO por una lista de paquetes curada**, no por opciones
de `lb config`. La lista vive versionada en:

    iso/live-build/config/package-lists/desktop.list.chroot

**Por qué una lista y no un metapaquete:** el metapaquete `xfce4` (o `task-xfce-desktop`)
arrastra *goodies*, ofimática y multimedia que disparan la RAM y meten no-determinismo. Con
`--apt-recommends false` (ya en `auto/config`) los paquetes "Recomienda" no se cuelan, así
que declaramos **explícito y quirúrgico** solo lo imprescindible para una sesión de trabajo
de auditoría.

### Qué se incluye (y por qué cada pieza)

| Grupo | Paquetes | Razón |
|---|---|---|
| Núcleo Xfce | `xfce4-session xfwm4 xfce4-panel xfce4-settings xfdesktop4 thunar xfce4-terminal` | Sesión de escritorio imprescindible. |
| Bus de sesión | `dbus-x11` | Xfce necesita `dbus-launch`. |
| Servidor X | `xserver-xorg-core xserver-xorg-input-libinput xserver-xorg-video-fbdev xserver-xorg-video-vesa` | Con `recommends=false` los metapaquetes `xserver-xorg`/`*-video-all` **no** traen drivers (son "Recomienda"). `modesetting` (en `-core`, vía KMS) cubre la std-VGA de QEMU y el HW moderno; `fbdev`+`vesa` son el colchón para gama baja real. |
| Login manager | `lightdm lightdm-gtk-greeter` | El DM más ligero con autologin gestionado por `live-config`; arranca la sesión gráfica sola. El greeter es "Recomienda" → explícito. |
| Fuente base | `fonts-dejavu-core` | X necesita ≥1 fuente; mínima y determinista. |

### Qué se excluye deliberadamente

Metapaquetes `xfce4` / `task-xfce-desktop`, `xfce4-goodies`, plugins extra, gestor de red
GUI, **navegador** (llega por la Vía B / paso de navegación), salvapantallas y temas extra.
Con `recommends` global OFF las dependencias blandas ya no se cuelan; aun así evitamos los
metapaquetes por RAM y determinismo.

### Techo de RAM idle

Objetivo del Acta/RNF-04: **< 500 MB de RAM usada** con el escritorio arrancado y en reposo.
La medición es **host-side y honesta** (no se hornea nada de medición en la imagen): ver
`iso/live-build/measure-ram-in-qemu.sh` y el número obtenido en `iso/live-build/README.md`.

---

## Lo que NO está en este paso (anti-desborde)

La **personalización real** del escritorio (temas, paneles, ajustes por defecto, wallpaper)
y el **hardening** (políticas, sysctl, telemetría off) son el **Paso 3B** y el trabajo de
`security/hardening/`. Aquí solo se consigue que la ISO **arranque a un escritorio Xfce4
funcional** por debajo del techo de RAM.

---

## Escritorio usable (28-nov)

Al usar `v1.0.0` como un usuario más salieron cuatro cosas: la rueda de la barra no hacía nada
(lanzaba `xfce4-appfinder`, que no está instalado), el planeta y "Firefox ESR" abrían el mismo
navegador endurecido sin decirlo, el menú ofrecía un lector de correo que no existe y no había
con qué abrir un texto, un PDF o una imagen con doble clic.

| Qué | Dónde | Cómo |
|---|---|---|
| Editor, visor de PDF y de imágenes | `package-lists/desktop.list.chroot` | `mousepad`, `evince`, `ristretto` |
| Barra: navegador de nimbo y "Configuración" | `includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml` | la barra de Debian con dos lanzadores cambiados |
| Tecla Super abre el menú de aplicaciones | `…/xfce4-keyboard-shortcuts.xml` | los atajos de Debian, sin los del buscador y con `Super_L` |
| Sin icono "Sistema de archivos" | `…/xfce4-desktop.xml` | `show-filesystem=false` |
| Una sola entrada de navegador, "Navegador seguro" | `includes.chroot/usr/local/share/applications/firefox-esr.desktop` | sustituye por ID a la de Debian; no reclama imágenes |
| Fuera "Navegador web" y "Lector de correo" | `…/applications/xfce4-{web-browser,mail-reader}.desktop` | `NoDisplay=true` |

**Por qué `/etc/skel` y `/usr/local/share`:** no se modifica ningún conffile de Debian, así que
una actualización por USB nunca se queda esperando una pregunta de `dpkg`. La configuración de
Xfce solo se aplica a usuarios nuevos (el live y el que crea el instalador); quien ya tenga su
escritorio lo conserva. Test: `iso/live-build/tests/test-escritorio-usable.sh` (CI).

### Ofimática (28-nov)

LibreOffice Writer, Calc e Impress (`desktop.list.chroot`), con la integración GTK3, los menús en
español y el corrector ortográfico (`hunspell-es`). Sin el metapaquete, sin Base y sin Java.

**Sin fugas:** `includes.chroot/etc/libreoffice/registry/nimbo-hermetismo.xcd` bloquea las
imágenes enlazadas a internet al abrir un documento (`BlockUntrustedRefererLinks`, *web bugs*) y
lo deja fijado (`oor:finalized`). Comprobado en bookworm con `python3-uno`: sin la capa vale
`False` y se puede cambiar; con ella vale `True` y LibreOffice rechaza el cambio. El LibreOffice
de Debian no trae buscador de actualizaciones ni envío de fallos. Test:
`iso/live-build/tests/test-ofimatica.sh` (CI).
