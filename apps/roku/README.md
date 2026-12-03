# SEBAS PLAY v30 para Roku — conexión directa a laptop

Canal Roku SceneGraph independiente del APK Android. Esta rama prueba una ruta de catálogo local sin Supabase: Roku consulta directamente el servidor multimedia de Windows dentro de la misma red.

## Conexión

- Dirección predeterminada de la laptop: `http://192.168.1.5:8787`.
- La dirección puede cambiarse desde **Cambiar dirección de laptop**.
- Roku y laptop deben estar conectados a la misma red Wi-Fi.
- El servidor Windows debe estar iniciado y la carpeta de películas seleccionada.
- En Roku, selecciona **Conectar / configurar** e introduce el token privado del archivo `SEBAS-PLAY-ACCESS-TOKEN.txt` que generó el servidor Windows.
- La dirección y el token se guardan en el registro local del canal Roku para próximas aperturas.
- No publiques ni compartas el token. Nunca se incluye en el código fuente del canal.

## Catálogo y reproducción

Roku consulta `GET /api/catalog` enviando el token en el encabezado `Authorization: Bearer`. El servidor devuelve los archivos MP4, M4V, MOV y WebM de la carpeta seleccionada y sus subcarpetas. Roku usa el reproductor SceneGraph nativo con las URLs firmadas que genera la laptop.

El servidor Windows admite HTTP Range para avance y retroceso. No transcodifica: el modelo de Roku debe admitir el contenedor y los códecs del archivo. La laptop debe permanecer encendida y sin suspensión mientras se reproduce.

## Seguridad

- El token se introduce directamente en Roku; no lo envíes por chat.
- El token se guarda en el registro local del canal Roku y no en archivos del repositorio.
- No abras el puerto 8787 directamente a Internet.
- Para reproducir desde fuera de casa se requiere configurar un acceso HTTPS/túnel seguro en la laptop; esta rama está diseñada primero para la red local.

## Android

Esta rama solo modifica la conexión de Roku. El botón **Mi laptop** de Android y su conexión actual no se mueven ni se reemplazan.

## Empaquetado

El workflow `.github/workflows/roku-package.yml` valida la estructura y crea un ZIP del canal para instalación en modo desarrollador. Ese ZIP no es un APK ni un paquete firmado/publicado en Roku Channel Store. La prueba final debe hacerse en un Roku físico con el servidor Windows activo.
