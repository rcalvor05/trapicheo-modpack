<#
  Instala el modpack Trapicheo en el Minecraft oficial de Windows (Java Edition 26.3, Fabric).
  Uso (PowerShell, dentro de la carpeta clonada):
      powershell -ExecutionPolicy Bypass -File .\instalar.ps1
      powershell -ExecutionPolicy Bypass -File .\instalar.ps1 -StrikeJar "C:\ruta\strikearsenal-3.3.1.jar"
  Qué hace:
    1. Descarga Fabric API y TerraBlender desde Modrinth (comprueba el hash SHA-512).
    2. Instala Fabric Loader en tu .minecraft y crea el perfil "Trapicheo" con su propia carpeta de juego
       (%APPDATA%\.minecraft-trapicheo), sin tocar tus mundos ni mods de siempre.
    3. Copia los mods de la carpeta mods\ (Trapicheo y Trapicheo City).
  Strike Arsenal NO va en el repo (licencia "All Rights Reserved"). Descárgalo tú de CurseForge
  y pasa su ruta con -StrikeJar, o copia el jar a mano a la carpeta mods del perfil.
#>
param(
    [string]$GameDir = (Join-Path $env:APPDATA ".minecraft-trapicheo"),
    [string]$MinecraftDir = (Join-Path $env:APPDATA ".minecraft"),
    [string]$StrikeJar = "",
    [string]$McVersion = "26.3",
    [string]$LoaderVersion = "0.20.1"
)
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$repo = Split-Path -Parent $MyInvocation.MyCommand.Path
$tmp = Join-Path $env:TEMP "trapicheo-modpack"
New-Item -ItemType Directory -Force $tmp, $GameDir, (Join-Path $GameDir "mods") | Out-Null
$ua = @{ "User-Agent" = "trapicheo-modpack-installer" }

function Get-Modrinth($project, $version) {
    $url = "https://api.modrinth.com/v2/project/$project/version?loaders=%5B%22fabric%22%5D&game_versions=%5B%22$McVersion%22%5D"
    $v = (Invoke-RestMethod -Uri $url -Headers $ua) | Where-Object { $_.version_number -eq $version } | Select-Object -First 1
    if (-not $v) { throw "No encuentro $project $version para $McVersion en Modrinth." }
    $f = $v.files | Where-Object { $_.primary } | Select-Object -First 1
    if (-not $f) { $f = $v.files[0] }
    $dest = Join-Path (Join-Path $GameDir "mods") $f.filename
    if (-not (Test-Path $dest)) {
        Write-Host "Descargando $($f.filename)..."
        Invoke-WebRequest -Uri $f.url -OutFile $dest -Headers $ua
    }
    $hash = (Get-FileHash $dest -Algorithm SHA512).Hash.ToLower()
    if ($hash -ne $f.hashes.sha512) { Remove-Item $dest; throw "Hash incorrecto en $($f.filename)." }
}

# 1) dependencias
Get-Modrinth "fabric-api" "0.169.0+26.3"
Get-Modrinth "terrablender" "26.3.0.0.9"
# extras de jugador: JEI (recetas), su dependencia MezzConfig y Crawl on Demand (tumbarse, tecla Alt izq.)
Get-Modrinth "jei" "31.25.0.136"
Get-Modrinth "mezzconfig" "0.7.6"
Get-Modrinth "crawl-on-demand" "26.2-26.x-1.3.6+fabric"

# 2) mods propios (se reemplazan las versiones anteriores de Trapicheo)
Get-ChildItem (Join-Path $GameDir "mods") -Filter "trapicheo*.jar" | Remove-Item -Force
Copy-Item (Join-Path $repo "mods\*.jar") (Join-Path $GameDir "mods") -Force
if ($StrikeJar) {
    if (-not (Test-Path $StrikeJar)) { throw "No existe $StrikeJar" }
    Copy-Item $StrikeJar (Join-Path $GameDir "mods") -Force
    Write-Host "Strike Arsenal copiado."
} else {
    Write-Host "Aviso: sin Strike Arsenal. Descárgalo de CurseForge (archivo 3.3.1 para Fabric 26.3) y copia el jar a $GameDir\mods"
}

# 3) Fabric Loader + perfil
$profileId = "fabric-loader-$LoaderVersion-$McVersion"
if (-not (Test-Path (Join-Path $MinecraftDir "versions\$profileId"))) {
    $java = $null
    $cands = @()
    if ($env:JAVA_HOME) { $cands += (Join-Path $env:JAVA_HOME "bin\java.exe") }
    $cands += (Get-Command java -ErrorAction SilentlyContinue | ForEach-Object { $_.Source })
    $cands += (Get-ChildItem (Join-Path $env:LOCALAPPDATA "Packages\Microsoft.4297127D64EC6_8wekyb3d8bbwe\LocalCache\Local\runtime") -Recurse -Filter java.exe -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    $cands += (Get-ChildItem (Join-Path $MinecraftDir "runtime") -Recurse -Filter java.exe -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    foreach ($c in $cands) {
        if ($c -and (Test-Path $c)) {
            $out = (& $c -version 2>&1 | Select-Object -First 1) -as [string]
            if ($out -match '"(\d+)') { if ([int]$Matches[1] -ge 21) { $java = $c; break } }
        }
    }
    if (-not $java) { throw "No encuentro Java 21 o superior para el instalador de Fabric. Instala Temurin 25 (adoptium.net) o abre una vez el launcher oficial con 26.3 y repite." }
    $inst = Join-Path $tmp "fabric-installer.jar"
    Invoke-WebRequest -Uri "https://maven.fabricmc.net/net/fabricmc/fabric-installer/2.0.1/fabric-installer-2.0.1.jar" -OutFile $inst -Headers $ua
    & $java -jar $inst client -dir $MinecraftDir -mcversion $McVersion -loader $LoaderVersion -noprofile
    if ($LASTEXITCODE -ne 0) { throw "El instalador de Fabric falló." }
}

# perfil propio en el launcher oficial (carpeta de juego separada)
$lp = Join-Path $MinecraftDir "launcher_profiles.json"
if (-not (Test-Path $lp)) { throw "No existe $lp. Abre el launcher oficial de Minecraft una vez y repite." }
Copy-Item $lp "$lp.bak-trapicheo" -Force
$json = Get-Content $lp -Raw | ConvertFrom-Json
$now = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.000Z")
$prof = [pscustomobject]@{
    name = "Trapicheo"; type = "custom"; created = $now; lastUsed = $now
    lastVersionId = $profileId; gameDir = $GameDir; javaArgs = "-Xmx6G -Xms2G"
}
if ($json.profiles.PSObject.Properties.Name -contains "trapicheo") { $json.profiles.trapicheo = $prof }
else { $json.profiles | Add-Member -NotePropertyName "trapicheo" -NotePropertyValue $prof }
$json | ConvertTo-Json -Depth 20 | Set-Content $lp -Encoding UTF8
Write-Host ""
Write-Host "Listo. Abre el launcher oficial, elige el perfil 'Trapicheo' y juega (mundo nuevo en Survival)."
Write-Host "Carpeta de juego: $GameDir"
