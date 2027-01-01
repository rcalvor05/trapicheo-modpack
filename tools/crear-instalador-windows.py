#!/usr/bin/env python3
"""Crea Instalar-Trapicheo.bat: lanzador pequeno. Cada vez que se ejecuta baja la ultima version del modpack
(modpack.json del repo), asi que no hay que regenerarlo al cambiar jars: solo tools/crear-manifiesto.py."""
import pathlib

root = pathlib.Path(__file__).resolve().parent.parent

PS = r'''
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Base = "https://raw.githubusercontent.com/rcalvor05/trapicheo-modpack/main"
if ($env:TRAPICHEO_BASE) { $Base = $env:TRAPICHEO_BASE }
$MinecraftDir = Join-Path $env:APPDATA ".minecraft"
$GameDir = Join-Path $env:APPDATA ".minecraft-trapicheo"
$ua = @{ "User-Agent" = "trapicheo-modpack-installer" }
$cb = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$tmp = Join-Path $env:TEMP "trapicheo-instalador"
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
$mods = Join-Path $GameDir "mods"
New-Item -ItemType Directory -Force $tmp, $mods, $MinecraftDir | Out-Null

Write-Host "== Trapicheo: instalar / actualizar =="
Write-Host "Buscando la ultima version del modpack..."
$mf = Join-Path $tmp "modpack.json"
Invoke-WebRequest -Uri "$Base/modpack.json?cb=$cb" -OutFile $mf -Headers $ua -UseBasicParsing
$m = Get-Content $mf -Raw -Encoding UTF8 | ConvertFrom-Json
$McVersion = $m.minecraft; $LoaderVersion = $m.loader
Write-Host "Modpack: Minecraft $McVersion, Fabric $LoaderVersion"

# 1) dependencias desde Modrinth (con comprobacion SHA-512)
function Get-Modrinth($project, $version) {
    $url = "https://api.modrinth.com/v2/project/$project/version?loaders=%5B%22fabric%22%5D&game_versions=%5B%22$McVersion%22%5D"
    $v = (Invoke-RestMethod -Uri $url -Headers $ua) | Where-Object { $_.version_number -eq $version } | Select-Object -First 1
    if (-not $v) { throw "No encuentro $project $version para $McVersion en Modrinth." }
    $f = $v.files | Where-Object { $_.primary } | Select-Object -First 1
    if (-not $f) { $f = $v.files[0] }
    $dest = Join-Path $mods $f.filename
    if (-not (Test-Path $dest)) { Write-Host "Descargando $($f.filename)..."; Invoke-WebRequest -Uri $f.url -OutFile $dest -Headers $ua }
    $hash = (Get-FileHash $dest -Algorithm SHA512).Hash.ToLower()
    if ($hash -ne $f.hashes.sha512) { Remove-Item $dest; throw "Hash incorrecto en $($f.filename)." }
}
foreach ($d in $m.modrinth) { Get-Modrinth $d.proyecto $d.version }

# 2) mods propios: del repo, con comprobacion SHA-256; se borran los jars viejos de Trapicheo
$nuevos = @()
foreach ($p in $m.propios) {
    $dl = Join-Path $tmp $p.archivo
    Invoke-WebRequest -Uri "$Base/mods/$($p.archivo)?cb=$cb" -OutFile $dl -Headers $ua -UseBasicParsing
    if ((Get-FileHash $dl -Algorithm SHA256).Hash.ToLower() -ne $p.sha256) { throw "Hash incorrecto en $($p.archivo) (repo a medio actualizar? prueba en unos minutos)." }
    $nuevos += $dl
}
Get-ChildItem $mods -Filter "trapicheo*.jar" | Remove-Item -Force
foreach ($n in $nuevos) { Copy-Item $n $mods -Force; Write-Host "Instalado $(Split-Path -Leaf $n)" }

# 3) Strike Arsenal (licencia propia, no se redistribuye): si lo tienes junto a este archivo o en Descargas, se copia; si no, se baja de CurseForge a este equipo
$strike = @()
foreach ($d in @((Split-Path -Parent $env:TRAP_BAT), (Join-Path $env:USERPROFILE "Downloads"))) {
    $strike += Get-ChildItem $d -Filter "strikearsenal*.jar" -ErrorAction SilentlyContinue
}
if ($strike.Count -gt 0) { Copy-Item $strike[0].FullName $mods -Force; Write-Host "Strike Arsenal copiado: $($strike[0].Name)" }
elseif (Get-ChildItem $mods -Filter "strike*arsenal*.jar" -ErrorAction SilentlyContinue) { Write-Host "Strike Arsenal ya estaba." }
else {
    try {
        Write-Host "Descargando Strike Arsenal de CurseForge..."
        $sj = Join-Path $tmp "strike.jar"
        Invoke-WebRequest -Uri $m.strike.url -OutFile $sj -UserAgent "Mozilla/5.0" -UseBasicParsing
        if ((Get-Item $sj).Length -lt 1000000) { throw "descarga incompleta" }
        Copy-Item $sj (Join-Path $mods $m.strike.archivo) -Force
        Write-Host "Strike Arsenal instalado."
    } catch {
        Write-Host "Aviso: no pude bajar Strike Arsenal ($($_.Exception.Message)). Descargalo de https://www.curseforge.com/projects/1716077 (3.3.1, Fabric 26.3) y copia el jar a $mods"
    }
}

# 4) Fabric Loader: se escribe la version en el launcher (sin Java, sin instalador)
$profileId = "fabric-loader-$LoaderVersion-$McVersion"
$vdir = Join-Path $MinecraftDir "versions\$profileId"
New-Item -ItemType Directory -Force $vdir | Out-Null
$vjson = Join-Path $tmp "version.json"
Invoke-WebRequest -Uri "https://meta.fabricmc.net/v2/versions/loader/$McVersion/$LoaderVersion/profile/json" -OutFile $vjson -Headers $ua -UseBasicParsing
Copy-Item $vjson (Join-Path $vdir "$profileId.json") -Force

# 5) perfil propio en el launcher oficial (con el icono del repo)
$icon = ""
try {
    $ip = Join-Path $tmp "icono.png"
    Invoke-WebRequest -Uri "$Base/assets/icono.png?cb=$cb" -OutFile $ip -Headers $ua -UseBasicParsing
    $icon = "data:image/png;base64," + [Convert]::ToBase64String([IO.File]::ReadAllBytes($ip))
} catch { Write-Host "Aviso: sin icono ($($_.Exception.Message))" }
$lp = Join-Path $MinecraftDir "launcher_profiles.json"
if (-not (Test-Path $lp)) { [IO.File]::WriteAllText($lp, '{"profiles":{},"version":3}') }
Copy-Item $lp "$lp.bak-trapicheo" -Force
$json = Get-Content $lp -Raw | ConvertFrom-Json
$now = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.000Z")
$prof = [pscustomobject]@{ name = "Trapicheo"; type = "custom"; created = $now; lastUsed = $now
    lastVersionId = $profileId; gameDir = $GameDir; javaArgs = "-Xmx$($m.memoria) -Xms2G"; icon = $icon }
if ($json.profiles.PSObject.Properties.Name -contains "trapicheo") { $json.profiles.trapicheo = $prof }
else { $json.profiles | Add-Member -NotePropertyName "trapicheo" -NotePropertyValue $prof }
[IO.File]::WriteAllText($lp, ($json | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding($false)))
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
Write-Host ""
Write-Host "LISTO. Cierra y abre el launcher de Minecraft, elige el perfil 'Trapicheo' y juega (mundo nuevo en Survival)."
Write-Host "Para actualizar en el futuro: vuelve a ejecutar este mismo archivo."
Write-Host "Carpeta de juego: $GameDir"
'''

HEADER = r'''@echo off
setlocal
set "TRAP_BAT=%~f0"
echo Trapicheo: instalando / actualizando, espera un momento...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:TRAP_BAT); $m1='#PS1'+'BEGIN'; $a=$t.IndexOf($m1,[StringComparison]::Ordinal); $script=$t.Substring($a+$m1.Length); try { Invoke-Expression $script } catch { Write-Host ('ERROR: ' + $_.Exception.Message) -ForegroundColor Red }"
echo.
pause
exit /b
'''

text = HEADER.replace("\n", "\r\n") + "#PS1BEGIN\r\n" + PS.strip("\n").replace("\n", "\r\n") + "\r\n"
out = root / "Instalar-Trapicheo.bat"
out.write_bytes(text.encode("ascii"))  # falla si se cuela un caracter raro
print("Creado", out, out.stat().st_size, "bytes")
