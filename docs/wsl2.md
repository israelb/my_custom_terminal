# Guía de Windows (WSL2)

Cómo usar estos dotfiles en Windows con WSL2 (Ubuntu), zsh y Windows Terminal, trabajando con
Godot, Unity y Blender. Los motores siguen siendo aplicaciones de Windows; WSL2 es solo el shell.

> **Estado:** esta guía se escribió sin un host Windows real. Los scripts se probaron con entornos
> simulados (`OSTYPE`, `WSL_DISTRO_NAME`, `PATH` falsos): **no probado en un host Windows real**.
> Si algo falla, mira [Problemas frecuentes](#problemas-frecuentes).

## Decisiones y por qué

| Decisión | Motivo |
|---|---|
| WSL2 (Ubuntu) + zsh + Windows Terminal | Mismo shell y mismos dotfiles que en macOS |
| Los motores corren como apps de Windows | WSLg no sirve para editores de motores (GPU, ventanas); ver [Límites](#límites-conocidos) |
| Repos de motores en `C:` o `D:` usan Git for Windows | Ver [Estrategia de git](#estrategia-de-git) |
| Este repo y los proyectos de código viven dentro de WSL (`~/src/...`) | Acceso rápido al sistema de archivos de Linux |

## Instalación paso a paso

1. **Activa WSL2 e instala Ubuntu.** En PowerShell (administrador):

   ```powershell
   wsl --install -d Ubuntu
   ```

   Reinicia si lo pide y crea tu usuario de Linux. Comprueba con `wsl -l -v` que la columna
   `VERSION` diga `2`.
2. **Clona dentro de WSL**, nunca bajo `/mnt`:

   ```sh
   mkdir -p ~/src && cd ~/src
   git clone <this repo> my_custom_terminal
   cd my_custom_terminal
   ```

3. **Instala zsh y oh-my-zsh** si no los tienes (`sudo apt install zsh`, luego
   [oh-my-zsh](https://ohmyz.sh) y los plugins `zsh-autosuggestions`, `zsh-syntax-highlighting` y
   `zsh-autocomplete`; ver el README).
4. **Ejecuta el instalador:**

   ```sh
   ./install.sh --dry-run
   ./install.sh --with-tools
   ```

   En WSL2 detecta el sistema solo (se puede forzar con `DOTFILES_OS=wsl`). Usa `apt` (pide
   `sudo`), clona powerlevel10k y **omite** kitty, Homebrew y las fuentes.
5. **Fuentes en Windows.** Instala las cuatro MesloLGS NF (`.ttf` del repositorio
   `powerlevel10k-media`) en Windows: seleccionarlas en el Explorador y "Instalar para todos los
   usuarios". Las fuentes de Linux no las ve Windows Terminal.
6. **Windows Terminal.** Copia `windows-terminal/fragment.json` (ver
   [Windows Terminal](#windows-terminal)).
7. **Motores.** Define las rutas en `zsh/local.zsh` (ver [Llamar a los motores](#llamar-a-los-motores-desde-wsl)).
8. `exec zsh`.

## Unidades de Windows y rutas

Windows monta sus unidades en `/mnt/<letra>` (minúscula): `C:\` es `/mnt/c` y `D:\` es `/mnt/d`.

```sh
cd /mnt/d/Proyectos/MiJuego
wslpath -u 'D:\Proyectos\MiJuego'     # -> /mnt/d/Proyectos/MiJuego
wslpath -w /mnt/d/Proyectos/MiJuego   # -> D:\Proyectos\MiJuego
```

`zsh/wsl.zsh` añade `winpath` y `unixpath`: son envoltorios de `wslpath -w` y `wslpath -u` que
aceptan argumentos o líneas por stdin. `open .` abre el directorio actual en el Explorador
(`explorer.exe`, o `wslview` si existe) y `clip` copia al portapapeles de Windows.

Los proyectos de motores se quedan en `C:`/`D:` (los editores de Windows los abren sin pasar por
la red de WSL). Desde WSL solo los lees y ejecutas comandos sobre ellos.

## Llamar a los motores desde WSL

WSL puede lanzar `.exe` de Windows (interop). Las funciones `godot`, `blender` y `unity` de
`zsh/wsl.zsh` lo hacen por ti: leen la ruta del ejecutable de una variable y convierten con
`wslpath -w` los argumentos que sean rutas existentes. Nada está escrito a mano; define en
`zsh/local.zsh` (git-ignorado):

```sh
export GODOT_EXE="/mnt/c/Tools/Godot/Godot_v4.x_win64.exe"
export BLENDER_EXE="/mnt/c/Program Files/Blender Foundation/Blender 4.2/blender.exe"
export UNITY_EXE="/mnt/c/Program Files/Unity/Hub/Editor/<VERSION>/Editor/Unity.exe"
```

Si falta la variable, la función dice cuál definir y devuelve error.

```sh
# Blender sin interfaz, ejecutando un script de Python
blender -b /mnt/d/Arte/personaje.blend -P /mnt/d/Arte/exportar.py

# Unity en modo batch: compilar o ejecutar un método y salir
unity -batchmode -projectPath /mnt/d/Juegos/MiUnity -quit -logFile -

# Godot sin ventana (importar recursos, correr tests, exportar)
godot --headless --path /mnt/d/Juegos/MiGodot --import
godot --headless --path /mnt/d/Juegos/MiGodot --export-release "Windows" /mnt/d/Builds/juego.exe
```

Notas:

- `unity -batchmode ... -quit` falla si el mismo proyecto ya está abierto en el Editor.
- Los argumentos que no son rutas existentes (flags, rutas de salida que aún no existen) se pasan
  tal cual: usa `winpath` si el programa de Windows necesita ruta con `\` en una salida nueva
  (`"$(winpath /mnt/d/Builds)\juego.exe"`).
- Los programas de Windows ven `D:\...`, no `/mnt/d/...`; por eso se convierte.

## Estrategia de git

| Dónde está el repo | Qué git se usa |
|---|---|
| `/mnt/c/...`, `/mnt/d/...` (proyectos de Godot, Unity, Blender) | **Git for Windows** (`git.exe`) |
| Dentro de WSL (`~/src/...`: este repo, proyectos de código) | git de WSL |

La función `git` de `zsh/wsl.zsh` elige sola: si el directorio actual está bajo `/mnt/<letra>` y
`git.exe` está en el `PATH`, ejecuta `git.exe`; en cualquier otro caso, el git de Linux. Instala
[Git for Windows](https://gitforwindows.org) en Windows.

Por qué no usar el git de WSL sobre `/mnt/c` o `/mnt/d`:

- **Lentitud.** Esas rutas pasan por una capa entre sistemas de archivos; `git status` en un árbol
  grande de Unity o Godot (miles de archivos en `Library/`, `.godot/`, assets) es mucho más lento
  desde WSL.
- **Finales de línea y permisos.** Mezclar dos gits sobre el mismo repo da diferencias fantasma por
  `core.autocrlf` (Windows suele usar `true`, Linux `input`) y por `core.filemode` (los archivos
  en `/mnt` aparecen con bits de ejecución distintos).
- **Hooks y LFS.** Los hooks y la configuración de Git LFS son distintos en cada git; el repo
  acaba con hooks que solo funcionan en uno de los dos.

Regla práctica: un repo, un git. No cambies de git en mitad de un repo.

Para forzar uno a mano: `command git ...` (el de Linux) o `git.exe ...` (el de Windows).

## `.wslconfig`: red en modo mirrored

`%UserProfile%\.wslconfig` configura la VM de WSL2 para todas las distros. Plantilla:
`windows-terminal/wslconfig.example`.

```ini
[wsl2]
networkingMode=mirrored
```

Copia el archivo a `C:\Users\<USUARIO>\.wslconfig`, ejecuta `wsl --shutdown` en PowerShell y abre
Ubuntu otra vez.

Con `mirrored`, WSL comparte las interfaces de red de Windows: `localhost` funciona en los dos
sentidos. Por ejemplo, el servidor de lenguaje de Godot (puerto `6005` por defecto) lo abre el
editor en Windows y Neovim dentro de WSL se conecta a `127.0.0.1:6005`. Y al revés: un servidor de
desarrollo en WSL se abre en el navegador de Windows con `localhost`.

Requisitos y detalles (según la
[documentación de Microsoft](https://learn.microsoft.com/en-us/windows/wsl/wsl-config)):

- `networkingMode=mirrored` requiere **Windows 11 22H2 o superior**. En Windows 10 no existe.
- Con `mirrored`, `localhostForwarding` se ignora.
- Si un puerto está ocupado en Windows, Linux no puede abrirlo; se puede permitir con
  `ignoredPorts` en la sección `[experimental]`.
- Es la primera vez que se documenta aquí: no probado en un host Windows real.

## Windows Terminal

`windows-terminal/fragment.json` es una *extensión de fragmento JSON*. Copia el archivo a:

```
%LOCALAPPDATA%\Microsoft\Windows Terminal\Fragments\my_custom_terminal\
```

(`C:\Users\<USUARIO>\AppData\Local\Microsoft\Windows Terminal\Fragments\my_custom_terminal\`.)
Reinicia Windows Terminal. El fragmento:

- añade el esquema de color **Catppuccin Mocha**, con los mismos colores de `kitty/theme.conf`;
- actualiza el perfil `Ubuntu` (el generado automáticamente, GUID
  `{2c4de342-38b7-51cf-b940-2309a097f518}`) con ese esquema y la fuente `MesloLGS NF` tamaño 13.

Si tu distro se llama distinto (`Ubuntu-24.04`), el GUID cambia: elige esquema y fuente a mano en
Configuración > Perfiles > Apariencia, o calcula el GUID como explica
[Microsoft](https://learn.microsoft.com/en-us/windows/terminal/json-fragment-extensions).

Los fragmentos solo admiten `profiles` y `schemes`. Para copiar al seleccionar (equivalente al
`copy_on_select` de kitty) añade en tu `settings.json`, al nivel superior:

```json
{
  "copyOnSelect": true
}
```

Más detalle en `windows-terminal/README.md`.

## Límites conocidos

- **Sin WSLg para los motores.** Los editores de Godot, Unity y Blender se usan desde Windows; WSL
  solo los invoca. No intentes correr la versión Linux del editor con WSLg.
- **Rendimiento de `/mnt`.** Cualquier herramienta de WSL sobre `/mnt/c` o `/mnt/d` es más lenta
  que sobre `~`. No pongas ahí `node_modules`, builds ni este repo.
- **Neovim de apt puede ser viejo.** LazyVim pide una versión reciente; si `nvim --version` es
  anterior a la que pide LazyVim, instala el AppImage o el tarball de las
  [releases de Neovim](https://github.com/neovim/neovim/releases) en `~/.local/bin`.
- **Herramientas que apt no instala:** `eza`, `gitui`, `git-delta` y `tree-sitter-cli`.
  `install.sh --with-tools` solo lo avisa. Cómo conseguirlas (rutas a `~/.local/bin`, que ya está en
  el `PATH`):
  - `eza`, `gitui`, `delta` (`git-delta`): binario de Linux de sus páginas de *releases*, o
    `cargo install eza gitui git-delta`.
  - `tree-sitter-cli`: `npm install -g tree-sitter-cli` o `cargo install tree-sitter-cli`.
- **kitty no aplica.** En Windows el terminal es Windows Terminal; no se enlaza `~/.config/kitty`.
- **Atajos de kitty y macOS** (`Cmd+...`) no existen aquí; usa los comandos (`gu` para gitui).

## Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| Iconos como cuadros `?` | Falta `MesloLGS NF` **en Windows**, o el perfil no la usa. Instálala y revisa el perfil |
| `GODOT_EXE is not set to an executable` | Define la variable en `zsh/local.zsh` con ruta `/mnt/c/...` que exista; entre comillas si tiene espacios |
| `git status` lentísimo en `/mnt/d/...` | `git.exe` no está en el `PATH` de WSL (el wrapper cae al git de Linux). Instala Git for Windows y revisa `appendWindowsPath` |
| Todos los archivos aparecen modificados | Dos gits sobre un repo (finales de línea o `filemode`). Usa un solo git por repo; en Linux `git config core.filemode false` en repos de `/mnt` |
| `localhost` no conecta entre Windows y WSL | Falta `networkingMode=mirrored` (necesita Windows 11 22H2+), o no hiciste `wsl --shutdown` tras editar `.wslconfig` |
| `.wslconfig` no surte efecto | Debe estar en `%UserProfile%` y llamarse exactamente `.wslconfig`; espera a que la VM pare (`wsl --list --running`) |
| `explorer.exe`/`.exe` no se encuentra | Interop desactivado: revisa `[interop] enabled` y `appendWindowsPath` en `/etc/wsl.conf` |
| `chsh`/zsh no es el shell por defecto | `chsh -s "$(command -v zsh)"` y reabre la terminal |
| El perfil de Windows Terminal no cambia | El nombre de la distro no es `Ubuntu` (otro GUID) o el fragmento está en otra carpeta |
