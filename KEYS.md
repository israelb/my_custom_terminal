# Guía rápida de teclas

Todos los atajos de esta guía provienen de este repositorio (`kitty/kitty.conf`,
`zsh/aliases.zsh`, `zsh/functions.zsh`) o de las teclas por defecto de las herramientas que
instala.

Notación de teclas en Mac: `Cmd` = ⌘, `Option` = ⌥ (la tecla entre `Control` y `Cmd`), `Ctrl` = ⌃,
`Shift` = ⇧. En `kitty/kitty.conf` la tecla Option se escribe `alt`, que es la sintaxis de Kitty;
en estas guías siempre aparece como Option (⌥).

Guías detalladas: [docs/gitui.md](docs/gitui.md), [docs/neovim.md](docs/neovim.md).

## Kitty

### Pestañas

| Teclas | Acción |
|---|---|
| `Cmd+T` | Nueva pestaña en el directorio actual |
| `Cmd+1` … `Cmd+9` | Ir a la pestaña 1–9 |
| `Cmd+Shift+]` / `Cmd+Shift+[` | Pestaña siguiente / anterior (por defecto de Kitty) |
| `Cmd+W` | Cerrar la **pestaña** completa, con todos sus paneles (Close Tab, por defecto de Kitty) |
| `Ctrl+Shift+W` | Cerrar solo el **panel** enfocado (Close Window) |
| `Cmd+Enter` | Abrir una **nueva ventana** (panel) dentro del tab (New Window) |
| `Cmd+Option+S` | Guardar las pestañas abiertas como sesión. Escribe `default.conf` cuando lo pida para que se restauren al siguiente arranque |

### Copiar y pegar

| Teclas | Acción |
|---|---|
| Seleccionar con el ratón | Copia al portapapeles automáticamente (`copy_on_select clipboard`); pega con `Cmd+V` |
| `Shift` + arrastrar | Selecciona dentro de Neovim o gitui, que capturan el ratón; también copia al soltar |
| Doble clic / triple clic | Selecciona una palabra / una línea entera |

### Paneles

| Teclas | Acción |
|---|---|
| `Cmd+D` | Dividir en vertical (panel nuevo a la derecha, mismo directorio) |
| `Cmd+Shift+D` | Dividir en horizontal (panel nuevo abajo, mismo directorio) |
| `Cmd+Enter` | Ventana nueva en el layout, en el mismo directorio del panel con foco |
| `Cmd+Option+←` / `→` / `↑` / `↓` | Enfocar el panel en esa dirección |
| `Cmd+]` / `Cmd+[` | Panel siguiente / anterior, cíclico (por defecto de Kitty) |
| `Cmd+Shift+Enter` | Alternar el layout `stack`: amplía el panel enfocado a pantalla completa; otra vez para volver a los paneles |
| `Cmd+Option+R` o `Cmd+R` (`start_resizing_window`) | Redimensionar el panel enfocado de forma interactiva: `W` más ancho, `N` más estrecho, `T` más alto, `S` más bajo, `R` restablecer, `Esc` o `Q` para salir; con `Ctrl` pulsado el paso es doble. `Cmd+R` y `Ctrl+Shift+R` son las teclas por defecto de Kitty; `Cmd+Option+R` es la tecla extra de este repo (`Cmd+Shift+R` es el overlay de revisión). Alternativa rápida: `Cmd+Shift+Enter` (zoom) |
| Clic y arrastrar | Enfocar un panel con el ratón; arrastrar el borde entre paneles lo redimensiona |

### Ayudantes de git y Claude Code

| Teclas | Acción |
|---|---|
| `Cmd+G` | Abrir **gitui** en un panel a la derecha, en el proyecto actual |
| `Cmd+Shift+G` | Nueva pestaña ya dividida: shell a la izquierda, gitui a la derecha |
| `Cmd+Shift+R` | **Overlay de revisión**: gitui a pantalla completa sobre tu trabajo; `q` te devuelve exactamente donde estabas |
| `Cmd+E` | Abrir **Neovim** en un panel a la derecha con el árbol del proyecto actual (`:q` lo cierra) |
| `Cmd+Option+E` | Abrir **Neovim** a pantalla completa (overlay) con el árbol del proyecto; `:q` te devuelve donde estabas |
| `Cmd+Shift+C` | **Selector de sesiones de Claude Code** de todos los proyectos (ver teclas de fzf más abajo). `Enter` abre la sesión en una pestaña nueva, en el directorio de su proyecto |
| `Cmd+Shift+E` | Copiar una referencia `@ruta#L42`: Kitty resalta cada `ruta:línea` en pantalla, pulsa la letra mostrada y pégala en el prompt de Claude Code |
| `Cmd+F` | Buscar en el historial como en iTerm: los resultados se resaltan mientras escribes; `↑`/`↓` saltan entre coincidencias, `Tab` alterna texto/regex, `Enter` cierra y deja la posición, `Esc` cierra y vuelve al final |
| Atajo global (lo eliges tú) | Terminal de acceso rápido estilo "Hotkey Window" de iTerm: baja desde arriba y se oculta al hacer clic fuera. Ábrela una vez con `kitten quick-access-terminal` y asigna la tecla en Ajustes del Sistema → Teclado → Atajos de teclado → Servicios → General → "Quick access to kitty" |

