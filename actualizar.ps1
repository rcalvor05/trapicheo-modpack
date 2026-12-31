# Baja la última versión del modpack y la instala.
Set-Location (Split-Path -Parent $MyInvocation.MyCommand.Path)
git pull --ff-only
powershell -ExecutionPolicy Bypass -File .\instalar.ps1 @args
