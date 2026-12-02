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

La laptop y los dispositivos deben estar conectados a la misma red Wi-Fi. El servidor muestra la dirección local de la laptop, por ejemplo http://192.168.1.15:8787. No uses localhost desde el teléfono o Roku.

El archivo SEBAS-PLAY-ACCESS-TOKEN.txt contiene el token privado que se introduce en el panel administrador de SEBAS PLAY. No lo compartas.

## Android y Roku

Android conserva su conexión privada mediante el token de administrador. Roku 31 puede conectarse directamente a la laptop sin Android ni Supabase: abre `http://IP-DE-LA-LAPTOP:8787` desde un dispositivo de la red local, copia el código Roku de seis dígitos que aparece en la página y escríbelo en la aplicación Roku. El código es de un solo uso, vence en 10 minutos y entrega una credencial de solo lectura para el catálogo; no permite subir archivos ni administrar la biblioteca. El token Roku se deriva de la clave de firma del servidor y permanece estable después de reiniciar el servidor. Si se vuelve a instalar/configurar el servidor con una clave de firma distinta, vincula Roku de nuevo.

Android y Roku siguen usando sus aplicaciones independientes y el catálogo compartido de Supabase. En el panel administrador se importa el catálogo local, se revisan las fichas y se publican las películas/episodios autorizados. No se suben los videos a Supabase Storage.

Android usa el reproductor nativo VLC y el servidor indexa MP4, M4V, MOV, WebM, MKV, AVI, MPEG/MPG, TS/M2TS, 3GP, FLV y WMV. El catálogo recorre también las subcarpetas sin mover ni reorganizar archivos. El escáner identifica episodios por patrones como S02E03, Season 2 Episode 3, T2E3 y 1x03, y detecta el año de una película cuando aparece en el nombre. El panel separa los episodios para evitar importarlos accidentalmente como películas. La API del servidor también agrupa automáticamente la biblioteca detectada por serie, temporada y episodio y entrega conteos de películas, series, temporadas y episodios. La publicación en el catálogo compartido de Supabase todavía requiere completar una integración con las tablas y permisos existentes. Roku organiza los episodios por serie y temporada. Si FFmpeg está instalado y disponible en PATH (o se define SEBAS_FFMPEG_PATH), el servidor ofrece enlaces firmados de conversión en tiempo real a MP4 H.264/AAC para archivos no MP4. La conversión está limitada a dos transmisiones simultáneas por defecto y puede exigir bastante CPU; si FFmpeg no está disponible, Roku conserva la reproducción directa de MP4.

## Acceso desde fuera de casa

La primera instalación configura la red local. Para reproducir desde fuera de casa se necesita un hostname HTTPS estable y un túnel/proxy (por ejemplo, Cloudflare Tunnel). Ese servicio externo requiere una cuenta y autorización del usuario; no se activa sin esas credenciales. No abras el puerto 8787 directamente a Internet.

## Seguridad y mantenimiento

- Las claves privadas permanecen en server-config.bat y SEBAS-PLAY-ACCESS-TOKEN.txt, dentro de la laptop.
- No publiques esos archivos ni los copies a Android, Roku, Supabase o GitHub.
- La laptop debe permanecer encendida y sin suspensión mientras transmite.
- El instalador no modifica ni reemplaza las aplicaciones Android/Roku.
- Para iniciar manualmente, usa start-server.bat.
- Para detener el servidor, cierra la ventana minimizada SEBAS PLAY Media Server o reinicia Windows.

Aloja únicamente contenido propio, de dominio público o con autorización/licencia para distribuirlo.
