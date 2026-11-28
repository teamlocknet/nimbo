"""nimbo-bienvenida: abre el recorrido de bienvenida (el manual de usuario de nimbo).

Con --inicio (autoarranque de la sesión) solo se abre la primera vez, como en Fedora.

GTK se importa solo al abrir la ventana: `--help` funciona sin pantalla (hook 0185) y
`--inicio` sale sin cargar nada si el usuario desmarcó «Mostrar al iniciar».
"""
import argparse

from nimbo_bienvenida import estado


def abrir_ventana():
    from nimbo_bienvenida import ventana
    return ventana.ejecutar()


def main(argv=None):
    p = argparse.ArgumentParser(
        prog="nimbo-bienvenida",
        description="Recorrido de bienvenida y manual de usuario de nimbo. Sin red.",
    )
    p.add_argument("--inicio", action="store_true",
                   help="modo de inicio de sesión: no abre nada si se desmarcó «Mostrar al iniciar»")
    args = p.parse_args(argv)
    if args.inicio:
        if not estado.debe_mostrarse():
            return 0
        # Como el recorrido de Fedora: solo la primera vez. La casilla de la ventana sirve
        # para volver a pedirlo.
        estado.guardar(False)
    return abrir_ventana()
