#!/usr/bin/env python3
"""Crea Instalar-Trapicheo.bat: un solo archivo con los mods de ./mods dentro. Doble clic y listo."""
import base64, io, pathlib, zipfile

root = pathlib.Path(__file__).resolve().parent.parent

PS = r'''
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$McVersion = "26.3"; $LoaderVersion = "0.20.1"
$MinecraftDir = Join-Path $env:APPDATA ".minecraft"
$GameDir = Join-Path $env:APPDATA ".minecraft-trapicheo"
$ua = @{ "User-Agent" = "trapicheo-modpack-installer" }
$tmp = Join-Path $env:TEMP "trapicheo-instalador"
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $tmp, (Join-Path $GameDir "mods") | Out-Null
$mods = Join-Path $GameDir "mods"

Write-Host "== Instalador de Trapicheo (Minecraft $McVersion, Fabric) =="
New-Item -ItemType Directory -Force $MinecraftDir | Out-Null

# 1) mods propios (vienen dentro de este archivo)
$zip = Join-Path $tmp "own.zip"
[IO.File]::WriteAllBytes($zip, [Convert]::FromBase64String($payload))
Expand-Archive $zip (Join-Path $tmp "own") -Force
Get-ChildItem $mods -Filter "trapicheo*.jar" | Remove-Item -Force
Copy-Item (Join-Path $tmp "own\*.jar") $mods -Force

# 2) dependencias desde Modrinth (con comprobacion SHA-512)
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
Get-Modrinth "fabric-api" "0.169.0+26.3"
Get-Modrinth "terrablender" "26.3.0.0.9"
Get-Modrinth "jei" "31.25.0.136"
Get-Modrinth "mezzconfig" "0.7.6"
Get-Modrinth "crawl-on-demand" "26.2-26.x-1.3.6+fabric"

# Strike Arsenal (opcional, no se puede redistribuir): si lo tienes junto a este archivo o en Descargas, se copia solo
$strike = @()
foreach ($d in @((Split-Path -Parent $env:TRAP_BAT), (Join-Path $env:USERPROFILE "Downloads"))) {
    $strike += Get-ChildItem $d -Filter "strikearsenal*.jar" -ErrorAction SilentlyContinue
}
if ($strike.Count -gt 0) { Copy-Item $strike[0].FullName $mods -Force; Write-Host "Strike Arsenal copiado: $($strike[0].Name)" }
elseif (Get-ChildItem $mods -Filter "strike*arsenal*.jar" -ErrorAction SilentlyContinue) { Write-Host "Strike Arsenal ya estaba." }
else {
    # licencia propia, no se redistribuye: se baja de CurseForge a este equipo
    try {
        Write-Host "Descargando Strike Arsenal 3.3.1 de CurseForge..."
        $sj = Join-Path $tmp "strike.jar"
        Invoke-WebRequest -Uri "https://www.curseforge.com/api/v1/mods/1716077/files/9702426/download" -OutFile $sj -UserAgent "Mozilla/5.0" -UseBasicParsing
        if ((Get-Item $sj).Length -lt 1000000) { throw "descarga incompleta" }
        Copy-Item $sj (Join-Path $mods "strike-arsenal-3.3.1-fabric-26.3.jar") -Force
        Write-Host "Strike Arsenal instalado."
    } catch {
        Write-Host "Aviso: no pude bajar Strike Arsenal ($($_.Exception.Message)). Descargalo de https://www.curseforge.com/projects/1716077 (3.3.1, Fabric 26.3) y copia el jar a $mods"
    }
}

# 3) Fabric Loader: se escribe la version en el launcher (sin Java, sin instalador)
$profileId = "fabric-loader-$LoaderVersion-$McVersion"
$vdir = Join-Path $MinecraftDir "versions\$profileId"
New-Item -ItemType Directory -Force $vdir | Out-Null
$vjson = Invoke-WebRequest -Uri "https://meta.fabricmc.net/v2/versions/loader/$McVersion/$LoaderVersion/profile/json" -Headers $ua -UseBasicParsing
[IO.File]::WriteAllText((Join-Path $vdir "$profileId.json"), $vjson.Content, (New-Object Text.UTF8Encoding($false)))

# 4) perfil propio en el launcher oficial
$lp = Join-Path $MinecraftDir "launcher_profiles.json"
if (-not (Test-Path $lp)) { [IO.File]::WriteAllText($lp, '{"profiles":{},"version":3}') }
Copy-Item $lp "$lp.bak-trapicheo" -Force
$json = Get-Content $lp -Raw | ConvertFrom-Json
$now = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.000Z")
$prof = [pscustomobject]@{ name = "Trapicheo"; type = "custom"; created = $now; lastUsed = $now
    lastVersionId = $profileId; gameDir = $GameDir; javaArgs = "-Xmx6G -Xms2G"; icon = "data:image/png;base64,@@ICON@@" }
if ($json.profiles.PSObject.Properties.Name -contains "trapicheo") { $json.profiles.trapicheo = $prof }
else { $json.profiles | Add-Member -NotePropertyName "trapicheo" -NotePropertyValue $prof }
[IO.File]::WriteAllText($lp, ($json | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding($false)))
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
Write-Host ""
Write-Host "LISTO. Cierra y abre el launcher de Minecraft, elige el perfil 'Trapicheo' y juega (mundo nuevo en Survival)."
Write-Host "Carpeta de juego: $GameDir"
'''

HEADER = r'''@echo off
setlocal
set "TRAP_BAT=%~f0"
echo Instalando Trapicheo, espera un momento...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:TRAP_BAT); $o=[StringComparison]::Ordinal; $m1='#PS1'+'BEGIN'; $m2='#PAY'+'LOAD'; $a=$t.IndexOf($m1,$o); $b=$t.LastIndexOf($m2,$o); $script=$t.Substring($a+$m1.Length,$b-$a-$m1.Length); $payload=$t.Substring($b+$m2.Length).Trim(); try { Invoke-Expression $script } catch { Write-Host ('ERROR: ' + $_.Exception.Message) -ForegroundColor Red }"
echo.
pause
exit /b
'''

def main():
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as z:
        for j in sorted((root / "mods").glob("*.jar")):
            if "strike" in j.name.lower():
                continue
            z.write(j, j.name)
    payload = base64.b64encode(buf.getvalue()).decode()
    icon = base64.b64encode((root / "assets" / "icono.png").read_bytes()).decode()
    ps = PS.strip("\n").replace("@@ICON@@", icon)
    text = HEADER.replace("\n", "\r\n") + "#PS1BEGIN\r\n" + ps.replace("\n", "\r\n") + "\r\n#PAYLOAD\r\n" + payload + "\r\n"
    text.encode("ascii")  # falla si se cuela un caracter raro
    out = root / "Instalar-Trapicheo.bat"
    out.write_bytes(text.encode("ascii"))
    print("Creado", out, round(out.stat().st_size / 1e6, 1), "MB")

main()
