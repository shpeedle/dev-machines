#!/usr/bin/env bash
# Checks dm and lib/catalog.json without installing anything (CI runs it).
#   ./tests/dm-test.sh
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dm=$root/bin/dm
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export DM_SELECTION_FILE=$tmp/modules DM_INSTALLED_FILE=$tmp/installed DM_MISE_CONF=$tmp/mise.toml
export DM_PROFILE=headless HOME=$tmp/home
mkdir -p "$HOME/.local/state/dev-machines"
touch "$HOME/.local/state/dev-machines/install-0.log"   # not a first install
fail() { echo "FAIL: $*" >&2; exit 1; }

# The catalog: unique keys, one way to install each, modules and scripts exist
python3 - "$root" <<'PY'
import json, os, re, sys
root = sys.argv[1]
cat = json.load(open(f"{root}/lib/catalog.json"))
table = dict(re.findall(r'^\s*"(\w+)\|[^|]*\|([^"]*)"', open(f"{root}/lib/modules.sh").read(), re.M))
keys = [t["key"] for t in cat["tools"]]
assert len(keys) == len(set(keys)), "duplicate keys"
for t in cat["tools"]:
    kinds = [k for k in ("module", "flatpak", "mise", "apt", "detect") if k in t]
    assert kinds and (len(kinds) == 1 or kinds == ["apt"] or set(kinds) == {"detect"}), f"{t['key']}: {kinds}"
    for f in ("key", "group", "name", "description"):
        assert t.get(f), f"{t['key']}: no {f}"
    if "module" in t:
        assert t["module"] in table, f"{t['key']}: no module {t['module']}"
        assert "required" not in table[t["module"]], f"{t['key']}: {t['module']} is always installed"
    if "script" in t:
        assert os.access(f"{root}/{t['script']}", os.X_OK), f"{t['key']}: {t['script']} missing or not executable"
    if "detect" in t:
        assert "script" in t, f"{t['key']}: detect needs a script"
optional = {m for m, f in table.items() if "required" not in f}
listed = {t["module"] for t in cat["tools"] if "module" in t}
assert optional == listed, f"optional modules not in the catalog: {optional - listed}"
print("catalog: ok,", len(keys), "entries")
PY

"$dm" commands --json | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["ok"] and d["commands"]'
# Headless: apps aren't offered; only ones already installed are listed
"$dm" list --json | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["ok"] and all(a["installed"] for a in d["apps"])'
"$dm" settings --json | python3 -c 'import json,sys; d=json.load(sys.stdin); assert [s["key"] for s in d["settings"]] == ["timeZone"]'

# A plan without --yes and no terminal: exit 3, nothing written
set +e
"$dm" remove go --json </dev/null >"$tmp/out"; code=$?
set -e
[[ $code == 3 ]] || fail "dm remove without --yes exited $code"
grep -q '"confirmation_required"' "$tmp/out" || fail "no confirmation_required"
[[ ! -e $DM_SELECTION_FILE ]] || fail "a plan wrote the selection"

# Dropping a module only rewrites the selection (no sudo, no installer)
"$dm" remove go rust --yes --json </dev/null >/dev/null
grep -qx base "$DM_SELECTION_FILE" || fail "required base missing from the selection"
! grep -qx go "$DM_SELECTION_FILE" || fail "go still selected"
"$dm" list tools --json | python3 -c '
import json,sys; t={x["key"]: x["installed"] for x in json.load(sys.stdin)["tools"]}
assert not t["go"] and t["python"], t'

# Errors and exit codes
set +e
"$dm" add nosuchtool --json >/dev/null; [[ $? == 4 ]] || fail "unknown tool: not exit 4"
"$dm" add balena-etcher --json >/dev/null; [[ $? == 4 || -n $(command -v balena-etcher) ]] || fail "an app on headless: not exit 4"
"$dm" set timeZone=Not/AZone --json >/dev/null; [[ $? == 2 ]] || fail "bad time zone: not exit 2"
"$dm" nosuchcommand >/dev/null 2>&1; [[ $? == 2 ]] || fail "unknown command: not exit 2"
set -e
"$dm" add codex --dry-run | grep -q 'install Codex CLI' || fail "dry-run plan"
[[ ! -e $DM_MISE_CONF ]] || fail "dry-run wrote the mise file"
echo "dm: ok"
