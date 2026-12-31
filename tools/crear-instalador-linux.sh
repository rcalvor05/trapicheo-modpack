#!/usr/bin/env bash
# Crea trapicheo-instalador-linux.sh: instalador de un solo archivo con los mods de ./mods dentro.
set -euo pipefail
cd "$(dirname "$0")/.."
out=trapicheo-instalador-linux.sh
cp instalar-linux.sh "$out"
printf '__PAYLOAD__\n' >> "$out"
tar czf - -C mods $(cd mods && ls *.jar) >> "$out"
chmod +x "$out"
echo "Creado $out ($(du -h "$out" | cut -f1))"
