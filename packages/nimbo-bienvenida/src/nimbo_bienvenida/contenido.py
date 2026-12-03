"""Páginas del recorrido de bienvenida: el manual de usuario de nimbo en lenguaje sencillo.

Primero el para qué; la orden, después. Solo se enseñan órdenes que la ISO trae de verdad
(lo comprueba tests/test_bienvenida.py).
"""
from dataclasses import dataclass, field


@dataclass(frozen=True)
class Pagina:
    id: str
    titulo: str
    texto: str
    icono: str                          # nombre del tema de iconos (Adwaita)
    ordenes: tuple = field(default=())  # se muestran en una caja que se puede copiar


PAGINAS = (
    Pagina(
        id="bienvenida",
        titulo="Te damos la bienvenida a nimbo",
        icono="security-high",
        texto=(
            "nimbo es un sistema para equipos que auditan la seguridad de otras empresas. "
            "No envía nada a internet por su cuenta, protege los datos si te roban el equipo y "
            "te deja demostrar que nadie tocó las pruebas.\n\n"
            "Este recorrido es el manual de uso y tarda dos minutos. Puedes volver a abrirlo "
            "cuando quieras desde Aplicaciones → Sistema → Bienvenida y manual."
        ),
    ),
    Pagina(
        id="disco",
        titulo="Tu disco está cifrado",
        icono="drive-harddisk",
        texto=(
            "Si instalaste con la opción recomendada, todo lo que guardas está cifrado. Sin tu "
            "contraseña, quien se lleve el equipo o saque el disco solo ve datos ilegibles.\n\n"
            "Guárdala bien: no hay forma de recuperarla. Por eso te la pide cada vez que "
            "enciendes el equipo."
        ),
    ),
    Pagina(
        id="red",
        titulo="Sin conexión hasta que tú lo pidas",
        icono="network-wired",
        texto=(
            "nimbo arranca sin red: así nada sale del equipo sin que lo sepas. Cuando necesites "
            "conexión por cable, enciéndela; al terminar, apágala. Al reiniciar, el equipo vuelve "
            "a quedar sin red."
        ),
        ordenes=("sudo nimbo-red on", "sudo nimbo-red off"),
    ),
    Pagina(
        id="wifi",
        titulo="Wi-Fi y Bluetooth, también a demanda",
        icono="network-wireless",
        texto=(
            "El Wi-Fi y el Bluetooth arrancan apagados, siempre: al reiniciar, vuelven a quedar "
            "apagados.\n\n"
            "Para el Wi-Fi, haz clic derecho en el icono de red de la barra, elige «Activar "
            "inalámbrica» y después tu red. Para el Bluetooth, abre «Gestor de conexiones "
            "Bluetooth» en Configuración."
        ),
    ),
    Pagina(
        id="navegacion",
        titulo="Navegar seguro",
        icono="web-browser",
        texto=(
            "«Navegador seguro», en la barra, es Firefox sin telemetría y con las protecciones "
            "de nimbo.\n\n"
            "Si no quieres que el sitio sepa desde dónde navegas, enciende el modo Tor y abre "
            "Tor Browser (en el menú, o con la orden de abajo): la conexión pasa por tres "
            "intermediarios. Solo abre con el modo Tor encendido, y si algo intenta salir por "
            "fuera de Tor, nimbo lo bloquea y te avisa. Cierra Tor Browser antes de apagar el "
            "modo."
        ),
        ordenes=("sudo nimbo-tor on", "nimbo-tor-browser", "sudo nimbo-leakcheck", "sudo nimbo-tor off"),
    ),
    Pagina(
        id="herramientas",
        titulo="Herramientas de auditoría",
        icono="utilities-terminal",
        texto=(
            "En el menú, el apartado «Auditoría» reúne las herramientas: Wireshark y tcpdump "
            "para ver el tráfico, Nmap para descubrir equipos y servicios, Netcat para "
            "conexiones a mano, John y Hydra para probar contraseñas y sqlmap para inyección "
            "SQL. Úsalas solo contra sistemas que tengas permiso de auditar.\n\n"
            "Recuerda que nimbo arranca sin red: enciéndela antes. Para capturar tráfico hace "
            "falta sudo."
        ),
        ordenes=("sudo nimbo-red on", "nmap 192.168.1.0/24", "sudo tcpdump -i any", "sudo wireshark"),
    ),
    Pagina(
        id="auditoria",
        titulo="Pruebas que nadie puede tocar sin que se note",
        icono="document-properties",
        texto=(
            "Cada auditoría es un caso. Al guardar una prueba en él, nimbo le toma una huella "
            "(SHA-256) y anota la hora. Si después alguien cambia aunque sea una letra, la "
            "verificación lo detecta y dice qué archivo cambió. Al final, el informe sale del "
            "propio caso."
        ),
        ordenes=(
            "nimbo-audit init cliente",
            "nimbo-audit capture archivo --dir cliente",
            "nimbo-audit verify cliente",
            "nimbo-audit report --dir cliente",
        ),
    ),
    Pagina(
        id="equipo",
        titulo="Red privada del equipo",
        icono="network-workgroup",
        texto=(
            "Dos equipos nimbo se pueden unir con un túnel cifrado directo, sin pasar por "
            "servidores de nadie, para compartir pruebas.\n\n"
            "Antes, cada equipo genera su clave y prepara su perfil, como explica la guía de "
            "la red privada. Después, con la red encendida, únete y sal cuando termines."
        ),
        ordenes=("sudo nimbo-net join", "nimbo-net status", "sudo nimbo-net leave"),
    ),
    Pagina(
        id="actualizar",
        titulo="Actualizar sin internet",
        icono="software-update-available",
        texto=(
            "Las actualizaciones de nimbo llegan en una memoria USB, firmadas por el equipo de "
            "nimbo. Antes de instalar nada, nimbo comprueba la firma: si alguien cambió un solo "
            "paquete, la rechaza y no entra."
        ),
        ordenes=(
            "nimbo-update-offline verificar /media/usb/lote",
            "sudo nimbo-update-offline instalar /media/usb/lote",
        ),
    ),
    Pagina(
        id="listo",
        titulo="Todo listo",
        icono="emblem-ok",
        texto=(
            "La tecla Super (la del logo) abre el menú de aplicaciones. Para documentos, hojas "
            "de cálculo y presentaciones tienes LibreOffice; los textos, PDF e imágenes se abren "
            "con doble clic. El fondo se cambia en Configuración → Escritorio.\n\n"
            "Este recorrido es el manual: vuelve a él desde Aplicaciones → Sistema → Bienvenida "
            "y manual."
        ),
    ),
)
