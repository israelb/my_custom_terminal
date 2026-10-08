# WSL2-only helpers. Loaded from zshrc only when $WSL_DISTRO_NAME is set, so it is inert
# on macOS and plain Linux. Nothing here runs an external command at load time.
#
# Engine executables are never hardcoded: set GODOT_EXE, BLENDER_EXE and UNITY_EXE in
# zsh/local.zsh (see local.zsh.example).

# Where Windows drives are mounted (/mnt/c, /mnt/d, ...). Overridable for tests.
typeset -g WSL_WINDOWS_MOUNT_ROOT="${WSL_WINDOWS_MOUNT_ROOT:-/mnt}"

# _wsl_on_windows_drive <dir>: true when <dir> is <root>/<single letter> or below it.
_wsl_on_windows_drive() {
  [[ $1 == "$WSL_WINDOWS_MOUNT_ROOT"/[a-zA-Z](|/*) ]]
}

# git: engine repos (Godot, Unity, Blender) live on Windows drives and must use Git for
# Windows for speed and consistent line endings and file modes. Repos in the WSL
# filesystem keep using WSL git. A plain `case`-style test on $PWD keeps this cheap.
git() {
  if _wsl_on_windows_drive "$PWD" && (( $+commands[git.exe] )); then
    git.exe "$@"
  else
    command git "$@"
  fi
}

# winpath / unixpath: wslpath wrappers taking arguments or, without any, stdin lines.
_wsl_convert() {
  local flag=$1 p; shift
  if (( $# )); then
    for p in "$@"; do wslpath "$flag" "$p" || return; done
  else
    while IFS= read -r p; do wslpath "$flag" "$p" || return; done
  fi
}
winpath()  { _wsl_convert -w "$@"; }
unixpath() { _wsl_convert -u "$@"; }

# open / clip: only defined when nothing equivalent already exists on PATH.
if (( ! $+commands[open] )); then
  open() {
    (( $# )) || set -- .
    if (( $+commands[wslview] )); then
      wslview "$@"
    else
      local a args=()
      for a in "$@"; do [[ -e $a ]] && args+=("$(wslpath -w "$a")") || args+=("$a"); done
      explorer.exe "${args[@]}"
    fi
  }
fi
if (( ! $+commands[clip] )); then
  clip() { clip.exe "$@"; }
fi

# _wsl_run_exe <VAR_NAME> <args...>: run the Windows executable named by $VAR_NAME,
# translating args that are existing paths into Windows form.
_wsl_run_exe() {
  local var=$1 exe a args=(); shift
  exe=${(P)var}
  if [[ -z $exe || ! -x $exe ]]; then
    print -u2 -r -- "$var is not set to an executable: export $var=<path to the .exe> in zsh/local.zsh"
    return 1
  fi
  for a in "$@"; do
    [[ -e $a ]] && args+=("$(wslpath -w "$a")") || args+=("$a")
  done
  "$exe" "${args[@]}"
}
godot()   { _wsl_run_exe GODOT_EXE "$@"; }
blender() { _wsl_run_exe BLENDER_EXE "$@"; }
unity()   { _wsl_run_exe UNITY_EXE "$@"; }
