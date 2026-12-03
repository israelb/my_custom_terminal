# Guía de gitui

gitui es un cliente de git en la terminal: muestra los cambios, los diffs y el historial, y
permite hacer *stage* y commit sin escribir comandos. Aquí se usa sobre todo para **revisar lo
que cambió Claude Code** antes de hacer commit.

Las teclas de esta guía son las de fábrica y están verificadas contra
[`key_list.rs`](https://raw.githubusercontent.com/gitui-org/gitui/master/src/keys/key_list.rs).
Dentro de gitui, `h` abre la ayuda con la lista completa de la pantalla actual.

## Cómo abrirlo

| Desde | Cómo |
|---|---|
| Kitty, panel a la derecha | `Cmd+G` (en el proyecto actual) |
| Kitty, pestaña nueva ya dividida | `Cmd+Shift+G` (shell a la izquierda, gitui a la derecha) |
| Kitty, overlay a pantalla completa | `Cmd+Shift+R`; al salir con `q` vuelves exactamente donde estabas |
| Cualquier shell | `gu` (equivale a `gitui --watcher`) |

`--watcher` hace que gitui se refresque solo cuando se escriben archivos.

## Las 5 pestañas

Cambia de pestaña con `1` … `5`.

| Tecla | Pestaña | Qué hay |
|---|---|---|
| `1` | Status | Archivos sin stage, archivos con stage y el diff del archivo seleccionado |
| `2` | Log | Historial de commits; `f` busca, `Espacio` marca commits, `Shift+C` compara |
| `3` | Files | Árbol de archivos del repo en `HEAD`; `Shift+B` muestra el *blame* |
| `4` | Stashing | Guardar cambios en un stash (`s`) |
| `5` | Stashes | Lista de stashes: `a` aplica, `Shift+D` borra |

## Flujo típico: revisar lo que cambió Claude Code

1. Abre gitui (`Cmd+Shift+R` es lo más cómodo). Estás en **Status** (`1`).
2. Lo nuevo aparece como archivo sin seguimiento (*untracked*) y lo modificado como
   *modified*, con el diff a la derecha. Muévete con `↑` / `↓`.
3. Pasa el foco al diff con `→` (o `Tab`) y lee. `PageUp` / `PageDown` desplazan.
4. Haz *stage* de lo que apruebas:
   - un archivo entero: `Enter` sobre el archivo (otra vez para quitarlo del stage);
   - todo: `a`;
   - un *hunk*: dentro del diff, `Enter`; `n` / `p` saltan al siguiente / anterior *hunk*;
   - líneas sueltas: en el diff, selecciona con `Shift+↑` / `Shift+↓` y pulsa `s`.
5. ¿Algo no te gusta? `e` abre el archivo en `$EDITOR` (VS Code); al cerrar la pestaña vuelves a
   gitui. Para tirar un cambio: `Shift+D` descarta el archivo seleccionado (pide confirmación).
6. Commit: `c` abre el cuadro del mensaje, escribe el mensaje y confirma con `Ctrl+d`.
   (`c` solo **abre** el cuadro; `Ctrl+d` es la tecla `commit` que lo confirma.
   `Enter` dentro del cuadro inserta un salto de línea.)
7. `p` hace push; en Status, `f` hace pull y `Shift+F` hace fetch.

## Teclas principales

| Teclas | Acción |
|---|---|
| `1` … `5` | Ir a la pestaña |
| `Tab` / `Shift+Tab` | Cambiar el foco entre los paneles de la pestaña |
| `←` `→` `↑` `↓` | Moverse (el estándar no incluye `h j k l`, ver más abajo) |
| `Enter` | Stage / unstage del archivo (o del *hunk* en el diff) |
| `a` | Stage de todo (Status) |
| `Shift+D` | Descartar el archivo seleccionado (Status) |
| `d` | Descartar las líneas seleccionadas (solo en el diff) |
| `c` | Abrir el cuadro de commit |
| `Ctrl+d` | Confirmar el commit |
| `Ctrl+e` | Escribir el mensaje en `$EDITOR` en lugar del cuadro |
| `e` | Editar el archivo seleccionado en `$EDITOR` |
| `f` | En Status: pull; en Files: buscar archivo (`file_find`); en Log: buscar commits |
| `Shift+F` | En Status: fetch; en Log: abrir el árbol de archivos del commit seleccionado (`open_file_tree`) |
| `p` / `Shift+P` | Push / push forzado; en el diff, `p` es el *hunk* anterior |
| `n` | Siguiente *hunk* (en el diff) |
| `s` | En el diff: stage de las líneas seleccionadas; en Stashing: guardar stash |
| `Shift+B` | Blame del archivo |
| `y` | Copiar al portapapeles (hash, ruta…) |
| `w` | Alterna el foco entre las dos listas de Status (sin stage ↔ con stage) |
| `o` | Opciones |
| `h` | Ayuda |
| `Esc` | Cerrar un popup |
| `q` | Salir (cierra el panel o el overlay) |

Algunas teclas se repiten con significados distintos (`f`, `p`, `s`, `Shift+F`): gitui decide
según la pestaña o el panel enfocado, y la barra inferior muestra siempre lo que hace cada
tecla en ese momento.

## Ancho de las columnas

gitui **no permite redimensionar sus paneles**: no existe ninguna tecla ni opción para ello
(no hay nada parecido en `key_list.rs`; el reparto entre lista y diff está fijo en el código).
Alternativas:

- **Agranda el panel de Kitty donde vive gitui.** Con `Cmd+Option+R` (o `Cmd+R`) entras al modo
  de redimensionado de Kitty; ver la tabla *Paneles* de `KEYS.md`.
- **Ábrelo a pantalla completa** con `Cmd+Shift+R` (overlay), o amplía el panel con
  `Cmd+Shift+Enter`.
- Dentro de gitui, `Tab` cambia el foco entre el árbol y el diff, de modo que puedes leer el
  diff sin necesidad de ensanchar nada.

## Tema

`gitui/theme.ron` solo cambia los campos que difieren del tema por defecto. El motivo: gitui
pinta la barra de comandos inferior con colores ANSI con nombre (blanco sobre azul), y con la
paleta Catppuccin Mocha de Kitty el azul ANSI es un `#89b4fa` claro, así que la barra quedaba
ilegible. Los colores usados son los de Catppuccin Mocha. Formato de los campos:
https://github.com/gitui-org/gitui/blob/master/THEMES.md

## Cambiar las teclas

gitui lee `~/.config/gitui/key_bindings.ron`. La carpeta `gitui/` de este repo está enlazada
en `~/.config/gitui`, así que el archivo se crea en `gitui/key_bindings.ron`. **Todavía no
existe**: se usan las teclas de fábrica. Ejemplo oficial
([KEY_CONFIG.md](https://raw.githubusercontent.com/gitui-org/gitui/master/KEY_CONFIG.md)),
que da `h j k l` para moverse, `F1` para la ayuda y `Shift+U` para descartar:

```ron
(
    move_left: Some(( code: Char('h'), modifiers: "")),
    move_right: Some(( code: Char('l'), modifiers: "")),
    move_up: Some(( code: Char('k'), modifiers: "")),
    move_down: Some(( code: Char('j'), modifiers: "")),
    open_help: Some(( code: F(1), modifiers: "")),
    status_reset_item: Some(( code: Char('U'), modifiers: "SHIFT")),
)
```

Hay también una configuración completa estilo vim (`vim_style_key_config.ron`) en el
repositorio de gitui. Los nombres de las teclas configurables están en `key_list.rs`.