Si gitui o el selector no están instalados, el panel muestra un aviso y espera una tecla en
lugar de desaparecer (`bin/kitty-run`).

## fzf (dentro del selector de sesiones)

| Teclas | Acción |
|---|---|
| Escribir | Filtra en vivo por proyecto, rama o palabras del primer prompt |
| `↑` / `↓` (o `Ctrl+K` / `Ctrl+J`) | Mover el cursor |
| `Enter` | Abrir la sesión seleccionada |
| `Esc` o `Ctrl+C` | Cerrar el selector sin hacer nada |

El panel de vista previa muestra el directorio, el id de la sesión y los tres primeros prompts.

## gitui (teclas por defecto)

| Teclas | Acción |
|---|---|
| `h` | Ayuda contextual: la lista completa para la pantalla actual |
| `1` … `5` | Pestañas: Status, Log, Files, Stashing, Stashes |
| `Tab` / `Shift+Tab` | Moverse entre los paneles de una pestaña (p. ej. sin stage ↔ con stage ↔ diff) |
| `↑` / `↓` | Mover (`h j k l` no vienen activados); `PageUp` / `PageDown` desplazan el diff |
| `Enter` | Añadir / quitar del stage el archivo seleccionado (o el *hunk*, dentro del diff) |
| `c` | Abrir el cuadro de commit (escribe el mensaje y confirma con `Ctrl+D`) |
| `Shift+D` | Descartar el archivo seleccionado (pide confirmación) |
| `d` | Descartar las líneas seleccionadas (solo dentro del diff) |
| `e` | Abrir el archivo seleccionado en `$EDITOR` (VS Code); al cerrar la pestaña vuelves a gitui |
| `q` | Salir (cierra el panel o el overlay) |

gitui se refresca solo cuando Claude Code escribe archivos (`--watcher`).

## Claude Code

| Teclas / comando | Acción |
|---|---|
| `/exit`, `Ctrl+D` o `Ctrl+C` dos veces | Salir de la sesión (queda guardada; retómala luego con `cs` o `Cmd+Shift+C`) |
| `claude --resume <id>` | Retomar una sesión por id (`cs` muestra los ids) |
| `Shift+Enter` | Nueva línea en el prompt (Kitty lo transmite de forma nativa) |

## Alias y funciones del shell

| Comando | Acción |
|---|---|
| `gu` | `gitui --watcher` en el directorio actual |
| `cs` | Selector de sesiones de Claude Code (igual que `Cmd+Shift+C`, en la ventana actual) |
| `f5` | Recargar la configuración de zsh |
| `ls` / `ll` / `lt` | Con `eza`: lista con colores e íconos / lista larga con estado de git / árbol de dos niveles |
| `cat` / `man` | Con `bat`: archivos y páginas de manual con colores de sintaxis |
| `python` | `python3` |
| `rspec …` | `bundle exec rspec` con el tracing de Datadog desactivado |
| `prdkube` / `stgkube` | Cambiar el contexto de kubectl a producción / staging (requiere `AWS_ACCOUNT_ID` en `zsh/local.zsh`) |
| `kpods` | `kubectl get pods` |
| `kstp <pod>` / `kstpsh <pod>` | Abrir un shell en el contenedor `stp` (bash / sh) |
| `kbash <pod>` / `ksh <pod>` | Abrir un shell en el contenedor por defecto (bash / sh) |
| `klogs <pod>` / `kdp <pod>` / `kde <pod>` | Logs / borrar / describir un pod |
| `kfallback <prefijo>` | Abrir un shell en el primer pod que coincida con el prefijo, probando `stp` bash → bash → sh |

## Neovim (LazyVim)

La tecla líder es `Espacio`; pulsarla y esperar muestra el menú de atajos (which-key). Lista de
atajos por defecto: https://www.lazyvim.org/keymaps. Configuración en `nvim/`.

| Teclas | Acción |
|---|---|
| `Espacio` (y esperar) | Menú de atajos (which-key) |
| `Espacio e` | Explorador de archivos |
| `Espacio Espacio` | Buscar archivos |
| `Espacio /` | Buscar texto en el proyecto (grep) |
| `K` | Documentación (hover) del símbolo bajo el cursor |
| `g d` | Ir a la definición |
| `Espacio c f` | Formatear |
| `Espacio c m` | Mason (gestor de servidores LSP y herramientas) |
| `Espacio l` | Lazy (gestor de plugins) |
| `Espacio q q` | Salir de todo |
| `:wq` / `:q!` | Guardar y salir / salir sin guardar |
| `:LazyExtras` | Activar extras de lenguajes (edita `nvim/lazyvim.json`) |

No uso lazygit: para git está gitui (`gu`, `Cmd+G`).

## Prompt (Powerlevel10k)

| Comando | Acción |
|---|---|
| `p10k configure` | Asistente interactivo; escribe en `zsh/p10k.zsh` dentro de este repo |
| `p10k reload` | Recargar la configuración del prompt en el shell actual |
