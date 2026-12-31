#!/usr/bin/env bash
# Instala el modpack Trapicheo en Linux (Minecraft Java 26.3, Fabric).
# Sin git: este archivo trae dentro los mods de Trapicheo (o los lee de ./mods si lo ejecutas desde el repo).
#   chmod +x trapicheo-instalador-linux.sh && ./trapicheo-instalador-linux.sh
# Opciones:
#   --prism            crea una instancia "Trapicheo" en Prism Launcher (por defecto si lo encuentra)
#   --oficial          instala en el launcher oficial (~/.minecraft, perfil "Trapicheo")
#   --strike RUTA.jar  copia Strike Arsenal (se descarga a mano de CurseForge; no se redistribuye)
# Hace falta: curl, tar, sha512sum, python3 .
set -euo pipefail

MC=26.3; LOADER=0.20.1
MODE=""; STRIKE=""
while [ $# -gt 0 ]; do
  case "$1" in
    --prism) MODE=prism ;; --oficial) MODE=oficial ;;
    --strike) STRIKE="${2:-}"; shift ;;
    -h|--help) sed -n 2,10p "$0"; exit 0 ;;
    *) echo "Opción desconocida: $1" >&2; exit 1 ;;
  esac; shift
done
for c in curl tar sha512sum python3; do command -v "$c" >/dev/null || { echo "Falta '$c'. Instálalo y repite." >&2; exit 1; }; done

WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
HERE="$(cd "$(dirname "$0")" && pwd)"
# mods propios: carpeta mods/ junto al script, o el payload pegado al final de este archivo
if [ -d "$HERE/mods" ] && ls "$HERE"/mods/*.jar >/dev/null 2>&1; then
  OWN="$HERE/mods"
else
  LINE=$(grep -an '^__PAYLOAD__$' "$0" | tail -1 | cut -d: -f1 || true)
  [ -n "$LINE" ] || { echo "No encuentro los mods de Trapicheo (ni ./mods ni payload)." >&2; exit 1; }
  mkdir -p "$WORK/own"; tail -n +$((LINE+1)) "$0" | tar xz -C "$WORK/own"; OWN="$WORK/own"
fi

PRISM=""
for d in "$HOME/.local/share/PrismLauncher" "$HOME/.var/app/org.prismlauncher.PrismLauncher/data/PrismLauncher"; do
  [ -d "$d/instances" ] && PRISM="$d" && break
done
if [ -z "$MODE" ]; then
  if [ -n "$PRISM" ] && [ -d "$HOME/.minecraft" ] && [ -r /dev/tty ]; then
    printf 'He encontrado Prism Launcher y el launcher oficial.\n  1) Prism Launcher\n  2) Launcher oficial de Minecraft\nElige [1/2]: ' >&2
    read -r ANS </dev/tty || ANS=1
    [ "$ANS" = 2 ] && MODE=oficial || MODE=prism
  elif [ -n "$PRISM" ]; then MODE=prism
  else MODE=oficial; fi
fi
if [ "$MODE" = prism ]; then
  [ -n "$PRISM" ] || { echo "No encuentro Prism Launcher. Usa --oficial." >&2; exit 1; }
  GAME="$PRISM/instances/Trapicheo/minecraft"
else
  GAME="$HOME/.minecraft-trapicheo"
fi
MODS="$GAME/mods"; mkdir -p "$MODS"

UA="trapicheo-modpack-installer"
ICON_B64="iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAMAAACdt4HsAAAAIGNIUk0AAHomAACAhAAA+gAAAIDoAAB1MAAA6mAAADqYAAAXcJy6UTwAAAD/UExURQAAABwrIhwsIx0tIx0uIx0vJB4wJB4xJB4yJRIYDB8zJR80Jh81JtzvyBceD1R/NB82JiA3JyA4J9h4Kj9fJzRSJC9EHyA5JyE6KCE7KEZvLTtiKCE8KSI9KSI+KSk3GyI/KiJAKiNBKyNCKyNDKyRELJdUHTRTIiRFLCRGLCVHLSVILSVJLiVKLiZLLiZMLyZNLydOLydPMEo0ICdQMChRMdi4iMCaaIpqQChSMShTMShUMilVMrBKOilWMilXMypYMypZNCpaNCtbNG+aOitcNStdNcXXsCteNSxfNixgNixhNy1iNy1jNy1kOC5lOC5mOC5nOS5oOS9pOi9qOo3RfPUAAAABdFJOUwBA5thmAAAAB3RJTUUH6gwfEgId+BNByQAAACV0RVh0ZGF0ZTpjcmVhdGUAMjAyNi0xMi0yNVQxOTozMTo1NCswMDowMBHOgMIAAAAldEVYdGRhdGU6bW9kaWZ5ADIwMjYtMTItMjVUMTk6MzE6NTQrMDA6MDBgkzh+AAAAKHRFWHRkYXRlOnRpbWVzdGFtcAAyMDI2LTEyLTMxVDE4OjAyOjI5KzAwOjAwoEDyOwAAAlBJREFUWMOll9eS00AQRS8ZA14TLAM2YKJNTgIs4pKXnP//W7hSr6Tu0Vhql86Dana676maVnAtsKcPAPb2A9jXD2B/T3CgJzjYExzqCQ5vwGAwaOzhyAZQ0NjD0Q2goLGHY90Mh8OtgtFoxCs1qojj3TQFqogT3TQFqoiTcbYUpwrG43GSJJPJhALViNNx2gWqEWfitAtUI87GYW46nTI0m814dF7p4A7TthHn4rQIbCPOx2kR2EZcCJFz6yiZz+cUyABsOy6GdApsOy6FdApsOy4bqptWRXnrZAB0cE2BTeCKwSOwCVw1eAQ2gWs18rpMC2TBxGKx4DyWyyUXnIE4VAjXa/wCFcKNGr9AhXCzhhW5e7yKQNbVm8QFd9imQrhV4xeoEG7X+AUqhDsGGQO7+BmT28hzy42tFhyGSuCuwSlQCdwzOAUqgfsG+QzIA0iokZwsCJ9HzkAl8MDgFKgEHhrWC9KAMoFHhmoGcnqBmiQJBWUCjw1tgidkVZBlaVom8NTgF5QJPDNwQNUzKG/PfJdcsFrVgjKB5wa/oEzghWGdIB/bS0X+tyTwKoQOCqobKF+ymEDasR2yRiAHyMPlIaQdr0PcAmnHmwgDBR286hGWAunF2wg+gfTiXYS44L0iF0gvPriICaSCjy5EsLOjBVLBJxcxgVTw2YU+Qq7JBVLBFxcxgVTw1UVsiFLBNxcxgVTw3UXsQZIKfriICaSCny6sIMtygVTwy0VMIBX8dpGmWUCaSgV/XMQERYH/ff/1Ef6w7G4j55+HUFBsMvwfQhNKlUqOdsUAAAAASUVORK5CYII="
modrinth() { # proyecto version
  python3 -I - "$1" "$2" "$MC" "$MODS" "$UA" <<'PY'
import sys, json, urllib.request, urllib.parse, hashlib, os
proj, ver, mc, mods, ua = sys.argv[1:6]
q = urllib.parse.urlencode({"loaders": json.dumps(["fabric"]), "game_versions": json.dumps([mc])})
req = urllib.request.Request(f"https://api.modrinth.com/v2/project/{proj}/version?{q}", headers={"User-Agent": ua})
v = next((x for x in json.load(urllib.request.urlopen(req)) if x["version_number"] == ver), None)
if not v: sys.exit(f"No encuentro {proj} {ver} para {mc} en Modrinth.")
f = next((x for x in v["files"] if x.get("primary")), v["files"][0])
dest = os.path.join(mods, f["filename"])
if not os.path.exists(dest):
    print("Descargando", f["filename"])
    urllib.request.urlretrieve(f["url"], dest)
h = hashlib.sha512(open(dest, "rb").read()).hexdigest()
if h != f["hashes"]["sha512"]:
    os.remove(dest); sys.exit("Hash incorrecto en " + f["filename"])
PY
}
modrinth fabric-api "0.169.0+26.3"
modrinth terrablender "26.3.0.0.9"
modrinth jei "31.25.0.136"
modrinth mezzconfig "0.7.6"
modrinth crawl-on-demand "26.2-26.x-1.3.6+fabric"

rm -f "$MODS"/trapicheo*.jar
cp "$OWN"/*.jar "$MODS"/
if [ -n "$STRIKE" ]; then
  [ -f "$STRIKE" ] || { echo "No existe $STRIKE" >&2; exit 1; }
  cp "$STRIKE" "$MODS"/; echo "Strike Arsenal copiado."
else
  # Strike Arsenal (licencia propia, no se redistribuye): se baja de CurseForge a este equipo
  if ls "$MODS"/strike-arsenal*.jar >/dev/null 2>&1; then echo "Strike Arsenal ya estaba."
  else
    echo "Descargando Strike Arsenal 3.3.1 de CurseForge..."
    if curl -fsSL -A "Mozilla/5.0" -o "$WORK/strike.jar" "https://www.curseforge.com/api/v1/mods/1716077/files/9702426/download" \
       && [ "$(head -c 2 "$WORK/strike.jar")" = "PK" ] && [ "$(stat -c %s "$WORK/strike.jar")" -gt 1000000 ]; then
      cp "$WORK/strike.jar" "$MODS/strike-arsenal-3.3.1-fabric-26.3.jar"; echo "Strike Arsenal instalado."
    else
      echo "Aviso: no pude bajar Strike Arsenal. Descarga el 3.3.1 (Fabric 26.3) de https://www.curseforge.com/projects/1716077 y copia el jar a $MODS"
    fi
  fi
fi

if [ "$MODE" = prism ]; then
  INST="$PRISM/instances/Trapicheo"
  mkdir -p "$PRISM/icons"; echo "$ICON_B64" | base64 -d > "$PRISM/icons/trapicheo.png"
  cat > "$INST/instance.cfg" <<CFG
[General]
InstanceType=OneSix
name=Trapicheo
iconKey=trapicheo
AutomaticJava=true
OverrideMemory=true
MaxMemAlloc=6144
MinMemAlloc=1024
CFG
  python3 -I - "$INST/mmc-pack.json" "$MC" "$LOADER" <<'PY'
import sys, json
out, mc, ld = sys.argv[1:4]
json.dump({"formatVersion": 1, "components": [
  {"uid": "net.minecraft", "version": mc, "important": True},
  {"uid": "net.fabricmc.fabric-loader", "version": ld}]}, open(out, "w"), indent=4)
PY
  echo; echo "Listo. Abre Prism Launcher (reinícialo si ya estaba abierto) y arranca la instancia 'Trapicheo'."
else
  MCDIR="$HOME/.minecraft"; PID="fabric-loader-$LOADER-$MC"
  mkdir -p "$MCDIR/versions/$PID"
  curl -fsSL -A "$UA" -o "$MCDIR/versions/$PID/$PID.json" "https://meta.fabricmc.net/v2/versions/loader/$MC/$LOADER/profile/json"
  LP="$MCDIR/launcher_profiles.json"
  mkdir -p "$MCDIR"
  [ -f "$LP" ] || echo '{"profiles":{},"version":3}' > "$LP"
  cp "$LP" "$LP.bak-trapicheo"
  python3 -I - "$LP" "$PID" "$GAME" "$ICON_B64" <<'PY'
import sys, json, datetime
lp, pid, game, icon = sys.argv[1:5]
d = json.load(open(lp)); now = datetime.datetime.utcnow().strftime("%Y-%m-%dT%H:%M:%S.000Z")
d.setdefault("profiles", {})["trapicheo"] = {"name": "Trapicheo", "type": "custom", "created": now, "lastUsed": now,
    "lastVersionId": pid, "gameDir": game, "javaArgs": "-Xmx6G -Xms2G", "icon": "data:image/png;base64," + icon}
json.dump(d, open(lp, "w"), indent=2)
PY
  echo; echo "Listo. Abre el launcher oficial, elige el perfil 'Trapicheo' y juega."
fi
echo "Carpeta de juego: $GAME"
exit 0
