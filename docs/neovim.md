# Guía de Neovim (LazyVim)

## Qué es LazyVim y cómo está instalado aquí

[LazyVim](https://www.lazyvim.org) es una configuración de Neovim ya armada: plugins, atajos y
un menú de ayuda (which-key) listos para usar. Aquí se instala así:

- El directorio `nvim/` de este repo se enlaza en `~/.config/nvim` (lo hace `install.sh`).
- `nvim/lazy-lock.json` fija la versión exacta de cada plugin; `:Lazy` los actualiza y el
  archivo cambia con ellos.
- Los lenguajes se activan como *extras* en `nvim/lazyvim.json` (ruby, typescript, python,
  json, yaml, docker, markdown). `:LazyExtras` los gestiona y reescribe ese archivo.
- Treesitter (resaltado de sintaxis) lista sus parsers en `nvim/lua/plugins/treesitter.lua`.
- Los servidores LSP y herramientas se instalan con Mason (`:Mason`).
- El tema es Catppuccin Mocha (`nvim/lua/plugins/ui.lua`), igual que Kitty.

## Abrir Neovim desde Kitty

| Teclas | Acción |
|---|---|
| `Cmd+E` | Neovim en un panel a la derecha, con el árbol del proyecto actual abierto |
| `Cmd+Option+E` | Neovim a pantalla completa (overlay) con el árbol del proyecto; al salir con `:q` vuelves exactamente donde estabas |
| `e` en gitui | Abre el archivo seleccionado en Neovim |

Ambos atajos lanzan `nvim .`: al abrir un directorio, el explorador de snacks lo toma (`replace_netrw = true`) y ves el árbol del proyecto. Si abres `nvim` sin argumentos desde la terminal verás la pantalla de inicio de LazyVim (`f` busca archivos, `r` recientes); el árbol se abre con `Espacio e`.

## Primeros pasos

| Tecla | Acción |
|---|---|
| `i` / `Esc` | Entrar a modo insertar (escribir) / volver a modo normal |
| `v` | Modo visual (seleccionar) |
| `:w` / `Ctrl+s` | Guardar |
| `:q` | Salir |
| `:wq` | Guardar y salir |
| `:q!` | Salir sin guardar |
| `u` / `Ctrl+r` | Deshacer / rehacer |
| `y` / `p` / `d` | Copiar / pegar / cortar (`yy`, `dd` actúan sobre la línea) |

Neovim arranca en **modo normal**: las letras son comandos, no texto. Si algo raro pasa,
`Esc` y vuelves a un estado conocido.

## Qué hace `q` (y por qué "se cierra y ya no responde")

`q` **no es un atajo global para salir**. Su efecto depende de la ventana en la que estés:

| Dónde estás | Qué pasa con `q` |
|---|---|
| Explorador de archivos (`Espacio e`) | **Cierra el explorador** (su lista de archivos). |
| Ayuda (`:help`), lista de errores (`:copen`), notificaciones, `:checkhealth`, `:Lazy` | Cierra esa ventana y borra su buffer. |
| Un archivo normal (código, markdown) | **No cierra nada.** `q` inicia o detiene la grabación de una macro: verás `recording @q` abajo. |

Por eso el caso típico es este: pulsas `q` en el explorador, se cierra, y el foco queda en un
archivo normal. Ahí `q` ya no hace lo que esperas (si lo pulsas, empieza a grabar una macro).
Esto no es un fallo: es el comportamiento de cada ventana.

**Para salir de verdad usa siempre:**

- `:q` cierra la ventana actual. Si es la última, sale de Neovim (avisa si hay cambios sin guardar).
- `:qa` cierra todo. `:wqa` guarda todo y cierra. `:qa!` cierra sin guardar.
- `Espacio q q` cierra LazyVim entero (sin guardar avisa igual).

**Para cerrar solo el explorador** sin tocar el archivo: `Espacio e` (alterna). `q` también lo cierra.

**Grabar macros** (raro al principio): `q` + letra empieza, `q` termina. Ejemplo: `qa` …
acciones … `q`, y después `@a` repite. Si ves `recording @a`, estás grabando: pulsa `q`
para parar antes de hacer otra cosa.

## Teclas de LazyVim

Lista oficial: https://www.lazyvim.org/keymaps. La tecla líder es `Espacio`; pulsarla y
esperar muestra el menú which-key.

| Teclas | Acción |
|---|---|
| `Espacio` (esperar) | Menú de atajos (which-key) |
| `Espacio e` / `Espacio E` | Explorador de archivos (raíz del proyecto / directorio actual) |
| `Espacio Espacio` / `Espacio f f` | Buscar archivos |
| `Espacio /` / `Espacio s g` | Buscar texto en el proyecto (grep) |
| `Shift+h` / `Shift+l` | Buffer anterior / siguiente |
| `Espacio b d` | Cerrar el buffer actual (no la ventana) |
| `Ctrl+s` | Guardar |
| `Espacio q q` | Salir de todo (cierra LazyVim) |
| `Espacio -` / `Espacio \|` | Dividir hacia abajo / hacia la derecha |
| `Ctrl+h` `j` `k` `l` | Moverse entre paneles |
| `Ctrl+↑` `↓` `←` `→` | **Redimensionar** el panel (ver la sección siguiente) |
| `Espacio w d` | Cerrar el panel |
| `g d` | Ir a la definición |
| `g r` | Ver referencias |
| `K` | Documentación (hover) del símbolo |
| `Espacio c a` | Acciones de código |
| `Espacio c r` | Renombrar símbolo |
| `Espacio c f` | Formatear |
| `]d` / `[d` | Siguiente / anterior diagnóstico |
| `Espacio x x` | Lista de diagnósticos (Trouble) |
| `Ctrl+/` | Terminal flotante |
| `Espacio l` | Lazy (gestor de plugins) |

Comandos: `:LazyExtras` (activar extras), `:LazyHealth` (diagnóstico de la instalación),
`:Mason` (servidores LSP), `:TSInstall <lenguaje>` (instalar un parser de Treesitter).

**Git:** `Espacio g g` abre gitui solo si se activa el extra `lazyvim.plugins.extras.util.gitui`;
no está activado aquí y lazygit tampoco está instalado. Para git usa gitui: `gu` o
`Cmd+Shift+R` en Kitty (ver `docs/gitui.md`).

## Markdown

El extra `lazyvim.plugins.extras.lang.markdown` (activado en `nvim/lazyvim.json`) incluye dos
plugins, ya fijados en `nvim/lazy-lock.json`
(https://www.lazyvim.org/extras/lang/markdown):

| Plugin | Qué hace | Cómo se usa |
|---|---|---|
| `render-markdown.nvim` | Renderiza el Markdown dentro del buffer (encabezados, listas, tablas, bloques de código) | `Espacio u m` activa o desactiva el renderizado |
| `markdown-preview.nvim` | Vista previa en vivo en el navegador | `Espacio c p` (solo en archivos Markdown) la abre o la cierra; también `:MarkdownPreview` y `:MarkdownPreviewStop` |

`Espacio c p` ejecuta `:MarkdownPreviewToggle`, que alterna entre abrir y cerrar la vista previa.

## Git dentro de Neovim

LazyVim trae **gitsigns** (marcas en el margen) y los selectores de git de **snacks**.

**Bloques cambiados (gitsigns)** — las líneas añadidas, modificadas o borradas se marcan a la izquierda.

| Tecla | Acción |
|---|---|
| `]h` / `[h` | Siguiente / anterior bloque cambiado |
| `Espacio g h p` | Ver el cambio del bloque en línea |
| `Espacio g h s` / `Espacio g h r` | Hacer stage / descartar el bloque |
| `Espacio g h S` | Stage del archivo entero |
| `Espacio g h u` | Deshacer el stage del bloque |
| `Espacio g h b` | Blame de la línea (quién y en qué commit) |
| `Espacio g h d` | Diff del archivo frente a lo confirmado |

**Vistas del repositorio (snacks)**

| Tecla | Acción |
|---|---|
| `Espacio g s` | Git status: archivos cambiados con vista previa del diff |
| `Espacio g d` | Todos los bloques cambiados del repo |
| `Espacio g l` / `Espacio g f` | Historial del repo / del archivo actual |
| `Espacio g b` | Commit de la línea actual |
| `Espacio g c` | **Cambiar de rama** (atajo de este repo): eliges la rama, por ejemplo `main`, y `Enter` |

**Cuidado en el log (`Espacio g l`)**: `Enter` sobre un commit hace *checkout* de ese commit y te deja
en "detached HEAD" (sin rama). Para solo mirar, recorre la lista con las flechas (la vista previa
muestra el commit) y cierra con `Esc`. Si te pasa, vuelve con `Espacio g c` → `main`, o con
`:!git switch main`.

**Qué es "stage"**: marcar qué cambios entrarán en el próximo commit. Puedes elegir archivos enteros
o bloques sueltos; lo que no esté en stage sigue en tus archivos sin confirmar. Para escribir el
commit, gitui (`Cmd+G`) es lo más cómodo.

## Ancho del explorador y de los paneles

### Paneles

Los paneles de Neovim son ventanas normales y se redimensionan con `Ctrl+←` / `Ctrl+→`
(más estrecho / más ancho) y `Ctrl+↑` / `Ctrl+↓` (más bajo / más alto). Eso incluye la barra
lateral del explorador: es una ventana de Neovim más, así que con el foco en ella
`Ctrl+←/→` también la redimensiona (mientras tanto el ancho solo dura esa sesión).

### Explorador: qué explorador es y cómo fijar su ancho

Este config usa el explorador de **snacks.nvim**, no neo-tree: `nvim/lazy-lock.json` incluye
`snacks.nvim` y no incluye `neo-tree.nvim`, y `nvim/lazyvim.json` no activa el extra de
neo-tree. (LazyVim 14 y posteriores traen el explorador de snacks por defecto, que es el que
abre `Espacio e`.)

El explorador es un *picker* de snacks con el preset de layout `sidebar`, cuya definición es
(https://github.com/folke/snacks.nvim/blob/main/docs/picker.md):

```lua
layout = { backdrop = false, width = 40, min_width = 40, height = 0, position = "left", ... }
```

El ancho por defecto es 40 columnas. Se cambia en `nvim/lua/plugins/explorer.lua`
(opciones en `opts.picker.sources.explorer.layout`; ver
https://github.com/folke/snacks.nvim/blob/main/docs/explorer.md):

```lua
explorer = {
  layout = {
    layout = {
      width = 40,
      min_width = 40,
    },
  },
},
```

Cambia **los dos números**: `min_width` es un mínimo, y un `width` menor que él no tiene
efecto. Para poner el explorador a la derecha, descomenta la línea `position = "right"` de
ese mismo archivo. Reinicia Neovim para aplicar el cambio.

Si algún día se activa el extra de neo-tree, la opción equivalente es
`window = { width = N }` en su configuración.
