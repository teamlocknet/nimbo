"""nimbo-bienvenida: recorrido de bienvenida y manual de usuario (ADR-022).

Se prueba sin pantalla: el contenido, cuándo se muestra, la línea de órdenes y que nada del
módulo use la red. La ventana GTK se verifica con los ojos en la ISO.
"""
import ast
import builtins
import pathlib
import re

import pytest

from nimbo_bienvenida import cli, contenido, estado

# El código se busca desde el módulo importado y el paquete subiendo hasta debian/control:
# al construir el .deb, pybuild copia los tests a .pybuild/<python>/build, sin src/, config/
# ni debian/ al lado (build-iso del 28-nov falló así, y el test de red pasaba en vacío).
SRC = pathlib.Path(cli.__file__).resolve().parent
RAIZ = next(d for d in pathlib.Path(__file__).resolve().parents if (d / "debian" / "control").is_file())

# Órdenes que la ISO trae de verdad. El texto no puede enseñar otras.
ORDENES_DE_LA_ISO = {
    "nimbo-red", "nimbo-tor", "nimbo-navegar-tor", "nimbo-leakcheck",
    "nimbo-audit", "nimbo-net", "nimbo-update-offline", "nimbo-bienvenida",
    # ADR-024: Tor Browser y herramientas de auditoría.
    "nimbo-tor-browser", "nmap", "tcpdump", "wireshark",
}

# ADR-024: lo que trae el menú «Auditoría». El manual las nombra todas.
HERRAMIENTAS = ("Wireshark", "Nmap", "tcpdump", "Netcat", "John", "Hydra", "sqlmap")


# --- contenido ----------------------------------------------------------------------------

def test_recorrido_empieza_en_bienvenida_y_acaba_en_listo():
    p = contenido.PAGINAS
    assert len(p) >= 7
    assert p[0].id == "bienvenida"
    assert p[-1].id == "listo"


def test_cada_pagina_tiene_titulo_texto_e_icono():
    for p in contenido.PAGINAS:
        assert p.titulo.strip(), p.id
        assert len(p.texto.strip()) > 40, p.id
        assert p.icono.strip(), p.id


def test_ids_unicos():
    ids = [p.id for p in contenido.PAGINAS]
    assert len(ids) == len(set(ids))


@pytest.mark.parametrize("modulo", ["nimbo-red", "nimbo-tor", "nimbo-audit", "nimbo-net", "nimbo-update-offline"])
def test_cada_modulo_tiene_su_pagina(modulo):
    assert any(modulo in " ".join(p.ordenes) for p in contenido.PAGINAS), modulo


def test_solo_ensena_ordenes_que_trae_la_iso():
    for p in contenido.PAGINAS:
        for o in p.ordenes:
            nombre = re.sub(r"^sudo ", "", o).split()[0]
            assert nombre in ORDENES_DE_LA_ISO, (p.id, o)


def _pagina(id_):
    return next(p for p in contenido.PAGINAS if p.id == id_)


def test_wifi_y_bluetooth_tienen_su_pagina():
    # ADR-023: las radios arrancan apagadas; el manual dice cómo encenderlas.
    p = _pagina("wifi")
    assert "Wi-Fi" in p.texto and "Bluetooth" in p.texto
    assert "apagad" in p.texto


def test_navegacion_explica_tor_browser():
    # ADR-024: solo abre con el modo Tor encendido.
    p = _pagina("navegacion")
    assert "Tor Browser" in p.texto
    assert "nimbo-tor-browser" in p.ordenes
    assert p.ordenes.index("sudo nimbo-tor on") < p.ordenes.index("nimbo-tor-browser")


def test_herramientas_tienen_su_pagina():
    p = _pagina("herramientas")
    assert "Auditoría" in p.texto
    for h in HERRAMIENTAS:
        assert h in p.texto, h
    # nimbo arranca sin red: primero se enciende.
    assert p.ordenes[0] == "sudo nimbo-red on"


def test_listo_dice_donde_cambiar_el_fondo():
    assert "Configuración → Escritorio" in _pagina("listo").texto


def test_no_menciona_nimbo_tpm_setup():
    # No va dentro de la ISO; el del tag v1.0.0 es vulnerable (#112).
    for p in contenido.PAGINAS:
        assert "nimbo-tpm-setup" not in p.texto + " ".join(p.ordenes), p.id


# --- cuándo se muestra ----------------------------------------------------------------------

def test_primer_inicio_se_muestra(tmp_path):
    assert estado.debe_mostrarse({"XDG_CONFIG_HOME": str(tmp_path)})


def test_desmarcar_no_vuelve_a_mostrarse(tmp_path):
    env = {"XDG_CONFIG_HOME": str(tmp_path)}
    estado.guardar(False, env)
    assert not estado.debe_mostrarse(env)
    assert (tmp_path / "nimbo" / "bienvenida.conf").is_file()


def test_volver_a_marcar(tmp_path):
    env = {"XDG_CONFIG_HOME": str(tmp_path)}
    estado.guardar(False, env)
    estado.guardar(True, env)
    assert estado.debe_mostrarse(env)


