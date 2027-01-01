# Instalar (lo fácil)

- **Windows:** descarga **[`Instalar-Trapicheo.bat`](https://github.com/rcalvor05/trapicheo-modpack/releases/download/instalador/Instalar-Trapicheo.bat)** (clic en el enlace), doble clic, y espera. Crea el perfil "Trapicheo" en el launcher oficial. No hace falta git ni Java ni bajar nada más.
- **Linux:** descarga **[`trapicheo-instalador-linux.sh`](https://github.com/rcalvor05/trapicheo-modpack/releases/download/instalador/trapicheo-instalador-linux.sh)**, `chmod +x` y ejecútalo. Sirve para **Prism Launcher** y para el **launcher oficial de Minecraft**: si tienes los dos te pregunta; también `--prism` o `--oficial`.
- Strike Arsenal (armas): el instalador lo descarga solo de CurseForge a tu equipo (no está en este repo por su licencia). Si falla, el aviso te dice dónde bajarlo.
- **Se instala una sola vez y se actualiza solo:** los dos archivos son lanzadores pequeños. Cada vez que los ejecutas bajan la **última versión** del modpack (`modpack.json` de este repo: jars de Trapicheo, dependencias y Strike). No hace falta bajar un instalador nuevo por versión: vuelve a ejecutar el que ya tienes.
- Publicar una versión nueva (mantenedor): copia los jars a `mods/`, `python3 -I tools/crear-manifiesto.py`, commit y push. Los instaladores no cambian. Solo si se tocara su código: `python3 -I tools/crear-instalador-windows.py` y `gh release upload instalador Instalar-Trapicheo.bat trapicheo-instalador-linux.sh --clobber`.

# Trapicheo modpack

Modpack de pruebas para jugar **Trapicheo** + **Trapicheo City** en Survival.
Minecraft Java **26.3**, Fabric Loader 0.20.1, Java 25 (lo trae el launcher oficial).

| Mod | Versión | De dónde |
|---|---|---|
| Trapicheo | 0.4.4 | este repo, `mods/` |
| Trapicheo City | 0.1.0 (build de pruebas) | este repo, `mods/` |
| Fabric API | 0.169.0+26.3 | Modrinth (lo baja el script) |
| TerraBlender | 26.3.0.0.9 | Modrinth (lo baja el script) |
| JEI | 31.25.0.136 | Modrinth (lo baja el script); ver recetas y tratos con R / U |
| MezzConfig | 0.7.6 | Modrinth (lo baja el script); lo pide JEI |
| Crawl on Demand | 1.3.6 | Modrinth (lo baja el script); tumbarse con **Alt izquierdo** (se cambia en Controles) |
| Sodium | 0.9.4 | Modrinth (lo baja el script); más FPS |
| Distant Horizons | 3.5.0 | Modrinth (lo baja el script); se ve el terreno de muy lejos |
| Nuke Craft | 2.0.0 | En `mods/` de este repo, sin modificar; bombas nucleares, de zVibes ([CurseForge](https://www.curseforge.com/minecraft/mc-mods/nukecorecraft), licencia MIT; los sonidos, solo como parte del mod). Configuración con **N** |
| Strike Arsenal (opcional) | 3.3.1 | CurseForge, **a mano** (licencia All Rights Reserved: no se redistribuye) |

## Actualizar

Vuelve a ejecutar el `.bat` o el `.sh` que ya tienes (no hace falta descargarlo otra vez): baja la última versión, reemplaza los jars de Trapicheo y deja el resto.
Usa su propia carpeta (`%APPDATA%\.minecraft-trapicheo` en Windows, `~/.minecraft-trapicheo` en Linux):
no toca tus mundos ni mods de siempre.

## Instalación manual (solo si falla el instalador)

Instancia Minecraft 26.3 con Fabric Loader 0.20.1 y, en su carpeta `mods`, el contenido de `mods/` más los
mods de la tabla (enlaces abajo).

## Notas

- Los tenderos, las ciudades y demás solo aparecen en chunks **nuevos**: crea un mundo nuevo.
- Servidor dedicado: mismos jars en su `mods/` (sin probar todavía).
- Instalador sin probar en un Windows real: si falla, dímelo con el mensaje de error.

## Si el instalador falla: descarga a mano

Copia estos jars a la carpeta `mods` de tu juego (launcher oficial: `.minecraft-trapicheo/mods`, o la instancia de Prism) y usa Fabric Loader 0.20.1 para Minecraft 26.3.

| Mod | Enlace |
|---|---|
| Trapicheo y Trapicheo City | https://github.com/rcalvor05/trapicheo-modpack/tree/main/mods |
| Fabric API 0.169.0+26.3 | https://modrinth.com/mod/fabric-api/versions |
| TerraBlender 26.3.0.0.9 | https://modrinth.com/mod/terrablender/versions |
| JEI 31.25.0.136 (opcional) | https://modrinth.com/mod/jei/versions |
| MezzConfig 0.7.6 (lo pide JEI) | https://modrinth.com/mod/mezzconfig/versions |
| Crawl on Demand 1.3.6 (opcional, tumbarse con Alt izq.) | https://modrinth.com/mod/crawl-on-demand/versions |
| Sodium 0.9.4 (opcional) | https://modrinth.com/mod/sodium/versions |
| Distant Horizons 3.5.0 (opcional) | https://modrinth.com/mod/distanthorizons/versions |
| Nuke Craft 2.0.0 (opcional) | https://www.curseforge.com/minecraft/mc-mods/nukecorecraft/files |
| Strike Arsenal 3.3.1 (opcional) | https://www.curseforge.com/projects/1716077 |
| Fabric Loader 0.20.1 | https://fabricmc.net/use/installer/ |

Elige la versión que diga 26.3 y Fabric en cada página de Modrinth.
