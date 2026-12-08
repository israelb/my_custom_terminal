# Feature: install-component-menu
Objective: let people install only the components they use (zsh, kitty, gitui, nvim, git, bin) through an interactive menu, with an equivalent non-interactive flag for agents, CI and tests.
Branch: `feat/install-component-menu` (from `origin/main`). Delivery: `single-pr` (forecast about 350 authored lines). Test runner: `tests/run.sh` (zsh tests) plus shellcheck.

## Specs
- S1 Components. `install.sh` knows these components, each owning exactly the targets it links today:
  - `zsh`: `~/.zshenv`, `~/.zprofile`, `~/.zshrc`, and creating `zsh/local.zsh`.
  - `kitty`: `~/.config/kitty` (still skipped on WSL with the current note).
  - `gitui`: `~/.config/gitui`.
  - `nvim`: `~/.config/nvim`.
  - `git`: the `include.path` entry in `~/.gitconfig`.
  - `bin`: `~/.local/bin/kitty-run`, `~/.local/bin/claude-sessions`.
- S2 Non-interactive selection. `--only <list>` (comma-separated component names) installs, or with `--uninstall` removes, only those components. It combines with `--dry-run`. An unknown name exits 2 with an error naming it and the valid components, and changes nothing.
- S3 Default unchanged. Without `--only` and without the menu, `install.sh` links every component as today. The `--dry-run` output of the current flag combinations stays byte-identical, and every existing test stays green.
- S4 Interactive menu. User request: "hagamos un menu de instalacion" / "por componentes". The menu opens when `install.sh` runs with no arguments and stdin and stdout are both a terminal, or when `--menu` is passed. It lets the user toggle each component on or off (all on by default), choose the mode (install, preview with `--dry-run`, uninstall) and toggle `--with-tools`. Before acting, it prints the equivalent command (for example `./install.sh --only zsh,nvim --dry-run`) and asks for confirmation. Cancelling changes nothing and exits 0.
- S5 No hangs. Without a terminal (agents, CI, pipes) and without `--menu`, the script never prompts.
- S6 Shell. Plain bash with no new dependencies. It must run on the macOS system bash 3.2, so no associative arrays, `mapfile`, `${var,,}` or `read -i`, and no `gum`, `dialog`, `whiptail` or `fzf`, because the menu runs before `--with-tools` installs anything.
- S7 Docs. The `install.sh` usage header, README Quick start and the "For AI agents" section document `--only`, `--menu` and the component names. Agents use `--only`, never the menu.
- Assumption (not requested): `--with-tools` still installs every tool regardless of the selected components. Filtering tools per component is out of scope.

## Tasks
| ID | Specs | Route | Status | Commit |
|----|-------|-------|--------|--------|
| T1 | S1, S2, S3, S6 | inline | done (RED 11 fails -> GREEN; dry-run snapshots identical) | see git log |
| T2 | S4, S5, S6 | inline | done (RED 16 fails -> GREEN; shellcheck; snapshots identical) | see git log |
| T3 | S7 | inline | done (help RED -> GREEN) | see git log |

- T1 Component registry in `install.sh` and the `--only` flag for install and uninstall. RED tests in `tests/install.zsh`: `--only zsh,nvim --dry-run` plans only those links, an unknown name exits 2 and changes nothing, `--only git --uninstall` removes only the include. Keep existing assertions untouched.
- T2 Menu behind `--menu` or a TTY with no arguments. Tests drive `--menu` by piping answers to stdin: a selection runs the equivalent `--only` plan, cancel changes nothing, and with no arguments and no TTY it does not prompt.
- T3 Docs and help text (S7).

## Log
- L1 (2026-12-08, user, verbatim): "hagamos un menu de instalacion que te parece?"
- L2 (2026-12-08, user, verbatim): "por componentes, primero hagamos el plan con un odd... sera bueno usar shell?"
- L3 Analysis: `install.sh` is bash (`#!/usr/bin/env bash`). It links everything in `main()` (install.sh:322) with only mode flags. Tests run it hermetically against a throwaway HOME (tests/install.zsh). A TTY-only menu keeps agents and tests safe, and `--menu` makes the menu testable through stdin.
- L4 Branch `feat/install-component-menu` created from `origin/main` (41513b0) in the worktree `../my_custom_terminal-menu`.
- L5 T1: tests/install_only.zsh RED (11 fails) then GREEN. Dry-run snapshots (darwin, wsl, linux x `--dry-run`, `--dry-run --with-tools`, `--dry-run --uninstall`, backup timestamp normalized) are byte-identical to main. Runs on /bin/bash 3.2.57.
- L6 T2: tests/install_menu.zsh RED (16 fails) then GREEN. The menu reads one answer per line; end of input cancels. The TTY check uses macOS `script -q /dev/null`. SC2088 is disabled only on `component_label`, because the `~` there is display text.
- L7 T3: the `--help` assertion was RED, then the header and README were updated (`usage` now prints lines 2-19). Full suite and shellcheck pass.
- L8 Independent verifier: PASS on S1-S7, no blockers. Five advisories. Fixed three (RED then GREEN): `--only` with an empty name (`zsh,`, `,zsh`, `zsh,,nvim`) now exits 2; names are split with `read -a`, so a wildcard such as `z?h` is never globbed; the first help line mentions the menu. Kept as baseline behavior: the tools toggle has no effect in uninstall mode, and `--only kitty --uninstall` on WSL is silent.
- L9 Native RDD review of origin/main..a484cda (assess: high, `shell_process`). The user granted consent. Lenses: risk, readability, reliability. Approved and acknowledged (lineage review-ebcd388649edbdaf, authority burned); review-risk had no findings. Non-blocking follow-ups:
  - R2-001: the default component list is repeated as a literal.
  - R2-002: `run_menu` reuses the variable `i`.
  - R2-003: the empty `--only` guard relies on `set_only` exiting.
  - R2-004 / R3-001: the TTY test counts as a pass on non-macOS hosts.
  - R3-002: the `--menu --dry-run --uninstall` mode label says only "uninstall".
  - R3-003: a repeated `--only` keeps only the last list.
- Next: push the branch and open the PR (user decision); the follow-ups above are optional separate work.
