"""Ventana del recorrido, al estilo del de Fedora: una página por tema, puntos de avance y
botones Anterior / Siguiente. GTK 3 (python3-gi); sin red.
"""
import gi

gi.require_version("Gtk", "3.0")
from gi.repository import Gtk  # noqa: E402

from nimbo_bienvenida import contenido, estado  # noqa: E402

CSS = b"""
.nimbo-titulo { font-size: 22pt; font-weight: bold; }
.nimbo-texto { font-size: 12pt; }
.nimbo-ordenes { font-family: monospace; font-size: 11pt; padding: 10px 14px;
                 border-radius: 6px; background-color: alpha(currentColor, 0.08); }
.nimbo-punto { font-size: 14pt; color: alpha(currentColor, 0.3); }
.nimbo-punto-activo { color: @theme_selected_bg_color; }
"""


def _pagina(p):
    caja = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=18,
                   margin_top=36, margin_bottom=12, margin_start=64, margin_end=64)
    icono = Gtk.Image.new_from_icon_name(p.icono, Gtk.IconSize.DIALOG)
    icono.set_pixel_size(96)
    caja.pack_start(icono, False, False, 0)

    titulo = Gtk.Label(label=p.titulo, wrap=True, justify=Gtk.Justification.CENTER)
    titulo.get_style_context().add_class("nimbo-titulo")
    caja.pack_start(titulo, False, False, 0)

    texto = Gtk.Label(label=p.texto, wrap=True, justify=Gtk.Justification.CENTER, max_width_chars=60)
    texto.get_style_context().add_class("nimbo-texto")
    caja.pack_start(texto, False, False, 0)

    if p.ordenes:
        ordenes = Gtk.Label(label="\n".join(p.ordenes), selectable=True, xalign=0)
        ordenes.get_style_context().add_class("nimbo-ordenes")
        ordenes.set_halign(Gtk.Align.CENTER)
        caja.pack_start(ordenes, False, False, 0)
    return caja


class Ventana(Gtk.Window):
    def __init__(self):
        super().__init__(title="Bienvenida a nimbo")
        self.set_default_size(780, 600)
        self.set_position(Gtk.WindowPosition.CENTER)
        self.set_icon_name("security-high")

        self.pila = Gtk.Stack(transition_type=Gtk.StackTransitionType.SLIDE_LEFT_RIGHT)
        for p in contenido.PAGINAS:
            self.pila.add_named(_pagina(p), p.id)

        self.anterior = Gtk.Button(label="Anterior")
        self.siguiente = Gtk.Button(label="Siguiente")
        self.siguiente.get_style_context().add_class("suggested-action")
        self.anterior.connect("clicked", lambda _b: self._ir(self.actual - 1))
        self.siguiente.connect("clicked", self._siguiente)

        self.puntos = Gtk.Box(spacing=6, halign=Gtk.Align.CENTER, hexpand=True)
        self.etiquetas = []
        for _ in contenido.PAGINAS:
            e = Gtk.Label(label="●")
            e.get_style_context().add_class("nimbo-punto")
            self.puntos.pack_start(e, False, False, 0)
            self.etiquetas.append(e)

        self.mostrar = Gtk.CheckButton(label="Mostrar al iniciar sesión", active=estado.debe_mostrarse())
        self.mostrar.connect("toggled", lambda b: estado.guardar(b.get_active()))

        abajo = Gtk.Box(spacing=12, margin_start=24, margin_end=24, margin_bottom=20)
        abajo.pack_start(self.anterior, False, False, 0)
        abajo.pack_start(self.puntos, True, True, 0)
        abajo.pack_end(self.siguiente, False, False, 0)

        arriba = Gtk.Box(margin_top=12, margin_end=24)
        arriba.pack_end(self.mostrar, False, False, 0)

        todo = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        todo.pack_start(arriba, False, False, 0)
        todo.pack_start(self.pila, True, True, 0)
        todo.pack_end(abajo, False, False, 0)
        self.add(todo)

        self.actual = 0
        self._ir(0)

    def _ir(self, i):
        self.actual = max(0, min(i, len(contenido.PAGINAS) - 1))
        self.pila.set_visible_child_name(contenido.PAGINAS[self.actual].id)
        self.anterior.set_sensitive(self.actual > 0)
        ultima = self.actual == len(contenido.PAGINAS) - 1
        self.siguiente.set_label("Empezar a usar nimbo" if ultima else "Siguiente")
        for n, e in enumerate(self.etiquetas):
            ctx = e.get_style_context()
            (ctx.add_class if n == self.actual else ctx.remove_class)("nimbo-punto-activo")

    def _siguiente(self, _b):
        if self.actual == len(contenido.PAGINAS) - 1:
            self.close()
        else:
            self._ir(self.actual + 1)


def ejecutar():
    proveedor = Gtk.CssProvider()
    proveedor.load_from_data(CSS)
    from gi.repository import Gdk
    Gtk.StyleContext.add_provider_for_screen(
        Gdk.Screen.get_default(), proveedor, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
    v = Ventana()
    v.connect("destroy", Gtk.main_quit)
    v.show_all()
    Gtk.main()
    return 0
