# Feature: dotfiles-portable-setup

## Objective
Back up the current zsh/iTerm2 configuration, then restructure it into a modular, fast,
portable dotfiles repo with an idempotent installer, tests, and a README.

## Problem
- Shell startup is 1.2–1.9 s (eager nvm, rbenv, 5 omz plugins, ngrok completion eval).
- PATH has 39 entries, 10 duplicated (no `typeset -U path`), plus dead entries
  (`~/Downloads/flutter/bin`, `postgresql@15`).
- Secrets and account identifiers live inline in `~/.zshrc` (commented creds, AWS account id,
  Postman mock UUID, GEMINI_API_KEY slot).
- Everything is in one 202-line `.zshrc`; nothing is portable to another machine.

## Scope (authorized)
- Repo root: `/Users/developer/src/personal/my_custom_terminal` (new git repo, branch `main`).
- Read `~/.zshrc`, `~/.zprofile`, `~/.zshenv`, iTerm2 prefs plist. Copy masked backups here.
- Do NOT modify any file under `$HOME` in this feature. Installation to `$HOME` happens only
  when the user runs `install.sh` explicitly.

## Constraints
- Secrets/identifiers must be masked in anything committed (backup included).
- Keep oh-my-zsh and current plugin set; behavior-preserving except for stale paths and speed.
- Artifacts in English. Idempotent installer (symlinks, backs up existing targets).
- TDD: enabled (session config, Strict TDD Mode). Runner: no bats installed → plain zsh test
  scripts under `tests/` run by `tests/run.sh`, plus `shellcheck` (installed) for bash scripts.
- Delivery strategy: `ask-on-risk` (default). RDD: user-owned switch, not toggled here.

## Tasks
- [x] T1 Backup: `backup/` with masked copies of `.zshrc`, `.zprofile`, `.zshenv`, iTerm2
      plist export (`plutil -convert xml1`), and `backup/MASKED.md` listing what was masked.
      Route: delegated writer. Checks: diff masked vs original shows only masked lines.
- [x] T2 Modular zsh: `zsh/{env,path,aliases,functions,tools,completion}.zsh`, thin
      `zshenv`/`zprofile`/`zshrc` loaders, `zsh/local.zsh.example` (gitignored `local.zsh` for
      secrets). PATH built via `typeset -U path`, existence-guarded entries, dead paths removed,
      nvm/rbenv lazy-loaded. Route: delegated writer. Checks: tests RED→GREEN.
- [x] T3 Tests: `tests/run.sh` running zsh scripts: syntax (`zsh -n`), no PATH duplicates,
      no dead PATH entries, aliases/functions defined, startup time budget, no secret patterns
      in tracked files; `shellcheck install.sh`. Route: delegated writer (same worker as T2).
- [x] T4 Installer + iTerm2: `install.sh` (idempotent symlinks with timestamped backup,
      `--with-tools` optional brew installs: starship, fzf, zoxide, eza, nerd font),
      `iterm2/` profile JSON + load instructions. Route: delegated writer.
- [x] T5 Docs: `README.md` (structure, install, adding a PATH entry, secrets via local.zsh,
      rollback from backup), `.gitignore`. Route: delegated writer.

- [x] T7 Powerlevel10k prompt: p10k as the prompt with instant prompt (`zsh/zshrc` top block,
      `quiet`), theme loaded from `$HOMEBREW_PREFIX/share/powerlevel10k/` only when present
      (robbyrussell fallback), repo-local lean config `zsh/p10k.zsh` (`POWERLEVEL9K_CONFIG_FILE`),
      `--with-tools` installs `powerlevel10k` + four MesloLGS NF fonts (only if missing; starship
      and the JetBrains cask removed), iTerm2 profile font `MesloLGS-NF-Regular 13`, README section.
      Route: delegated writer. Checks: `tests/prompt.zsh` RED->GREEN, iterm2/install tests extended,
      shellcheck, dry-run in a scratch HOME. Commit: a6fac52.

- [x] T8 Kitty + gitui + delta: `kitty/{kitty.conf,theme.conf,sessions/default.conf,README.md}` (Cmd+G gitui
      split, Cmd+Shift+G split project tab via `combine`, tab restore via `startup_session` + `save_as_session`),
      `git/gitconfig` (delta) added through an idempotent `include.path` entry, installer links
      `~/.config/kitty`, `--with-tools` adds gitui, git-delta and the kitty cask, `gu` alias, guarded PATH entry
      for kitty.app. Route: delegated writer. Checks: `tests/kitty.zsh`, `tests/git.zsh` RED->GREEN,
      install tests extended, shellcheck, dry-run in a scratch HOME. Commit: 191c1e1.

- [x] T9 Overlays and Claude Code session picker (ideas adapted from DenoBY/familiar): `bin/kitty-run` guard,
      `bin/claude-sessions` (fzf, `--list/--resolve/--preview`), `bin/` symlinked into `~/.local/bin` by
      `install.sh`, `Cmd+Shift+R` review overlay, `Cmd+Shift+C` sessions, `Cmd+Shift+E` copy `@path#Lline`,
      `Cmd+Alt+S` save session, `confirm_os_window_close -1`, socket-only remote control, `cs` alias.
      Route: delegated writer. Checks: `tests/kitty.zsh`, new `tests/claude_sessions.zsh`, `tests/install.zsh`
      RED->GREEN, shellcheck, dry-run in a scratch HOME. Commit: eb41d92.

- [x] T10 Fix `bin/claude-sessions` defects from the T9 native review. Route: delegated writer. Strict TDD:
      RED (4 FAIL: empty-branch alignment, `--list`/`--preview` ignoring `CLAUDE_SESSIONS_CACHE`, missing python3
      not reported) -> GREEN `bash tests/run.sh` all passed; `zsh -n bin/*`, shellcheck clean. Commit: 7bdddeb.
      - [x] R4-001 guard exits print to stderr and wait for a key on a TTY (same idiom as `kitty-run`, duplicated
        because install.sh links each script alone); non-TTY runs do not wait.
      - [x] R4-002/R2-001 one scan per run into a `mktemp` cache (removed by trap, and before `exec`), shared with
        fzf previews via `CLAUDE_SESSIONS_CACHE`.
      - [x] R3-001 `(@ps:\t:)` split keeps empty fields (empty `gitBranch` fixture).
      - [x] R4-004/R3-002 python3 guard. [x] R2-003 comments on MAX_LINES, MAX_PROMPTS, `<` filter.

