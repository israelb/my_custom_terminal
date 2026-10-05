# iterm2/ must ship a valid, path-free dynamic profile and instructions.
source "${0:A:h}/_lib.zsh"

require_files "$REPO/iterm2/README.md" "$REPO/iterm2/profile.json"

if /usr/bin/python3 - "$REPO/iterm2/profile.json" <<'PY' 2>/dev/null
import json, sys
d = json.load(open(sys.argv[1]))
p = d["Profiles"][0]
assert p["Guid"] and p["Name"]
PY
then pass "profile.json is a valid dynamic profile"; else fail "profile.json is a valid dynamic profile"; fi

/usr/bin/python3 - "$REPO/iterm2/profile.json" <<'PY' 2>/dev/null && pass "profile font is MesloLGS NF Regular 13, single font" || fail "profile font is MesloLGS NF Regular 13, single font"
import json, sys
p = json.load(open(sys.argv[1]))["Profiles"][0]
assert p["Normal Font"] == "MesloLGS-NF-Regular 13"
assert p["Use Non-ASCII Font"] is False
PY

if grep -q '/Users/' "$REPO/iterm2/profile.json"; then fail "profile.json has no absolute home paths"; else pass "profile.json has no absolute home paths"; fi
grep -q 'Load preferences from a custom folder' "$REPO/iterm2/README.md" && pass "README documents custom-folder loading" || fail "README documents custom-folder loading"

finish