def test_fichero_ilegible_se_muestra(tmp_path):
    env = {"XDG_CONFIG_HOME": str(tmp_path)}
    (tmp_path / "nimbo").mkdir()
    (tmp_path / "nimbo" / "bienvenida.conf").write_bytes(b"\xff\xfe basura")
    assert estado.debe_mostrarse(env)


def test_sin_xdg_usa_home_config(tmp_path):
    env = {"HOME": str(tmp_path)}
    estado.guardar(False, env)
    assert (tmp_path / ".config" / "nimbo" / "bienvenida.conf").is_file()


# --- línea de órdenes -----------------------------------------------------------------------

@pytest.fixture
def sin_gtk(monkeypatch):
    """Falla si alguien importa gi: --help y --inicio (ya visto) no deben tocar GTK."""
    real = builtins.__import__

    def importar(nombre, *a, **k):
        if nombre == "gi" or nombre.startswith("gi."):
            raise AssertionError("importó gi")
        return real(nombre, *a, **k)

    monkeypatch.setattr(builtins, "__import__", importar)


def test_help_sin_pantalla(sin_gtk, capsys):
    # El hook 0185 exige `--help` en el chroot, donde no hay pantalla.
    with pytest.raises(SystemExit) as e:
        cli.main(["--help"])
    assert e.value.code == 0
    assert "bienvenida" in capsys.readouterr().out.lower()


def test_inicio_ya_visto_sale_sin_abrir_ventana(sin_gtk, tmp_path, monkeypatch):
    monkeypatch.setenv("XDG_CONFIG_HOME", str(tmp_path))
    estado.guardar(False, {"XDG_CONFIG_HOME": str(tmp_path)})
    assert cli.main(["--inicio"]) == 0


def test_inicio_solo_la_primera_vez(monkeypatch, tmp_path):
    # Como el recorrido de Fedora: al abrirse sola queda marcada como vista; la casilla
    # «Mostrar al iniciar sesión» es para quien quiera seguir viéndola.
    monkeypatch.setenv("XDG_CONFIG_HOME", str(tmp_path))
    abiertas = []
    monkeypatch.setattr(cli, "abrir_ventana", lambda: abiertas.append(1) or 0)
    cli.main(["--inicio"])
    cli.main(["--inicio"])
    assert abiertas == [1]
    assert not estado.debe_mostrarse({"XDG_CONFIG_HOME": str(tmp_path)})


def test_desde_el_menu_no_cambia_la_casilla(monkeypatch, tmp_path):
    monkeypatch.setenv("XDG_CONFIG_HOME", str(tmp_path))
    monkeypatch.setattr(cli, "abrir_ventana", lambda: 0)
    cli.main([])
    assert estado.debe_mostrarse({"XDG_CONFIG_HOME": str(tmp_path)})


def test_abre_la_ventana(monkeypatch, tmp_path):
    monkeypatch.setenv("XDG_CONFIG_HOME", str(tmp_path))
    abiertas = []
    monkeypatch.setattr(cli, "abrir_ventana", lambda: abiertas.append(1) or 0)
    assert cli.main(["--inicio"]) == 0
    assert cli.main([]) == 0
    assert abiertas == [1, 1]


# --- hermetismo -----------------------------------------------------------------------------

def test_ningun_modulo_usa_la_red():
    prohibidos = {"socket", "urllib", "http", "requests", "ftplib", "smtplib", "ssl"}
    ficheros = sorted(SRC.glob("*.py"))
    assert {f.name for f in ficheros} >= {"cli.py", "contenido.py", "estado.py", "ventana.py"}
    for f in ficheros:
        for nodo in ast.walk(ast.parse(f.read_text(encoding="utf-8"))):
            if isinstance(nodo, ast.Import):
                nombres = [a.name for a in nodo.names]
            elif isinstance(nodo, ast.ImportFrom):
                nombres = [nodo.module or ""]
            else:
                continue
            for n in nombres:
                assert n.split(".")[0] not in prohibidos, (f.name, n)


# --- empaquetado ----------------------------------------------------------------------------

def _desktop(nombre):
    return (RAIZ / "config" / nombre).read_text(encoding="utf-8")


def test_entrada_de_menu_y_autoarranque():
    menu = _desktop("nimbo-bienvenida.desktop")
    auto = _desktop("nimbo-bienvenida-inicio.desktop")
    assert re.search(r"^Exec=nimbo-bienvenida$", menu, re.M)
    assert re.search(r"^Exec=nimbo-bienvenida --inicio$", auto, re.M)
    assert "NoDisplay=true" in auto
    instalar = (RAIZ / "debian" / "install").read_text(encoding="utf-8")
    assert "config/nimbo-bienvenida.desktop usr/share/applications/" in instalar
    assert "config/nimbo-bienvenida-inicio.desktop etc/xdg/autostart/" in instalar


def test_depende_de_gtk():
    control = (RAIZ / "debian" / "control").read_text(encoding="utf-8")
    assert "python3-gi" in control and "gir1.2-gtk-3.0" in control
