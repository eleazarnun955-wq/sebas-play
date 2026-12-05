$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$installDir = Join-Path $env:LOCALAPPDATA "SEBAS-PLAY-FFmpeg"
$tempZip = Join-Path $env:TEMP "sebas-play-ffmpeg-win32.zip"
$tempDir = Join-Path $env:TEMP ("sebas-play-ffmpeg-" + [guid]::NewGuid().ToString("N"))
$repo = "defisym/FFmpeg-Builds-Win32"
$assetName = "ffmpeg-n9.0-latest-win32-gpl-9.0.zip"
Write-Host "SEBAS PLAY - complemento FFmpeg x86" -ForegroundColor Cyan
Write-Host "No modifica ni reemplaza Fixed 2, sus archivos, claves o biblioteca." -ForegroundColor Yellow
try {
  $release = Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases/latest" -Headers @{ "User-Agent" = "SEBAS-PLAY-FFmpeg-Addon" }
  $asset = $release.assets | Where-Object { $_.name -eq $assetName } | Select-Object -First 1
  if (-not $asset) { throw "No se encontró el paquete x86 esperado en la última publicación de FFmpeg." }
  if (-not $asset.digest -or $asset.digest -notmatch "^sha256:([a-fA-F0-9]{64})$") { throw "GitHub no proporcionó una huella SHA-256 verificable. No se instalará un archivo sin verificar." }
  $expectedHash = $Matches[1].ToLowerInvariant()
  Write-Host "Descargando FFmpeg x86..." -ForegroundColor Cyan
  Invoke-WebRequest -UseBasicParsing -Uri $asset.browser_download_url -OutFile $tempZip
  $actualHash = (Get-FileHash -Algorithm SHA256 -Path $tempZip).Hash.ToLowerInvariant()
  if ($actualHash -ne $expectedHash) { throw "La huella SHA-256 no coincide. Se canceló la instalación." }
  New-Item -ItemType Directory -Force -Path $tempDir | Out-Null
  Expand-Archive -LiteralPath $tempZip -DestinationPath $tempDir -Force
  $ffmpeg = Get-ChildItem -Path $tempDir -Filter "ffmpeg.exe" -File -Recurse | Select-Object -First 1
  $ffprobe = Get-ChildItem -Path $tempDir -Filter "ffprobe.exe" -File -Recurse | Select-Object -First 1
  if (-not $ffmpeg) { throw "El paquete verificado no contiene ffmpeg.exe." }
  New-Item -ItemType Directory -Force -Path $installDir | Out-Null
  Copy-Item -LiteralPath $ffmpeg.FullName -Destination (Join-Path $installDir "ffmpeg.exe") -Force
  if ($ffprobe) { Copy-Item -LiteralPath $ffprobe.FullName -Destination (Join-Path $installDir "ffprobe.exe") -Force }
  $version = & (Join-Path $installDir "ffmpeg.exe") -version 2>&1 | Select-Object -First 1
  if ($LASTEXITCODE -ne 0 -or "$version" -notmatch "ffmpeg version") { throw "FFmpeg no pasó la comprobación de ejecución." }
  $encoders = & (Join-Path $installDir "ffmpeg.exe") -hide_banner -encoders 2>&1
  if (($encoders -join [Environment]::NewLine) -notmatch "libx264") { throw "El FFmpeg instalado no incluye el codificador H.264 libx264." }
  $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
  $parts = @($userPath -split ";" | Where-Object { $_ })
  if ($parts -notcontains $installDir) { [Environment]::SetEnvironmentVariable("Path", (($parts + $installDir) -join ";"), "User") }
  Write-Host ""
  Write-Host "FFmpeg x86 quedó instalado y verificado en:" -ForegroundColor Green
  Write-Host $installDir
  Write-Host "Versión: $version"
  Write-Host ""
  Write-Host "Reinicia Windows para que el servidor Fixed 2 herede la ruta nueva." -ForegroundColor Yellow
  Write-Host "La conversión requiere que el servidor ya exponga /roku/ o /transcode/."
  Write-Host "No se modificó Fixed 2."
} catch {
  Write-Host "No se instaló FFmpeg: $($_.Exception.Message)" -ForegroundColor Red
  exit 1
} finally {
  Remove-Item -LiteralPath $tempZip -Force -ErrorAction SilentlyContinue
  Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
}
