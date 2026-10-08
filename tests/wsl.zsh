# WSL-only helpers (zsh/wsl.zsh): inert elsewhere, routed correctly under a faked WSL.
source "${0:A:h}/_lib.zsh"

require_files "$REPO"/zsh/{wsl.zsh,zshrc}

ZSH_BIN=${commands[zsh]:-/bin/zsh}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/zsh-wsl.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fake="$tmp/bin"; win="$tmp/mnt"; wsl="$tmp/home"
mkdir -p "$fake" "$win/c/game" "$win/wsl" "$wsl/repo" "$tmp/cache"
: > "$win/c/game/project.godot"

# Fake Windows executables: each one records how it was called.
mk() { # mk <name> <body...>
  local name=$1; shift
  print -r -- "#!/bin/sh" > "$fake/$name"
  print -r -- "$@" >> "$fake/$name"
  chmod +x "$fake/$name"
}
mk git.exe 'echo "git.exe $*"; exit ${GITEXE_STATUS:-0}'
mk git 'echo "wsl-git $*"; exit ${GIT_STATUS:-0}'
mk wslpath 'echo "WIN:$2"'
mk explorer.exe 'echo "explorer $*"'
mk wslview 'echo "wslview $*"'
mk clip.exe 'echo clip-called'
mk fake-engine.exe 'echo "engine $*"'

# run_wsl <path> <script>: source wsl.zsh under a faked WSL with a controlled PATH.
run_wsl() {
  env -i HOME="$wsl" PATH="$1" TERM=dumb WSL_DISTRO_NAME=Ubuntu WSL_WINDOWS_MOUNT_ROOT="$win" \
    GODOT_EXE="$fake/fake-engine.exe" BLENDER_EXE="$tmp/missing.exe" \
    $ZSH_BIN -f -c "source '$REPO/zsh/wsl.zsh'; $2" 2>&1
}

# (a) macOS / plain Linux safety: zshrc must not load the module without WSL_DISTRO_NAME.
out=$(env -i HOME="$wsl" PATH="$fake:/usr/bin:/bin" TERM=dumb XDG_CACHE_HOME="$tmp/cache" \
  $ZSH_BIN -f -c "source '$REPO/zsh/zshrc'; print -r -- \"git=\$+functions[git] godot=\$+functions[godot] open=\$+functions[open] winpath=\$+functions[winpath]\"" 2>/dev/null | tail -1)
[[ $out == "git=0 godot=0 open=0 winpath=0" ]] && pass "no WSL functions without WSL_DISTRO_NAME" || fail "no WSL functions without WSL_DISTRO_NAME" "$out"

# (b) with WSL_DISTRO_NAME set, zshrc loads the module.
out=$(env -i HOME="$wsl" PATH="$fake:/usr/bin:/bin" TERM=dumb XDG_CACHE_HOME="$tmp/cache" WSL_DISTRO_NAME=Ubuntu \
  $ZSH_BIN -f -c "source '$REPO/zsh/zshrc'; print -r -- \"git=\$+functions[git] godot=\$+functions[godot] winpath=\$+functions[winpath]\"" 2>/dev/null | tail -1)
[[ $out == "git=1 godot=1 winpath=1" ]] && pass "zshrc loads wsl.zsh under WSL_DISTRO_NAME" || fail "zshrc loads wsl.zsh under WSL_DISTRO_NAME" "$out"

# (c) git routing.
out=$(run_wsl "$fake" "_wsl_on_windows_drive $win/c/game && print yes")
[[ $out == yes ]] && pass "drive helper matches <root>/c/dir" || fail "drive helper matches <root>/c/dir" "$out"
out=$(run_wsl "$fake" "_wsl_on_windows_drive $win/c && print yes")
[[ $out == yes ]] && pass "drive helper matches <root>/c" || fail "drive helper matches <root>/c" "$out"
out=$(run_wsl "$fake" "_wsl_on_windows_drive $win/wsl/x || print no")
[[ $out == no ]] && pass "drive helper rejects multi-letter mounts" || fail "drive helper rejects multi-letter mounts" "$out"
out=$(run_wsl "$fake" "_wsl_on_windows_drive $wsl/repo || print no")
[[ $out == no ]] && pass "drive helper rejects the WSL filesystem" || fail "drive helper rejects the WSL filesystem" "$out"

