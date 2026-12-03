# SEBAS PLAY — servidor multimedia para Windows 10

Instalador de un clic para Windows 10 de 32 o 64 bits. No requiere instalar Node.js manualmente ni reinstalar Windows.

## Instalación sencilla

1. Descarga y extrae el paquete completo.
2. Haz doble clic en INSTALAR-SEBAS-PLAY.bat.
3. El asistente descarga el motor Node.js oficial de 32 bits y verifica su SHA-256.
4. Cuando aparezca la ventana de carpetas, elige la carpeta principal donde guardas tus películas y series. También se revisan sus subcarpetas.
5. Acepta la regla del Firewall para redes privadas si Windows la solicita.

El servidor se inicia, abre la página de estado y queda configurado para arrancar cuando inicies sesión en Windows.

## Conexión en casa

La laptop y los dispositivos deben estar conectados a la misma red Wi-Fi. El servidor muestra la dirección local de la laptop, por ejemplo http://192.168.1.5:8787. No uses localhost desde el teléfono o Roku.

El archivo SEBAS-PLAY-ACCESS-TOKEN.txt contiene el token privado del servidor. No lo compartas.

## Roku: conexión directa con la laptop

La versión de Roku con conexión directa se conecta a `/api/catalog` en el servidor Windows y reproduce los enlaces firmados que devuelve el servidor. Ya no depende del catálogo de Supabase para mostrar los archivos locales.

1. Mantén la laptop encendida y el servidor activo.
2. Conecta Roku y laptop a la misma red Wi-Fi.
3. En SEBAS PLAY Roku, elige **Conectar / configurar** e introduce el token privado guardado en SEBAS-PLAY-ACCESS-TOKEN.txt.
4. La dirección inicial es http://192.168.1.5:8787. Puedes cambiarla desde **Cambiar dirección de laptop**.
5. Roku guarda la dirección y el token en su almacenamiento privado local.

El token se introduce directamente en Roku; no lo envíes por chat ni lo publiques. Si el servidor devuelve un error de autorización, vuelve a introducir el token desde la aplicación.

## Android

Android conserva su botón **Mi laptop** y su conexión actual. Los cambios de Roku no requieren mover ni ocultar ese botón.

## Formatos y reproducción

Formatos de archivo del servidor: MP4, M4V, MOV y WebM. El servidor transmite los archivos originales y admite solicitudes HTTP Range para avance y retroceso. No hay transcodificación: la reproducción depende de los códecs que admita el modelo de Roku.

## Acceso desde fuera de casa

La primera instalación configura la red local. Para reproducir desde fuera de casa se necesita un hostname HTTPS estable y un túnel/proxy (por ejemplo, Cloudflare Tunnel). Ese servicio externo requiere una cuenta y autorización del usuario; no se activa sin esas credenciales. No abras el puerto 8787 directamente a Internet.

## Seguridad y mantenimiento

- Las claves privadas permanecen en server-config.bat y SEBAS-PLAY-ACCESS-TOKEN.txt, dentro de la laptop.
- No publiques esos archivos ni los copies a GitHub.
- La laptop debe permanecer encendida y sin suspensión mientras transmite.
- El instalador no modifica ni reemplaza las aplicaciones Android/Roku.
- Para iniciar manualmente, usa start-server.bat.
- Para detener el servidor, cierra la ventana minimizada SEBAS PLAY Media Server o reinicia Windows.

Aloja únicamente contenido propio, de dominio público o con autorización/licencia para distribuirlo.
