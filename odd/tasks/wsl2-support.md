# Feature: wsl2-support

## Objective
Make the dotfiles work on Windows through WSL2 (Ubuntu) with zsh, Windows Terminal as the
terminal, and interop with Windows-side Godot, Unity and Blender, without changing any
macOS behavior.

## Problem
- Everything outside the zsh modules assumes macOS/Homebrew: `install.sh` (brew only, fonts in
  `~/Library/Fonts`, kitty cask), `zsh/zprofile` (no Linuxbrew probe), `zsh/zshenv` (EDITOR
  candidates miss `/usr/bin/nvim`), `zsh/tools.zsh` (p10k only under Homebrew, nvm notice says
  "brew install nvm").
- There is no OS detection anywhere; macOS paths are safe only through existence guards.
- No WSL guidance: Windows project drives (`/mnt/c`, `/mnt/d`), `.exe` interop, git strategy
  for engine projects, `.wslconfig`, Windows Terminal profile.

## Scope (authorized)
- Repo root: `/Users/developer/src/personal/my_custom_terminal`, branch `feat/wsl2-support`.
- Edit `install.sh`, `zsh/*`, `tests/*`, `README.md`, add `docs/wsl2.md` and `windows-terminal/`.
- Do NOT modify files under `$HOME`; do NOT touch the kitty/iterm2/nvim/gitui content beyond
  what a task names. No push, PR or merge.

## Constraints
- macOS behavior is frozen: every existing test stays green and Darwin `--dry-run` output of
  `install.sh --with-tools` stays byte-identical (tests/install.zsh:81 greps it).
- `zsh/zshenv` runs no external commands (no `uname`); use `$OSTYPE` or file tests there.
- Artifacts in English; `docs/wsl2.md` is Spanish like the other guides in `docs/`.
- TDD: plain zsh tests under `tests/` via `tests/run.sh`, plus shellcheck. No Linux/WSL host
  here: Linux behavior is tested by injecting fake `OSTYPE`, `WSL_DISTRO_NAME`, PATH and HOME.
- README keeps the headings required by tests/docs.zsh.
- Delivery strategy: `single-pr` (personal repo that pushes straight to main; forecast about
  500 authored lines). RDD: user-owned switch, not toggled here.

## Tasks
- [x] T1 Runtime OS awareness: zprofile probes Linuxbrew, zshenv EDITOR candidates add
  `/usr/bin/nvim` and `~/.local/bin/nvim`, tools.zsh finds p10k in `~/powerlevel10k` or
  `$ZSH_CUSTOM/themes/powerlevel10k`, nvm notice names the right installer per OS (macOS text
  unchanged). Route: delegated writer. Checks: tests RED->GREEN, existing suite, shellcheck. Commit: be073de.
- [x] T2 install.sh: OS detection (darwin, wsl, linux), apt branch for `--with-tools` on
  Linux/WSL, fonts and kitty skipped on WSL with a note, Darwin dry-run unchanged.
  Route: delegated writer. Checks: tests/install.zsh RED->GREEN, dry-run with fake `uname`. Commits: d590720, follow-up fix below.
- [x] T3 `zsh/wsl.zsh`: WSL-only helpers loaded from zshrc when `WSL_DISTRO_NAME` is set
  (`open`/`explorer`, `clip`, `winpath`, `git` that uses `git.exe` under `/mnt/<drive>`,
  engine launchers by path override in `local.zsh`). Route: delegated writer.
  Checks: tests RED->GREEN with fake env, macOS shell unaffected. Commit: a845347.
- [ ] T4 Docs and Windows side: README "Windows (WSL2)" section, `docs/wsl2.md` (install,
  `.wslconfig` mirrored networking, project drives, git strategy, engine interop),
  `windows-terminal/` settings fragment. Route: delegated writer. Checks: tests/docs.zsh.

## Acceptance criteria
- `tests/run.sh` passes on macOS with all new tests.
- Darwin `install.sh --dry-run --with-tools` output identical to the baseline.
- Fake-WSL runs of install dry-run, zshenv, zprofile and `wsl.zsh` behave as documented.

## Progress / evidence
- Baseline: `tests/run.sh` all passed on `main` (c3cb3a9) before any change.
- Explorer map: macOS assumptions by file, install.sh structure and affected tests recorded in
  this session; key constraint list is under Constraints above.

### T1
- Commit: be073de. Route: delegated writer (5 files, 96+/7-).
- RED: 6 failures in new tests/os_runtime.zsh (linuxbrew probe, EDITOR order, 3 p10k locations,
  non-darwin nvm notice). GREEN: 12 assertions pass; `tests/run.sh` all passed incl. shellcheck
  (parent spot check re-run).
- Decisions: tests/nvm.zsh injects `OSTYPE=darwin24.0` so the macOS text assertion is host-independent;
  EDITOR order asserted on the literal candidate line (fixed paths cannot be sandboxed).

### T2
- Commits: d590720 (install.sh + tests, 178+/5-), then `fix(tests)` for the secrets.zsh guard. Route: delegated writer.
- RED: 24 FAIL in new tests/install_os.zsh (wsl/linux assertions); darwin assertions were already green.
  GREEN: 0 FAIL, suite green after the follow-up.
- Defect found by the parent spot check: the writer reported all green, but `tests/secrets.zsh` only scans
  git-tracked files, so the untracked `install_os.zsh` was not checked until commit; it flagged adjacent
  quoted literals at line 14. Fixed with a heredoc. Lesson: run the suite again after committing new tests.
- Darwin byte-identity: `--dry-run`, `--dry-run --with-tools`, `--dry-run --uninstall` re-captured by the
  parent and diffed against the pre-change capture: identical.
- Not verified: a real apt run and `/proc/version` autodetect (no Linux host); `DOTFILES_OS` override covers tests.
- Decisions: `DOTFILES_OS=darwin|wsl|linux` override (invalid value exits 2); apt neovim may be too old for LazyVim,
  so a `note:` is printed; powerlevel10k cloned to `~/powerlevel10k`; eza/gitui/git-delta/tree-sitter-cli get a `note:`.

### T3
- Commit: a845347 (4 files, 177+). Route: delegated writer.
- RED: 16 FAIL against an empty zsh/wsl.zsh in new tests/wsl.zsh. GREEN: full suite green after commit
  (parent re-ran it; guards that scan tracked files now cover the new files).
- macOS safety: tests source the real zshrc without WSL_DISTRO_NAME and assert git/open/godot/winpath are undefined.
- Decisions: loader is one guarded line in zshrc before local.zsh; `git` routes to `git.exe` under
  `$WSL_WINDOWS_MOUNT_ROOT/<letter>` (default /mnt); engine launchers read GODOT_EXE, BLENDER_EXE, UNITY_EXE at call time.
- Not verified: real WSL host (wslpath, wslview, explorer.exe, git.exe); everything ran against fakes.

## Next step
T4.