- [x] T11 LazyVim as the Neovim config: `nvim/` (starter vendored, no submodule) with extras ruby, typescript,
      python, json, yaml, docker, markdown in `nvim/lazyvim.json`, `lua/plugins/treesitter.lua` (parsers for
      syntax highlighting), `lua/plugins/ui.lua` (Catppuccin Mocha); `install.sh` links `~/.config/nvim`,
      `BREW_FORMULAE += fd ripgrep tree-sitter-cli`, `--with-tools` runs `nvim --headless "+Lazy! sync" +qa`
      (guarded); README section and a Spanish KEYS.md section. Route: delegated writer (route trigger: 2+
      non-trivial files). Checks: new `tests/nvim.zsh`, extended `tests/install.zsh` and `tests/git.zsh`
      RED->GREEN, shellcheck, dry-run in a scratch HOME. Commit: ad12058.

- [x] T12 Spanish help guides and resizing: `docs/gitui.md`, `docs/neovim.md` (each with an "Ancho" section),
      linked from README and KEYS.md; KEYS.md Paneles row for `start_resizing_window`; `kitty.conf`
      `map cmd+alt+r start_resizing_window`; `nvim/lua/plugins/explorer.lua` (snacks explorer width example).
      Route: delegated writer. Checks: tests/docs.zsh, kitty.zsh, nvim.zsh RED->GREEN. Commits: 4179c36, 19c35a7.

- [ ] T6 Review follow-ups (non-blocking; none fixed yet):
      - R4-001 install.sh `--with-tools` failures swallowed by `&&` + `set -e`.
      - R2-001 startup median hard-coded to index 2 while RUNS=3.
      - R2-002/R1-002 secrets scan excludes `odd/` silently.
      - R2-003 `usage()` prints a magic line range (2-10).
      - R3-001 startup timed on a non-login shell; brew shellenv not exercised.
      - R3-002 tests depend on host state (omz, nvm, python3 path).
      - R3-004 `--uninstall --dry-run` misreports.
      - [x] R3-008 nvm stub ignores the `$NVM_DIR/nvm.sh` layout. Done in 401f9f7 (also resolves R2-005, repeated Homebrew prefix).
      - [x] R4-003 `confirm_os_window_close -1`, and [x] R4-005 `kitty-run` guard with message + key wait. Done in eb41d92 (T9).
      - Suggestions: R4-002, R2-004..R2-009, R3-003, R3-005..R3-007.

## Acceptance criteria
- `tests/run.sh` passes; `shellcheck install.sh` clean.
- Sourcing the new config in a clean `zsh` yields a PATH with no duplicates and no dead dirs.
- Startup time measured below current baseline (target < 0.6 s).
- `git grep` for masked patterns returns nothing.

## Progress / evidence
(fill per task: commit sha, test output)

### T1
- Commit: c8b7896 `chore(backup): add masked snapshots of zsh and iTerm2 config`
- Route: delegated writer. Check: `diff ~/.zshrc backup/zshrc` shows only lines 122-123, 172, 175-177, 198 (masked values). iTerm2 plist scanned: no emails/ids/keys.
- Strict TDD note: T1 is data capture; its check is the masked diff, and the automated secrets test is added in T3 (and run against T1 files then).

### T2
- Commit: 8084d9e `feat(zsh): split zshrc into modules with lazy nvm and unique guarded PATH`
- Tests were written first (see T3 commit) and run RED: `bash tests/run.sh` -> `RESULT: 5 test script(s) failed` (aliases/path/startup: `required file missing: zsh/...`; syntax: 10 FAIL lines; secrets: `local.zsh.example defines placeholders`).
- GREEN after implementation: `RESULT: all tests passed`; startup median 0.129 s vs baseline 1.130 s.
- Decisions: nvm lazy via `nvm` stub plus default node bin put on PATH directly (node/npm/npx/global npm bins need no stubs); rbenv kept eager with `--no-rehash` and a background `rbenv rehash` (a lazy rbenv was unnecessary: startup is far below budget, and eager preserves `rspec`/`be`/`bundle`). `be` is the omz bundler alias and is not redefined. Kube aliases read `${AWS_ACCOUNT_ID:?...}` at call time. Secret slots in `local.zsh.example` are commented placeholders so install.sh-created `local.zsh` never exports junk values.
- Route: delegated writer (this worker). Task spec listed `completion.zsh`; no completion code exists beyond tools (ngrok guard lives in tools.zsh), so no empty module was created.

### T3
- Commit: 6a099b8 `test: add zsh test suite for syntax, PATH, aliases, secrets and startup time`
- Tests: tests/{run.sh,_lib.zsh,syntax,path,aliases,secrets,startup}.zsh. Written before T2 implementation and run RED (see T2); GREEN: `bash tests/run.sh` -> `RESULT: all tests passed`.
- Mutation check: an untracked file containing the AWS id makes secrets.zsh fail (`FAIL secret patterns found`, `FAIL 12-digit ids found`).
- Test files hold shape patterns only (account-id digits, ARNs, emails, mock hosts, key prefixes, secret-named assignments); no literal secret value, not even split or encoded. A self-guard fails on adjacent quoted-literal concatenation in `tests/`. (Corrects the earlier split-string approach, which only defeated `git grep`.)
- Startup budget: 0.6 s (met; median 0.129 s). Baseline median 1.130 s.
- shellcheck of install.sh is wired into run.sh and activates once install.sh exists (T4).

### T4
- Commit: 77b76c5 `feat(install): add idempotent installer, iTerm2 profile and installer tests`
- RED first: tests/install.zsh and tests/iterm2.zsh -> `FAIL  required file missing: install.sh` / `iterm2/README.md`. A first GREEN attempt failed 3 assertions (symlink target compared as /tmp vs /private/tmp) - a test bug, fixed with `${tmp:A}`.
- GREEN: `bash tests/run.sh` -> `RESULT: all tests passed`; `shellcheck install.sh tests/run.sh` clean.
- Isolated install in a scratch fake HOME: dry-run changed nothing; real run created 3 symlinks + one backup dir holding the old .zshrc; second run printed `ok: ... already linked`, rc=0, still one backup dir.
- iTerm2: `plutil -convert json` is unreliable on this plist class of data, so profile.json was extracted with Python plistlib from the xml1 snapshot (80 keys, nothing dropped); Working Directory/Custom Directory/Guid/Name replaced. Dynamic Profile format; manual export documented too.

