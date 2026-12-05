# SEBAS PLAY - complemento FFmpeg x86

Complemento separado para Windows de 32 bits. No reemplaza ni edita Fixed 2, sus archivos, configuración, claves, puerto 8787 ni biblioteca.

## Qué hace
- Descarga el paquete estático FFmpeg x86 desde FFmpeg-Builds-Win32.
- Exige una huella SHA-256 publicada por GitHub y verifica el archivo antes de extraerlo.
- Instala ffmpeg.exe (y ffprobe.exe si está incluido) en %LOCALAPPDATA%\SEBAS-PLAY-FFmpeg.
- Comprueba que FFmpeg arranca y que incluye el codificador H.264 libx264.
- Añade esa carpeta al PATH del usuario para procesos iniciados después.

## Instalación
1. Extrae esta carpeta en cualquier ubicación.
2. Ejecuta INSTALAR-FFMPEG-SEBAS-PLAY.bat.
3. Espera a que termine la comprobación.
4. Reinicia Windows para que el servidor existente herede el PATH actualizado.

## Límite importante
Instalar FFmpeg no agrega por sí solo rutas de conversión a un servidor que no las implemente. La reproducción convertida requiere que el servidor activo exponga /roku/ o /transcode/ y use ffmpeg desde PATH. Este complemento no altera Fixed 2 para añadir esas funciones.

La conversión H.264 en tiempo real puede ser pesada para una laptop Pentium P6100 de dos núcleos. La salida se limita a 720p para reducir carga; aun así, algunos archivos pueden necesitar conversión previa o no alcanzar tiempo real.

FFmpeg se distribuye bajo sus licencias correspondientes; revisa los avisos de la publicación original.
