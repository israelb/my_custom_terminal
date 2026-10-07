# Neovim config: LazyVim starter layout, language extras, Treesitter parsers.
source "${0:A:h}/_lib.zsh"

require_files "$REPO"/nvim/{init.lua,lazyvim.json}
require_files "$REPO"/nvim/lua/config/{lazy,options,keymaps,autocmds}.lua
require_files "$REPO"/nvim/lua/plugins/{treesitter,explorer}.lua

# Every Lua file must compile. loadfile only compiles: no plugin is loaded or downloaded.
nvim_bin=$(command -v nvim || true)
[[ -z $nvim_bin && -x /opt/homebrew/bin/nvim ]] && nvim_bin=/opt/homebrew/bin/nvim
if [[ -z $nvim_bin ]]; then
  print -r -- "  SKIP  nvim not installed: Lua compile checks not run"
else
  scratch=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-nvim.XXXXXX") || exit 1
  trap 'rm -rf "$scratch"' EXIT
  for f in "$REPO"/nvim/**/*.lua(.); do
    if HOME="$scratch" XDG_STATE_HOME="$scratch/state" XDG_DATA_HOME="$scratch/data" XDG_CACHE_HOME="$scratch/cache" \
       "$nvim_bin" --headless -u NONE -i NONE -c 'lua assert(loadfile(vim.fn.argv(0)))' -c q "$f" >/dev/null 2>&1; then
      pass "compiles: ${f#$REPO/}"
    else
      fail "compiles: ${f#$REPO/}"
    fi
  done
fi

# Extras are enabled through lazyvim.json, the file :LazyExtras maintains.
json="$REPO/nvim/lazyvim.json"
if command -v python3 >/dev/null 2>&1; then
  for extra in ruby typescript python json yaml docker markdown; do
    if python3 -c 'import json,sys; sys.exit(0 if "lazyvim.plugins.extras.lang." + sys.argv[2] in json.load(open(sys.argv[1]))["extras"] else 1)' "$json" "$extra"; then
      pass "lazyvim.json enables the $extra extra"
    else
      fail "lazyvim.json enables the $extra extra"
    fi
  done
else
  fail "python3 is needed to parse lazyvim.json"
fi

# Treesitter parsers (syntax highlighting) for the languages used day to day.
ts="$REPO/nvim/lua/plugins/treesitter.lua"
dq='"'
for lang in ruby typescript tsx javascript python bash yaml json dockerfile lua markdown markdown_inline; do
  grep -Fq "$dq$lang$dq" "$ts" && pass "treesitter lists $lang" || fail "treesitter lists $lang"
done

# The snacks explorer sidebar width is exposed as a visible option (width + min_width).
ex="$REPO/nvim/lua/plugins/explorer.lua"
grep -Eq '^ *width = [0-9]+,' "$ex" && grep -Eq '^ *min_width = [0-9]+,' "$ex" \
  && pass "explorer.lua exposes width and min_width" || fail "explorer.lua exposes width and min_width"
grep -Fq 'sources' "$ex" && grep -Fq 'explorer' "$ex" && pass "explorer.lua targets picker.sources.explorer" || fail "explorer.lua targets picker.sources.explorer"

# We use gitui, not lazygit: the installer must not require it.
grep -qi lazygit "$REPO/install.sh" && fail "install.sh does not require lazygit" || pass "install.sh does not require lazygit"

# Cmd+E / Cmd+Option+E run `nvim .`: the snacks explorer must take over the directory buffer
# (replace_netrw, a snacks default) so the project tree shows instead of the dashboard.
nvim_bin=$(command -v nvim 2>/dev/null); for c in /opt/homebrew/bin/nvim /usr/local/bin/nvim; do [[ -z $nvim_bin && -x $c ]] && nvim_bin=$c; done
if [[ -n $nvim_bin && -d $HOME/.local/share/nvim/lazy/snacks.nvim ]]; then
  fts=$(cd "$REPO" && PATH="${nvim_bin:h}:$PATH" "$nvim_bin" --headless . -c 'lua vim.defer_fn(function() local t={} for _,w in ipairs(vim.api.nvim_list_wins()) do t[#t+1]=vim.bo[vim.api.nvim_win_get_buf(w)].filetype end io.stdout:write("FTS="..table.concat(t,",").."\n") vim.cmd("qa!") end, 3000)' 2>&1 | grep '^FTS=')
  [[ $fts == *snacks_picker_list* ]] && pass "nvim . opens the snacks explorer tree" || fail "nvim . opens the snacks explorer tree" "$fts"
else
  print -r -- "  SKIP  nvim . explorer check (nvim or plugins not installed)"
fi

# <leader>gc opens the snacks git branches picker (switch branch, e.g. back to main).
grep -q 'Snacks.picker.git_branches' "$REPO/nvim/lua/config/keymaps.lua" && pass "keymaps.lua defines the branch picker" || fail "keymaps.lua defines the branch picker"
if [[ -n ${nvim_bin:-} && -d $HOME/.local/share/nvim/lazy/snacks.nvim ]]; then
  km=$(cd "$REPO" && PATH="${nvim_bin:h}:$PATH" "$nvim_bin" --headless -c 'lua vim.api.nvim_exec_autocmds("User",{pattern="VeryLazy"}) vim.defer_fn(function() local m=vim.fn.maparg(" gc","n",false,true) io.stdout:write("KM="..(m.desc or "none").."\n") vim.cmd("qa!") end, 1500)' 2>&1 | grep '^KM=')
  [[ $km == *Branch* ]] && pass "<leader>gc is mapped in a real nvim" || fail "<leader>gc is mapped in a real nvim" "$km"
fi

finish