### T5
- RED: tests/docs.zsh -> `FAIL  required file missing: README.md`. GREEN: all 8 sections present, paths named in README exist, `RESULT: all tests passed`.
- Also fixed: tests/run.sh now forwards STARTUP_BUDGET through `env -i` (verified: budget=0.01 fails as expected).
- Final: startup median 0.140 s vs baseline 1.080 s (3 runs each).

### T7
- RED first: `tests/prompt.zsh` A (theme sourced, empty ZSH_THEME, repo config path, quiet instant prompt) and C (instant-prompt block first in zshrc) failed on the old code, plus `tests/iterm2.zsh` font assertion and the install test (powerlevel10k, 4 fonts, no starship).
- GREEN: `bash tests/run.sh` -> `RESULT: all tests passed`; `shellcheck install.sh tests/run.sh` clean; startup median 0.177 s (robbyrussell path; p10k not installed here).
- Finding: setting `POWERLEVEL9K_INSTANT_PROMPT=quiet` unconditionally made oh-my-zsh run its update check without a tty (+0.4 s, startup test near budget). Fix: `tools.zsh` unsets it in the no-p10k fallback; test B asserts it.
- Fonts: `https://github.com/romkatv/powerlevel10k-media/raw/master/<name>.ttf` (spaces as %20). Theme path from `brew info powerlevel10k` caveats: `/opt/homebrew/share/powerlevel10k/powerlevel10k.zsh-theme`. Nothing installed on this machine; `p10k configure` not run.
- Not verified here: real p10k rendering (the theme is absent), `p10k.zsh` is hand-written from p10k-lean parameter names.

### T8
- RED first: `tests/kitty.zsh` and `tests/git.zsh` -> `FAIL  required file missing: kitty/kitty.conf` / `git/gitconfig`; `tests/aliases.zsh` `FAIL  alias gu`; `tests/install.zsh` missing gitui/git-delta/cask kitty and no kitty link or include in the dry run.
- GREEN: `bash tests/run.sh` -> `RESULT: all tests passed`; `shellcheck install.sh tests/run.sh` clean. A first run exposed two test bugs (`git config --global` needs `--includes` to resolve the include; dry-run assertions ran after everything was already linked).
- Options verified against kitty `definition.py` and docs: `startup_session`, `save_as_session` (`--use-foreground-process`, `--base-dir`), `combine`, `launch --location=vsplit` (needs splits layout), `tab_bar_style powerline`, `macos_option_as_alt`, `confirm_os_window_close`, `macos_quit_when_last_window_closed`. gitui `--watcher` and `~/.config/gitui` confirmed in gitui `src/args.rs` / `KEY_CONFIG.md`. delta keys from https://dandavison.github.io/delta/get-started.html (`diff.colorMoved` is plain git, not on that page).
- Homebrew cask `kitty` installs `kitty.app` to /Applications and declares command wrappers only, so `zsh/path.zsh` appends `/Applications/kitty.app/Contents/MacOS` (guarded).
- Not verified here: the real Kitty UI (nothing installed), that `combine` + `launch --location=vsplit` lands gitui beside the shell in the new tab, session restore end to end, delta rendering.

## Native review (RDD) evidence
- Assessment on base `c8b7896`, committed-only: tier **high** (install.sh exec mode / process / shell). `review_due=true`.
- Lineage `review-5557b1cc88713e59`, 4 lenses (risk, resilience, readability, reliability), consent **granted** by user.
- Outcome: `correction_required` on R1-001 (CRITICAL, deterministic, introduced) → one bounded correction, forecast 140 / budget 200, actual 39 changed lines, commit `35126fd`.
- Targeted validation: **approved**. Acknowledged (`gentle-ai.review-acknowledged/v1`, action `acknowledged`). Reviewed boundary advanced to `35126fd`.
- Remaining findings are advisory/informational and tracked in T6.
- History rewritten with user authorization: `tests/secrets.zsh` replaced by the fixed blob in every commit that held the literals (`git rebase --root --exec`), reflog expired, `git gc --prune=now`; 0 unreachable objects. Verified: no adjacent-literal or standalone 12-digit pattern in any file of any commit. Pre-rewrite bundle kept outside the repo in the session scratchpad only.