out=$(run_wsl "$fake" "cd $win/c/game && git status -s")
[[ $out == "git.exe status -s" ]] && pass "git uses git.exe on a Windows drive" || fail "git uses git.exe on a Windows drive" "$out"
out=$(run_wsl "$fake" "cd $wsl/repo && git status -s")
[[ $out == "wsl-git status -s" ]] && pass "git uses WSL git in the WSL filesystem" || fail "git uses WSL git in the WSL filesystem" "$out"
d="$tmp/nogitexe"; mkdir -p "$d"; cp "$fake/git" "$d/git"
out=$(run_wsl "$d" "cd $win/c/game && git log")
[[ $out == "wsl-git log" ]] && pass "git falls back to WSL git without git.exe" || fail "git falls back to WSL git without git.exe" "$out"
out=$(env -i HOME="$wsl" PATH="$fake" WSL_DISTRO_NAME=Ubuntu WSL_WINDOWS_MOUNT_ROOT="$win" GITEXE_STATUS=3 \
  $ZSH_BIN -f -c "source '$REPO/zsh/wsl.zsh'; cd $win/c/game; git x >/dev/null; print \$?")
[[ $out == 3 ]] && pass "git.exe exit status preserved" || fail "git.exe exit status preserved" "$out"
out=$(env -i HOME="$wsl" PATH="$fake" WSL_DISTRO_NAME=Ubuntu WSL_WINDOWS_MOUNT_ROOT="$win" GIT_STATUS=4 \
  $ZSH_BIN -f -c "source '$REPO/zsh/wsl.zsh'; cd $wsl/repo; git x >/dev/null; print \$?")
[[ $out == 4 ]] && pass "WSL git exit status preserved" || fail "WSL git exit status preserved" "$out"

# (d) engine launchers.
out=$(run_wsl "$fake" "cd $win/c/game && godot --path project.godot --verbose")
[[ $out == "engine --path WIN:project.godot --verbose" ]] && pass "godot translates existing path args with wslpath" || fail "godot translates existing path args with wslpath" "$out"
out=$(run_wsl "$fake" "cd $tmp && unity -x")
[[ $out == *UNITY_EXE* && $out == *local.zsh* && $(print -r -- "$out" | wc -l) -eq 1 ]] && pass "unity errors in one line naming UNITY_EXE" || fail "unity errors in one line naming UNITY_EXE" "$out"
out=$(run_wsl "$fake" "blender; print \$?")
[[ $out == *BLENDER_EXE* && $out == *1 ]] && pass "blender errors when not executable and returns 1" || fail "blender errors when not executable and returns 1" "$out"

# winpath / unixpath, args and stdin.
out=$(run_wsl "$fake" "winpath /a/b")
[[ $out == "WIN:/a/b" ]] && pass "winpath takes an argument" || fail "winpath takes an argument" "$out"
out=$(run_wsl "$fake" "print -r -- /x/y | winpath")
[[ $out == "WIN:/x/y" ]] && pass "winpath reads stdin" || fail "winpath reads stdin" "$out"
out=$(run_wsl "$fake" "unixpath 'C:/z'")
[[ $out == "WIN:C:/z" ]] && pass "unixpath takes an argument" || fail "unixpath takes an argument" "$out"

# open / clip: only defined when nothing equivalent is on PATH.
out=$(run_wsl "$tmp/bin" "open /q")
[[ $out == "wslview /q" ]] && pass "open prefers wslview" || fail "open prefers wslview" "$out"
d="$tmp/noview"; mkdir -p "$d"; cp "$fake/explorer.exe" "$fake/wslpath" "$d/"
out=$(run_wsl "$d" "open /q")
[[ $out == "explorer WIN:/q" || $out == "explorer /q" ]] && pass "open falls back to explorer.exe" || fail "open falls back to explorer.exe" "$out"
out=$(run_wsl "$fake" "print x | clip")
[[ $out == clip-called ]] && pass "clip passes through to clip.exe" || fail "clip passes through to clip.exe" "$out"
d="$tmp/hasopen"; mkdir -p "$d"; cp "$fake/wslview" "$d/"; print '#!/bin/sh' > "$d/open"; chmod +x "$d/open"
out=$(run_wsl "$d" "print \$+functions[open]")
[[ $out == 0 ]] && pass "open is not defined when open exists on PATH" || fail "open is not defined when open exists on PATH" "$out"

finish
