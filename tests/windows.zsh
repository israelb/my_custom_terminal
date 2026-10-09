# Windows side: Windows Terminal fragment, .wslconfig example, docs/wsl2.md, README section.
source "${0:A:h}/_lib.zsh"

frag="$REPO/windows-terminal/fragment.json"
require_files "$frag" "$REPO/windows-terminal/wslconfig.example" "$REPO/windows-terminal/README.md" \
  "$REPO/docs/wsl2.md" "$REPO/kitty/theme.conf" "$REPO/README.md"

assert_true "fragment.json parses as strict JSON" \
  /usr/bin/python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$frag"

# The scheme must carry all 16 ANSI colors plus foreground/background/cursorColor,
# with values equal to the ones in kitty/theme.conf.
checker=$(cat <<'PY'
import json, re, sys
frag = json.load(open(sys.argv[1]))
theme = {}
for line in open(sys.argv[2]):
    m = re.match(r'^(color\d+|foreground|background|cursor)\s+(#[0-9a-fA-F]{6})\s*$', line)
    if m:
        theme[m.group(1)] = m.group(2).lower()
names = ["black", "red", "green", "yellow", "blue", "purple", "cyan", "white"]
keys = names + ["bright" + n[0].upper() + n[1:] for n in names]
schemes = [s for s in frag.get("schemes", []) if s.get("name") == "Catppuccin Mocha"]
if len(schemes) != 1:
    sys.exit("no single Catppuccin Mocha scheme")
s = schemes[0]
errors = []
for i, k in enumerate(keys):
    if s.get(k, "").lower() != theme["color%d" % i]:
        errors.append("%s != color%d" % (k, i))
for k, t in (("foreground", "foreground"), ("background", "background"), ("cursorColor", "cursor")):
    if s.get(k, "").lower() != theme[t]:
        errors.append("%s != %s" % (k, t))
if errors:
    sys.exit("; ".join(errors))
PY
)
out=$(/usr/bin/python3 -c "$checker" "$frag" "$REPO/kitty/theme.conf" 2>&1) \
  && pass "scheme has 16 ANSI + foreground/background/cursorColor equal to kitty/theme.conf" \
  || fail "scheme colors match kitty/theme.conf" "$out"

grep -Fq 'networkingMode=mirrored' "$REPO/windows-terminal/wslconfig.example" \
  && pass "wslconfig.example sets networkingMode=mirrored" || fail "wslconfig.example sets networkingMode=mirrored"

for word in 'git.exe' 'wslpath' '.wslconfig'; do
  grep -Fq -- "$word" "$REPO/docs/wsl2.md" && pass "docs/wsl2.md mentions $word" || fail "docs/wsl2.md mentions $word"
done
grep -Eq '^#{2,3} .*Windows \(WSL2\)' "$REPO/README.md" && pass "README has a Windows (WSL2) section" || fail "README has a Windows (WSL2) section"
grep -Fq 'docs/wsl2.md' "$REPO/README.md" && pass "README links docs/wsl2.md" || fail "README links docs/wsl2.md"

finish