### T11
- RED first: `tests/nvim.zsh` -> `FAIL  required file missing: nvim/init.lua`; `tests/install.zsh` -> `FAIL  dry-run plans the nvim link`, `FAIL  --with-tools plans the headless plugin sync`, `FAIL  --with-tools lists all packages: missing: fd ripgrep tree-sitter-cli`; `tests/git.zsh` -> `FAIL  ~/.config/nvim -> repo nvim/`.
- GREEN: `bash tests/run.sh` -> `RESULT: all tests passed` (nvim.zsh compiles all 7 Lua files with `nvim --headless -u NONE`, loadfile only); `shellcheck install.sh tests/run.sh` clean; `git grep -nE "'[^']*''[^']*'" -- tests/` empty. Dry-run in a scratch HOME prints the nvim link, `brew install fd|ripgrep|tree-sitter-cli` and `would: nvim --headless "+Lazy! sync" +qa`. `~/.config/nvim` still absent.
- Extras mechanism: `nvim/lazyvim.json` `extras` array of full module names (`lazyvim.plugins.extras.lang.<name>`), the file `:LazyExtras` maintains; LazyVim imports `"lazyvim.plugins.extras." .. extra` (https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/init.lua, https://www.lazyvim.org/extras). The starter itself ships no lazyvim.json (404), so the file was authored with `version`/`install_version` 8 (LazyVim's current json version).
- Finding: LazyVim's nvim-treesitter uses `branch = "main"`, which requires the `tree-sitter` CLI (0.26.1+) and a C compiler (https://github.com/nvim-treesitter/nvim-treesitter). `tree-sitter` was missing here, so `tree-sitter-cli` was added to `BREW_FORMULAE` (not in the original brief). Extras already add their own parsers (e.g. ruby); `treesitter.lua` follows the starter's `opts.ensure_installed` pattern (https://github.com/LazyVim/starter/blob/main/lua/plugins/example.lua).
- Headless sync form: `nvim --headless "+Lazy! sync" +qa` (https://lazy.folke.io/usage; the bang waits for completion).
- Keymaps listed in KEYS.md confirmed on https://www.lazyvim.org/keymaps: `<leader>e`, `<leader><space>`, `<leader>/`, `<leader>qq`, `K`, `gd`, `<leader>l`, `<leader>cm`, `<leader>cf`. The `<leader>gg` lazygit map is not in the core table, so it is not listed.
- Not verified (needs nvim with network): plugin download, Treesitter parser compilation, that `catppuccin-mocha` applies, `:LazyHealth`, the real headless sync.

### T12
- RED first: `tests/docs.zsh` -> `FAIL  required file missing: docs/gitui.md`; `tests/kitty.zsh` -> `FAIL  cmd+alt+r starts interactive window resize`; `tests/nvim.zsh` -> `FAIL  required file missing: nvim/lua/plugins/explorer.lua`. GREEN: `bash tests/run.sh` -> `RESULT: all tests passed`.
- Verified from source: gitui `key_list.rs` (help is `h`; no `j/k` by default; `c` opens the commit box, `Ctrl+d` confirms; `Shift+D` discards a file, `d` only diff lines; `w` toggles focus between the two Status lists; no pane-resize key). KEYS.md gitui table corrected accordingly.
- Explorer is snacks.nvim (lock has snacks, no neo-tree): `opts.picker.sources.explorer.layout.layout = { width = 40, min_width = 40 }` (sidebar preset, snacks `docs/picker.md`; `min_width` must change too).
- Kitty resize mode letters (kittens/resize_window/main.go; the docs only say "follow the on-screen instructions"): `w` wider, `n` narrower, `t` taller, `s` shorter, `r` reset, `Esc`/`q` quit, Ctrl = double step. `cmd+r` is already a macOS default.
- Not verified: Kitty and nvim UI not exercised; `Espacio g g` needs the `util.gitui` extra (not enabled).

## Native review (RDD) evidence — nvm layout notice (`401f9f7`)
- Assessment base `1318133`, committed-only: tier **high** (shell scripting in tests/nvm.zsh), 84 lines. Consent **granted**.
- Lineage `review-832f56a484b36ebc`, 4 lenses, **approved without correction**, acknowledged (`gentle-ai.review-acknowledged/v1`). Reviewed boundary advanced to `9f74fbb`.
- Advisory (informational, non-blocking; claims not retained after acknowledgement — re-inspect the locations when picking them up), add to T6:
  - WARNING R2-001 `zsh/tools.zsh:59-61`; WARNING R3-001 `zsh/tools.zsh:54`
  - SUGGESTION R1-001 `zsh/tools.zsh:51-53`; R2-002 `zsh/tools.zsh:51`; R2-003 `README.md:101-102`; R2-004 `odd/tasks/dotfiles-portable-setup.md:54`; R3-002 `zsh/tools.zsh:51`; R3-003 `zsh/tools.zsh:60`; R4-001 `zsh/tools.zsh:47-56`

## Native review (RDD) evidence — Powerlevel10k (`a6fac52`, `8451461`)
- Assessment base `9f74fbb`, committed-only: tier **high** (install.sh process/shell), 297 lines. Consent **granted**.
- Lineage `review-04582c81a8cc8f0d`, 4 lenses, **approved without correction**, acknowledged. Reviewed boundary advanced to `8451461`.
- Parent spot-check caught a red suite the writer had reported green (secrets self-guard false positive on `tests/prompt.zsh`); fixed in `8451461` before review.
- Advisory (informational, non-blocking) — add to T6:
  - WARNING R4-001 `install.sh:104` — font `curl -fsSL` has no `--connect-timeout/--max-time/--retry`; a stalled connection blocks silently.
  - WARNING R2-001 `zsh/zshrc:4-5` — `POWERLEVEL9K_INSTANT_PROMPT` owned by three files with contradictory comments (zshrc says harmless; tools.zsh unsets it because omz update check costs +0.4 s).
  - WARNING R3-001 `zsh/zshrc:6-8` — instant-prompt cache sourced even when the theme is no longer installed (stale cache after `brew uninstall powerlevel10k`).
  - WARNING R3-002 `tests/prompt.zsh:25` — loader stderr redirected to a file that is never inspected; errors while sourcing pass silently.
  - SUGGESTION R1-001 fonts downloaded from a mutable branch ref without checksum; R4-002 `--uninstall` does not remove downloaded fonts/brew formulae; R4-003 same stale-cache theme as R3-001; R4-004 `node_version` with lazy nvm (segment hidden until nvm loads — no-op, documented behavior); R2-002/R3-003 hard-coded `/opt/homebrew` fallback silently skips p10k on Intel/Linuxbrew when `HOMEBREW_PREFIX` is unset; R2-003 theme readability checked twice; R2-004 test C name overstates (ignores `typeset` lines); R2-005 "Next step" still mentions starship; R3-004 non-dry-run font download path untested.

### T9
- RED first: `tests/claude_sessions.zsh` -> `FAIL  required file missing: bin/claude-sessions`; `tests/install.zsh` -> `FAIL  dry-run plans the kitty-run link`, `FAIL  ~/.local/bin/kitty-run -> repo bin/kitty-run`; `tests/kitty.zsh` -> 11 FAIL (cmd+alt+s, cmd+shift+s still mapped, confirm -1, overlay/hints maps, kitty-run on cmd+g, socket-only, listen_on, alias cs); `tests/secrets.zsh` flagged a 12-digit `touch -t` stamp (test rewritten with a `stamp` helper).
- GREEN: `bash tests/run.sh` -> `RESULT: all tests passed`; `shellcheck install.sh tests/run.sh` clean (bin/ scripts are zsh, not shellcheck targets; checked with `zsh -n`); `git grep -nE "'[^']*''[^']*'" -- tests/` empty.
- Verified from primary docs: `launch` finds bare command names in kitty PATH, then default paths, then the login shell PATH, and documents no `~` expansion, so scripts are referenced by bare name (https://sw.kovidgoyal.net/kitty/launch/); `allow_remote_control socket-only` and `listen_on` with `{kitty_pid}` (https://sw.kovidgoyal.net/kitty/conf/); hints `--program=@` copies the provided args when `--linenum-action=self`, placeholders `{path}`/`{line}` (https://sw.kovidgoyal.net/kitty/kittens/hints/); `confirm_os_window_close -1` semantics with shell integration.
- Not verified: Kitty and fzf are not installed here, so hotkeys, overlay, tab launch, clipboard copy and the fzf UI were not exercised; the literal `@{path}#L{line}` argument is inferred from the docs, not run.

## Native review (RDD) evidence — Kitty + gitui + delta (`191c1e1`)
- Assessment base `8451461`, committed-only: tier **high** (install.sh process/shell), 390 lines. Consent **granted**.
- Lineage `review-7d7d479dc2ef2063`, 4 lenses, **approved without correction**, acknowledged. Reviewed boundary advanced to `295761b`.
- Advisory (informational, non-blocking) — add to T6, highest value first:
  - WARNING R4-003 `kitty/kitty.conf:16-18` — `confirm_os_window_close 0` + quit-on-last-window: an accidental Cmd+Q/Cmd+W closes everything with no prompt and sessions are not auto-saved. Consider the default `-1` (prompt only when programs run).
  - SUGGESTION R4-005 `kitty/kitty.conf:42-45` — if gitui is missing (plain `./install.sh`) or cwd is not a git repo, the split opens and closes instantly with no message; wrap in a shell that prints a hint.
  - SUGGESTION R1-001 `kitty/kitty.conf:37` — `Cmd+Shift+S` writes session files (local project paths) into the tracked `kitty/sessions/`; decide whether to gitignore `kitty/sessions/*.conf` except a template.
  - WARNING R4-001 install.sh depends on a working `git` (xcode-select stub on a fresh Mac); R4-002 `brew list --cask kitty` misses a non-brew kitty.app and `brew install --cask kitty` then fails; R2-001 usage() sed range drifted (2-12 vs comment block 2-11); R2-002 uninstall log omits `--fixed-value`; R2-003 `link_dir/uninstall_dir` duplicate `link_one/uninstall_one`; R3-001 `~/.config/kitty` backup/restore branch untested.
  - SUGGESTION R4-004 stale include after moving the clone; R2-004..R2-007 test/README wording; R3-002 uninstall_dir lacks `mkdir -p`; R3-003 `--unset` fails on duplicate includes; R3-004 include idempotency is exact-string; R3-005 install test mutates global git config relying on HOME isolation.

## Native review (RDD) evidence — T9 overlays + session picker (`eb41d92`, `81a2469`)
- Assessment base `295761b`, committed-only: tier **high** (bin exec bits, install.sh process/shell), 422 lines. Parent spot-check removed a stray executable bit on `bin/README.md` (`81a2469`) before review. Consent **granted**.
- Lineage `review-d968d0674410513a`, 4 lenses, **approved without correction**, acknowledged. Reviewed boundary advanced to `81a2469`.
- Advisory (informational, non-blocking). Three are real defects worth fixing before daily use → **T10 (done in 7bdddeb)**:
  - WARNING R4-001 `bin/claude-sessions:110-114` — the picker's own guard exits (fzf/claude missing, no sessions) print and exit without a key wait, so the `Cmd+Shift+C` overlay vanishes before the message is readable (same failure kitty-run was added to prevent).
  - WARNING R4-002 / R2-001 `bin/claude-sessions:83-85,116-117` — every fzf `--preview` re-runs the full python scan of all session files; preview latency scales with total sessions per keystroke. Cache the scan (temp file) once per run.
  - WARNING R3-001 `bin/claude-sessions:74` — `IFS=$'\t' read` collapses consecutive tabs, so an empty `gitBranch` shifts the fields (branch gets the prompts column). Use a non-whitespace separator or `(ps:\t:)` splitting.
  - SUGGESTION R1-001 remote-control socket in `/tmp` (socket-only; acceptable, documented); R4-003 silent fallback when `kitten @ launch` fails; R4-004/R3-002 python3 not guarded (misleading "no sessions"); R2-002 `pair`/`link_dir` naming for bin links; R2-003 unexplained constants (MAX_LINES=200, 3 prompts, `<` filter); R2-004/R2-005 duplicated label build and mixed split idioms; R3-003 `@{path}#L{line}` hint format unproven until run in Kitty; R3-004 tests depend on host python3/git at /usr/bin.

## Native review (RDD) evidence — T10 picker fixes (`7bdddeb`)
- Assessment base `81a2469`, committed-only: tier **high** (shell in tests/claude_sessions.zsh), 119 lines. Consent **granted**.
- Lineage `review-816a63a482c5a150`, 4 lenses, **approved without correction**, acknowledged. Reviewed boundary advanced to `fec18f3`.
- Advisory — two residual defects fixed right after (see T10b below): R4-001/R2-001/R3-003 bare `|| exit 1` on `mktemp`/`scan` (no message, no key wait → overlay vanishes); R4-002/R3-001 `CLAUDE_SESSIONS_CACHE` exported and not unset before `exec claude`, so the resumed process inherits a dead cache path.
- Remaining SUGGESTIONs (T6): R2-002 dispatch split across two `case`; R2-003 `f` vs `fields` naming; R2-004 `rm -f` on possibly-empty arg; R2-005/R2-006 test wording; R3-002 wait_key prompt goes to stdout while die's message goes to stderr.

## T10b — residual picker fixes (`b6f0d6b`, `91be547`)
- [x] `mktemp`/`scan` failures go through `die` (message + key wait on a TTY); `CLAUDE_SESSIONS_CACHE` is unset before `exec claude`. Route: inline (one file, mechanical). RED: `TMPDIR=/nonexistent … --list` printed only mktemp's raw error; GREEN: `claude-sessions: could not create the cache file …`, suite all pass.
- Parent slip recorded honestly: a global `sed` in `b6f0d6b` clobbered the test's `cs=` variable and the suite was committed red; fixed in `91be547` (follow-up commit, no history rewrite). Lesson: never commit without re-running the suite after a search-and-replace.
- RDD: base `fec18f3`, tier high (22 lines of shell), consent granted, lineage `review-28caa0a8b686017c`, **approved without correction**, acknowledged. Boundary → `91be547`.
- Advisory (T6): R3-001 the env-leak test is a source grep, not a behavioral assertion; R3-002 scan-failure die path untested; R2-001/R3-003 duplicate TMPDIR assignment in the test; R2-004 "see the error above" presumes scan printed one.

## Next step
T11: run `./install.sh` (links `~/.config/nvim`), then `./install.sh --with-tools` (installs fd, ripgrep, tree-sitter-cli and syncs the plugins; needs network), then `nvim` and `:LazyHealth`; commit the generated `nvim/lazy-lock.json`. Earlier steps:
Run `./install.sh` on the real HOME (then `./install.sh --with-tools`), fill `zsh/local.zsh`, first real test of p10k, Kitty hotkeys (`Cmd+G`, `Cmd+Shift+R/C/E`), session save/restore (`Cmd+Alt+S`); then T6.

## Installation evidence — step 1 (`./install.sh`, 2026-10-06)
- Backup: `~/.dotfiles-backup-20261006-111124/{.zshenv,.zprofile,.zshrc}`.
- Links: `~/.zshenv`, `~/.zprofile`, `~/.zshrc` → `zsh/`; `~/.config/kitty` → `kitty/`; `~/.local/bin/{kitty-run,claude-sessions}` → `bin/`.
- `git config --global include.path` → `git/gitconfig` (identity untouched). `zsh/local.zsh` created from the example (placeholders only, 0 exports).
- Fresh interactive shell: theme robbyrussell (p10k not installed yet), `nvm` is the lazy function, `gu`/`cs` aliases present, PATH 28 entries, **0 duplicates** (was 39 / 10). Startup 0.24 s median (baseline 1.08 s); the 0.14 s test figure excludes brew shellenv + rbenv on the login path.
- Pending: step 2 `./install.sh --with-tools`; fill `zsh/local.zsh` (`AWS_ACCOUNT_ID`, optional GEMINI/Postman); open a new terminal.

## Installation evidence — step 2 (`./install.sh --with-tools`, 2026-10-06)
- Installed: gitui, git-delta, fzf, zoxide, eza, powerlevel10k (theme at `/opt/homebrew/share/powerlevel10k/`), cask kitty 0.49.2 (`/Applications/kitty.app`, `kitty`/`kitten` on PATH via brew), 4 MesloLGS NF fonts in `~/Library/Fonts`.
- Fresh login+interactive shell: `ZSH_THEME=""`, `p10k` function loaded, `POWERLEVEL9K_CONFIG_FILE` → repo `zsh/p10k.zsh`, instant prompt `quiet`. Startup 0.28–0.33 s with p10k (baseline 1.08 s).
- `git config core.pager` resolves to `delta` through the include.
- Homebrew printed a pre-existing "untrusted taps" warning (anomalyco, cloudflare, ngrok, shopify) unrelated to this repo; nothing from those taps was requested.
- Pending manual checks in a real Kitty window: p10k rendering with MesloLGS NF, `Cmd+G`, `Cmd+Shift+R/C/E`, `Cmd+Alt+S` save → restart restore; iTerm2 font switch to MesloLGS NF.

## Native review (RDD) evidence — KEYS.md + startup test (`c7f94d8`, `cd8086f`)
- Base `91be547`, tier high (shell in tests/startup.zsh), 133 lines. Consent **granted**. Lineage `review-42b1cdfb86de6ff5`, **approved without correction**, acknowledged. Boundary → `cd8086f`.
- Context: installing p10k (step 2) turned the host-dependent assertion red (R3-002 from the Kitty review); fixed by accepting the p10k branch.
- Advisory (T6): R2-001/R3-001 the p10k probe checks only `functions[p10k]`, not that `ZSH_THEME` is empty as the comment claims; R2-002 variable `theme` holds a sentinel; R2-003 README headline still says ~0.13 s while measured figures are 0.24 s (robbyrussell) / 0.28–0.33 s (p10k) on the real login path — update the README number; R3-002 each host exercises only one branch of the disjunction.

- `9d4be29` docs: KEYS.md translated to Spanish at the owner's request. RDD assess (base `cd8086f`): **passive**, no review due; boundary advances to `9d4be29`.

## gitui theme fix (`8822ab6`) — review evidence
- Trigger: user screenshot, gitui command bar unreadable (White/DarkGray on ANSI Blue = Catppuccin #89b4fa). Fix: `gitui/theme.ron` patch (cmdbar_bg/command_fg/disabled_fg/selection_*/selected_tab), `install.sh` links `~/.config/gitui` → `gitui/`; RED→GREEN (`tests/gitui.zsh`, install/git assertions). Applied on the real HOME (empty old dir backed up to `~/.dotfiles-backup-20261006-113914`).
- RDD base `9d4be29`, tier high (install.sh), consent granted, lineage `review-079a4ce33e865c5e`, **approved without correction**, acknowledged. Boundary → `8822ab6`.
- Advisory (T6): WARNING R4-001/R3-004 `link_dir` replaces a whole existing `~/.config/gitui` (user key bindings would be shadowed) — consider linking only `theme.ron`; WARNING R3-001 test greps field names only, no proof gitui accepts the RON; R2-001/R3-005 README/test omit `selected_tab`; R2-002/R3-002 negated grep passes on a missing file; R3-003 `--uninstall` gitui path untested.

## Editor fix (`68d59cf`) — review evidence
- Trigger: `EDITOR=cursor` but no `cursor` CLI on this Mac, so gitui's `e` would fail. User chose Neovim. `brew install neovim` (0.12.5); `zsh/env.zsh` sets `EDITOR=nvim` when found, else `vim`, and `VISUAL=$EDITOR`; `install.sh` `BREW_FORMULAE += neovim`; `tests/aliases.zsh` asserts `$EDITOR` resolves to an installed command; `tests/install.zsh` expects `neovim`; `KEYS.md` documents `e`. Real login shell: `EDITOR=nvim → /opt/homebrew/bin/nvim`. RED→GREEN (RED: `EDITOR='cursor'`).
- RDD base `8822ab6`, tier high (install.sh), consent granted, lineage `review-d6c3c9d8932f34c9`, **approved without correction**, acknowledged. Boundary → `68d59cf`.
- Advisory (T6): WARNING R3-001/R4-001 EDITOR is resolved once at source time; if `env.zsh` ran before the Homebrew prefix is on PATH (non-login shell), it would silently pick vim — on macOS Kitty/iTerm2 start login shells (zprofile → brew shellenv first), verified `nvim` in practice; consider resolving lazily or after path.zsh. R4-002/R2-001 vim fallback not existence-checked (fine on stock macOS); R2-002/R3-004 KEYS.md says Neovim unconditionally; R2-003/R3-003 `ed` variable name and `&& pass || fail` chain; R3-002 only one branch of the conditional is exercised per host.

## Native review (RDD) evidence — T11 LazyVim (`ad12058`, `7ca3695`)
- Base `68d59cf`, tier high (install.sh), 319 lines. Consent **granted**. Lineage `review-1cdda4b7aaf7d33a`, 4 lenses, **approved without correction**, acknowledged. Boundary → `7ca3695`.
- Parent spot-check: suite green, 7 Lua files compile, 7 lang extras, `~/.config/nvim` absent. Writer committed a red suite once (self-guard only scans tracked files) and fixed it in `7ca3695`.
- Advisory — act on before relying on `--with-tools` elsewhere (T6):
  - WARNING R4-001/R3-002 `install.sh:164` headless `Lazy! sync` can **hang** without network: the vendored bootstrap prints "Press any key to exit" and waits. Add a timeout / `</dev/null` guard or skip when offline.
  - SUGGESTION R1-001 plugins unpinned (`version = false`, no `lazy-lock.json` committed) → commit `nvim/lazy-lock.json` after the first sync so installs are reproducible.
  - WARNING R2-001 usage() sed range drifted again (2,13); WARNING R3-001 the Lua compile test may pass on a failing file (`-c` error then `-c q`); R4-002 `+qa` masks per-plugin failures (exit 0); R2-002 "vendored unchanged" header is inaccurate; R2-003 lazygit test matches any mention; R2-004 parser list kept in three places; R3-003 real-run branches of `sync_nvim_plugins` untested; R3-004 nvim dir backup/restore untested.

## Installation evidence — T11 on the real HOME (2026-10-06)
- `./install.sh`: linked `~/.config/nvim` → `nvim/`. `./install.sh --with-tools`: installed `fd`, `ripgrep`, `tree-sitter-cli`; headless `Lazy! sync` fetched 36 plugins; `nvim/lazy-lock.json` committed (`9bc3123`).
- Gap found: the headless sync exits before the async jobs finish — Treesitter parsers (0 installed) and Mason tools (`erb-lint`, `hadolint` aborted). Parsers then installed with a waiting headless call (`require("nvim-treesitter").install(langs):wait()`): **30/30**. Mason completed with a second waiting call (see below).
- T6 follow-up (R4-001/R3-002 class): make `sync_nvim_plugins` in `install.sh` wait for Treesitter and Mason (the two Lua snippets used here) and add a timeout / `</dev/null` guard.
- Mason: the 6 `ensure_installed` tools finished with a waiting headless call; the 11 LSP servers (`json-lsp lua-language-server vtsls docker-compose-language-service dockerfile-language-server ruby-lsp pyright ruff yaml-language-server rubocop marksman`) did NOT install by merely loading `nvim-lspconfig` headlessly (LazyVim triggers that on a real buffer) — installed explicitly via `mason-registry` `pkg:install()` + `once("closed")` wait. 18 Mason packages on disk. `checkhealth lazyvim`: all OK except the expected `lazygit` warning (we use gitui).
- T6: fold the three waiting snippets (Treesitter, Mason tools, LSP servers) into `install.sh` `sync_nvim_plugins` so a fresh machine ends fully provisioned.

## Editor fix 2 (`f7176f8`) — gitui `e` from Kitty opens Neovim — review evidence
- Trigger: user pressed `e` in gitui (launched by `Cmd+G`) and Neovim did not open. Root cause: Kitty `launch` → `kitty-run` (zsh script) never reads `env.zsh`; `$EDITOR` was empty and gitui fell back to `vi` (gitui order: `GIT_EDITOR` → `core.editor` → `VISUAL` → `EDITOR` → `vi`, exec without a shell). Fix: `zsh/zshenv` exports `EDITOR` as the first existing absolute path (`/opt/homebrew/bin/nvim`, `/usr/local/bin/nvim`, `/usr/bin/vim`, `/usr/local/bin/vim`) and `VISUAL=$EDITOR`; env.zsh block removed. Tests source `zsh/zshenv` under `env -i PATH=/usr/bin:/bin` (RED: `EDITOR=''`; GREEN: `/opt/homebrew/bin/nvim`).
- Side fix: `tests/secrets.zsh` 12-digit rule flagged hex commit hashes in `nvim/lazy-lock.json` (the suite had been red since `9bc3123` — parent committed a lock file without re-running the suite); boundaries now refuse hex neighbours; planted 12-digit id still caught.
- RDD base `7ca3695`, tier high (shell in tests), consent granted, lineage `review-76b8c58c694cfea6`, **approved without correction**, acknowledged. Boundary → `f7176f8`.
- Advisory (T6): WARNING R3-001 zshenv overwrites an inherited `EDITOR` unconditionally — guard with `${EDITOR:-}`; WARNING R3-002/R4-001 no final fallback when none of the four paths exists (Linux `/usr/bin/nvim`, `~/.local/bin`) → end with `vi`; WARNING R2-001 test name says "absolute" but does not check a leading `/`; **R3-005 `Lazy! sync` updates and rewrites the lockfile — the installer must use `Lazy! restore` to honour `lazy-lock.json`**; R1-001/R3-004 hex-neighbour rule can miss an id glued to an identifier ending in a-f; R2-005 comment says "lookaround" (grep -E has none); R2-002/R3-003 test duplication and single-branch coverage.

## Editor fix 3 (`dd8526d`) — gitui prefers `core.editor` — review evidence
- Second root cause for `e`: the user's `~/.gitconfig` sets `core.editor = vim`, which gitui (and git) consult before `VISUAL`/`EDITOR`. Fix: `git/gitconfig` (included last → wins) sets `core.editor = nvim`; the user's file is untouched. Test seeds `editor = vim` in the fake HOME and asserts `git config --global --includes --get core.editor` = `nvim` (RED `vim` → GREEN). Real machine: resolves to `nvim`.
- RDD base `f7176f8`, tier high (shell in tests), consent granted, lineage `review-3d717aea467ace56`, **approved without correction**, acknowledged. Boundary → `dd8526d`.
- Advisory (T6): WARNING R4-001/R3-001/R3-002 `core.editor = nvim` is a bare PATH-resolved name that outranks the zshenv fallback chain and applies even on hosts where `--with-tools` has not installed neovim (plain `./install.sh`) — options: ship a tiny `bin/editor` wrapper that execs `$EDITOR` with fallbacks, or document that plain install sets it anyway; R2-001 comment overstates ("wherever this is linked"); R2-002 fixture comment outdated; R3-003 test checks the string, not executability under Kitty's PATH.

## Native review (RDD) evidence — T12 guides + resize (`4179c36`, `19c35a7`, `27e9de8`, `455fd64`)
- Base `dd8526d`, tier high (shell in tests/docs.zsh), 345 lines. Consent **granted**. Lineage `review-09b6a9d8b737504c`, 4 lenses, **approved without correction**, acknowledged. Boundary → `455fd64`.
- Advisory (T6): WARNING R2-001/R3-001 `tests/nvim.zsh` explorer assertion greps bare words that the header comment already contains (vacuous); R3-003 width ≥ min_width rule not asserted; WARNING R3-002 `nvim/lazyvim.json` now carries LazyVim's runtime `news` state (rewritten by LazyVim on its own) — decide: keep committing it or strip the key; R2-004 `Ctrl+D` vs `Ctrl+d` casing inconsistency between KEYS.md and docs/gitui.md (uppercase means Shift elsewhere) — normalise to `Ctrl+d`.

## Neovim hotkeys (`7af2618`) — review evidence
- `map cmd+e` (vsplit) and `map cmd+alt+e` (overlay) launch `kitty-run nvim` in the current project, mirroring gitui's Cmd+G / Cmd+Shift+R. Cmd+E verified free in the effective Kitty keymap (Kitty's default `open_url_with_hints` is ctrl+shift+e). RED→GREEN in `tests/kitty.zsh`; documented in KEYS.md and docs/neovim.md.
- RDD base `455fd64`, tier high (shell in tests), consent granted, lineage `review-5adb94ca6f8c8b3d`, **approved without correction**, acknowledged. Boundary → `7af2618`.
- Advisory (T6): R3-001/R2-001 assertions are existence-only and unanchored (a later `map cmd+e` would override silently); R3-002 bare `nvim` needs `--with-tools` (kitty-run already prints a clear hint if missing); R3-003 dashboard keys and gitui `e` handoff not asserted.

## Neovim opens on the project tree (`3bb8574`) — review evidence
- Cmd+E / Cmd+Alt+E now launch `kitty-run nvim .`; snacks explorer (`replace_netrw = true`, its default) takes the directory buffer and shows the tree instead of the LazyVim dashboard. Verified headlessly: `nvim .` → windows `snacks_layout_box, snacks_picker_list, snacks_picker_input`. RED→GREEN in tests/kitty.zsh (`\.$` anchor).
- RDD base `7af2618`, tier high, consent granted, lineage `review-e9d9784f4e87d998`, **approved without correction**, acknowledged. Boundary → `3bb8574`.
- Advisory (T6): R3-001/R4-001 behaviour depends on snacks' `replace_netrw` default, not asserted — add a headless nvim check to tests/nvim.zsh; R3-002 duplicate later `map` would override silently; R2-002 key notation (⌘ ⌥ glyphs) inconsistent between rows/docs — pending the user's answer on writing Option (⌥) instead of Alt.

## Option notation + explorer test (`f3e7254`) — review evidence
- Guides/README write `Option` (⌥) instead of `Alt`, legend added to KEYS.md (kitty.conf keeps `alt` syntax); resolves the earlier R2-002 notation advisory. `tests/docs.zsh` guards against `Alt+`; `tests/nvim.zsh` now opens `nvim .` headlessly and asserts `snacks_picker_list` (nvim located by install path because the runner strips PATH).
- RDD base `3bb8574`, tier high, consent granted, lineage `review-d2700024adf942ce`, **approved without correction**, acknowledged. Boundary → `f3e7254`.
- Advisory (T6): R3-001/R4-001 fixed 3 s sample with no outer timeout (flaky on a slow load) → poll with `vim.wait` + wall-clock timeout; R4-002/R2-002/R3-003 the Alt guard passes if a guide file is missing (stderr discarded) → `require_files` first; R3-002/R4-003 check depends on host plugin state and ignores `XDG_DATA_HOME`; R2-001 long one-liners.

## Branch picker + Git guide (`8049004`) — review evidence
- Trigger: user pressed Enter in the snacks git log and landed in detached HEAD (same commit as main; parent ran `git switch main`, nothing lost). Added `<leader>gc` → `Snacks.picker.git_branches()` (confirm = git_checkout; LazyVim maps no key to it; `<leader>gc` only used by the fzf/telescope extras, not enabled). Verified in a real headless nvim (`maparg(" gc")` → "Git Branches (checkout)"). docs/neovim.md gained "Git dentro de Neovim" (gitsigns + snacks keys verified in LazyVim source, detached-HEAD warning, what "stage" means).
- RDD base `f3e7254`, tier high, consent granted, lineage `review-fdd4722523e36022`, **approved without correction**, acknowledged. Boundary → `8049004`.
- Advisory (T6, test hardening — same class as the explorer check): fixed-delay sampling with no wall-clock timeout; silent skip without a SKIP line; static grep satisfied by the comment; hard-coded `~/.local/share` ignores `XDG_DATA_HOME`; literal space leader. Fold all headless nvim probes into one helper with `vim.wait` polling, a timeout, and an explicit SKIP.

## Copy on select (`3fc97d4`, follow-up below) — review evidence
- `copy_on_select clipboard` (default `no`): mouse selection copies to the macOS clipboard; in mouse-grabbing apps (Neovim, gitui) Shift+drag uses Kitty's selection (verified in Kitty's default grabbed mouse maps, mods=shift). KEYS.md "Copiar y pegar" section. RED→GREEN in tests/kitty.zsh.
- RDD base `8049004`, tier high, consent granted, lineage `review-9ed0436f38bd43fe`, **approved without correction**, acknowledged.
- Advisory addressed right after: R2-001/R3-001 the block had been inserted between `confirm_os_window_close`'s explanatory comment and its setting (parent's placement slip) → moved above it; R2-002 value aligned to the column; R4-001 (overwrites the clipboard on any selection) now stated in the comment.
