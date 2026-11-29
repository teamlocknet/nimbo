"""Si la bienvenida se abre sola al iniciar sesión (casilla «Mostrar al iniciar»).

Se guarda por usuario en $XDG_CONFIG_HOME/nimbo/bienvenida.conf (o ~/.config). Sin fichero, o
con uno ilegible, se muestra: es el primer inicio de sesión.
"""
import os
import pathlib


def _ruta(env=None):
    env = os.environ if env is None else env
    base = env.get("XDG_CONFIG_HOME") or os.path.join(env.get("HOME", "~"), ".config")
    return pathlib.Path(base).expanduser() / "nimbo" / "bienvenida.conf"


def debe_mostrarse(env=None):
    try:
        texto = _ruta(env).read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError):
        return True
    return "mostrar=no" not in texto.split()


def guardar(mostrar, env=None):
    ruta = _ruta(env)
    ruta.parent.mkdir(parents=True, exist_ok=True)
    ruta.write_text("mostrar=%s\n" % ("si" if mostrar else "no"), encoding="utf-8")
