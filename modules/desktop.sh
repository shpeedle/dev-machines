#!/usr/bin/env bash
# GUI desktop apps: apt packages, VS Code, Google Chrome, Brave, and Flathub apps.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

new_flatpak=0; have flatpak || new_flatpak=1
mapfile -t pkgs < <(read_pkg_list "$DM_ROOT/packages/apt-desktop.txt")
log "Installing desktop apt packages: ${pkgs[*]}"
apt_install "${pkgs[@]}"

# VS Code from Microsoft's apt repo (updates come with `apt upgrade`).
# Stop the package's install script from adding a second, conflicting copy of the repo.
echo "code code/add-microsoft-repo boolean false" | sudo debconf-set-selections
add_apt_repo vscode \
  "deb [arch=$(deb_arch) signed-by=@KEYRINGS@] https://packages.microsoft.com/repos/code stable main" \
  https://packages.microsoft.com/keys/microsoft.asc
log "Installing VS Code"
apt_install code

# Google Chrome from Google's signed apt repo, so apt verifies every package.
# amd64 only (Google doesn't build Chrome for arm64 Linux).
if [[ $(deb_arch) == amd64 ]]; then
  # Stop Chrome's package from rewriting the repo entry with its own key setup.
  printf 'repo_add_once="false"\nrepo_reenable_on_distupgrade="false"\n' |
    sudo tee /etc/default/google-chrome >/dev/null
  add_apt_repo google-chrome \
    "deb [arch=amd64 signed-by=@KEYRINGS@] https://dl.google.com/linux/chrome/deb/ stable main" \
    https://dl.google.com/linux/linux_signing_key.pub
  log "Installing Google Chrome"
  apt_install google-chrome-stable
else
  warn "Skipping Google Chrome: not available for $(deb_arch)"
fi

# Brave from Brave's signed apt repo (amd64 and arm64). Like Chrome's, its
# package would add a second, conflicting repo entry; the defaults file
# stops that.
printf 'repo_add_once="false"\nrepo_reenable_on_distupgrade="false"\n' |
  sudo tee /etc/default/brave-browser >/dev/null
add_apt_repo brave-browser \
  "deb [arch=$(deb_arch) signed-by=@KEYRINGS@] https://brave-browser-apt-release.s3.brave.com/ stable main" \
  https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
log "Installing Brave"
apt_install brave-browser

# Flathub apps (system-wide). `flatpak update` also pulls in the GL runtime
# that matches the NVIDIA driver, which games and GPU apps need.
log "Adding Flathub"
sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
mapfile -t apps < <(read_pkg_list "$DM_ROOT/packages/flatpak.txt")
log "Installing Flatpak apps: ${apps[*]}"
sudo flatpak install -y --noninteractive flathub "${apps[@]}"
sudo flatpak update -y --noninteractive

# Flatpak's app folder joins the desktop's search path only at login.
if [[ $new_flatpak == 1 ]]; then
  warn "Log out and back in to see the Flatpak apps in the app menu (first install only)."
fi

# GNOME Shell extensions (packages/gnome-extensions.txt), per user, from
# extensions.gnome.org. Reinstalled automatically when the installed copy
# doesn't support the running GNOME version (e.g. after an Ubuntu upgrade).
if have gnome-shell && have gnome-extensions; then
  shell_major=$(gnome-shell --version | grep -oE '[0-9]+' | head -n1)
  ext_dir="$HOME/.local/share/gnome-shell/extensions"
  enable=() disable=()
  while read -r uuid; do
    if [[ $uuid == !* ]]; then disable+=("${uuid#!}"); continue; fi
    enable+=("$uuid")
    meta="$ext_dir/$uuid/metadata.json"
    if [[ -f $meta && $DM_UPGRADE != 1 ]] &&
      jq -e --arg v "$shell_major" '."shell-version" | index($v)' "$meta" >/dev/null; then
      log "GNOME extension already installed: $uuid"
      continue
    fi
    # extensions.gnome.org answers with its newest version even when that
    # doesn't support this GNOME, so check its shell_version_map explicitly.
    url=$(dl "https://extensions.gnome.org/extension-info/?uuid=$uuid&shell_version=$shell_major" |
      jq -r --arg v "$shell_major" 'if (.shell_version_map | has($v)) then .download_url else empty end') || true
    if [[ -z $url ]]; then
      warn "$uuid has no version for GNOME $shell_major yet; skipping (re-run later)"
      continue
    fi
    zip=$(mktemp --suffix=.zip)
    dl -o "$zip" "https://extensions.gnome.org$url"
    gnome-extensions install --force "$zip"
    rm -f "$zip"
    log "Installed GNOME extension: $uuid"
  done < <(read_pkg_list "$DM_ROOT/packages/gnome-extensions.txt")

  # Enable/disable via settings (works before GNOME has loaded a new extension).
  gsettings set org.gnome.shell disable-user-extensions false
  python3 - "${enable[*]}" "${disable[*]}" <<'PY'
import ast, subprocess, sys
want_on, want_off = sys.argv[1].split(), sys.argv[2].split()
def get(key):
    out = subprocess.run(["gsettings", "get", "org.gnome.shell", key],
                         capture_output=True, text=True, check=True).stdout.strip()
    return [] if out.startswith("@as") else ast.literal_eval(out)
def put(key, val):
    subprocess.run(["gsettings", "set", "org.gnome.shell", key, str(val)], check=True)
on, off = get("enabled-extensions"), get("disabled-extensions")
put("enabled-extensions", [e for e in on if e not in want_off] + [e for e in want_on if e not in on])
put("disabled-extensions", [e for e in off if e not in want_on] + [e for e in want_off if e not in off])
PY
  # Tiling Shell: tile new windows automatically into the current layout.
  ts="$ext_dir/tilingshell@ferrarodomenico.com/schemas"
  if [[ -d $ts ]]; then
    gsettings --schemadir "$ts" set org.gnome.shell.extensions.tilingshell enable-autotiling true
    # Add a two-halves layout and make it the default, once. A different
    # layout picked later from the panel icon is left alone on re-runs.
    python3 - "$ts" <<'PY'
import ast, json, subprocess, sys
gs = ["gsettings", "--schemadir", sys.argv[1]]
schema = "org.gnome.shell.extensions.tilingshell"
def get(key):
    out = subprocess.run(gs + ["get", schema, key], capture_output=True, text=True, check=True).stdout.strip()
    return ast.literal_eval(out.removeprefix("@aas "))
def put(key, val):
    subprocess.run(gs + ["set", schema, key, val], check=True)
layouts = json.loads(get("layouts-json"))
if not any(l["id"] == "Halves" for l in layouts):
    halves = {"id": "Halves", "tiles": [
        {"x": 0, "y": 0, "width": 0.5, "height": 1, "groups": [1]},
        {"x": 0.5, "y": 0, "width": 0.5, "height": 1, "groups": [1]}]}
    put("layouts-json", json.dumps([halves] + layouts))
    selected = [["Halves"] * max(len(ws), 1) for ws in get("selected-layouts")] or [["Halves"]]
    put("selected-layouts", str(selected))
PY
  fi

  # Clipboard Indicator: Super+Shift+V opens the history (its default,
  # Ctrl+F9, is awkward; Super+V is PaperWM's). Keep 50 entries.
  ci="$ext_dir/clipboard-indicator@tudmotu.com/schemas"
  if [[ -d $ci ]]; then
    gsettings --schemadir "$ci" set org.gnome.shell.extensions.clipboard-indicator toggle-menu "['<Super><Shift>v']"
    gsettings --schemadir "$ci" set org.gnome.shell.extensions.clipboard-indicator history-size 50
  fi

  # PaperWM: new windows open at half the screen width (a catch-all window
  # rule), so two windows fill the screen side by side. Only set when no
  # window rules exist, so rules added in PaperWM's settings are kept.
  pw="$ext_dir/paperwm@paperwm.github.com/schemas"
  if [[ -d $pw ]] && [[ $(gsettings --schemadir "$pw" get org.gnome.shell.extensions.paperwm winprops) == "@as []" ]]; then
    gsettings --schemadir "$pw" set org.gnome.shell.extensions.paperwm winprops \
      "['{\"wm_class\":\"*\",\"preferredWidth\":\"50%\"}']"
  fi
  # Show GNOME's workspace dots instead of PaperWM's "Workspace N" name, and
  # hide the focus-mode and open-position icons (their keys still work; see
  # docs/hotkeys/paperwm.md).
  if [[ -d $pw ]]; then
    for key in show-workspace-indicator show-focus-mode-icon show-open-position-icon; do
      gsettings --schemadir "$pw" set org.gnome.shell.extensions.paperwm "$key" false
    done
  fi

  # Top bar order stays fixed: app tray icons (Slack, Discord, …) go on the
  # left, after the workspace dots, so they can come and go without
  # shifting Vitals, Clipboard and the system menu on the right.
  gsettings set org.gnome.shell.extensions.appindicator tray-pos left 2>/dev/null || true

  # Executor ships sample commands in all three top-bar areas; remove just
  # those (commands you add are kept).
  ex="$ext_dir/executor@raujonas.github.io/schemas"
  if [[ -d $ex ]]; then
    for area in left center right; do
      key="$area-commands-json"
      cur=$(gsettings --schemadir "$ex" get org.gnome.shell.extensions.executor "$key")
      new=$(python3 -c '
import ast, json, sys
d = json.loads(ast.literal_eval(sys.argv[1]))
d["commands"] = [c for c in d.get("commands", [])
                 if c.get("command") not in ("echo Executor works!", "echo HelloWorld!")]
print(json.dumps(d))' "$cur")
      gsettings --schemadir "$ex" set org.gnome.shell.extensions.executor "$key" "$new"
    done
  fi

  # Caffeine: always show its top-bar icon (on/off at a glance) and toggle
  # with Super+Alt+C (Super+Shift+C is PaperWM's).
  caf="$ext_dir/caffeine@patapon.info/schemas"
  if [[ -d $caf ]]; then
    gsettings --schemadir "$caf" set org.gnome.shell.extensions.caffeine show-indicator always
    gsettings --schemadir "$caf" set org.gnome.shell.extensions.caffeine toggle-shortcut "['<Super><Alt>c']"
  fi

  # Session manager: save apps/windows/workspaces at logout or shutdown, and
  # offer to restore them at login.
  awsm="$ext_dir/another-window-session-manager@gmail.com/schemas"
  if [[ -d $awsm ]]; then
    gsettings --schemadir "$awsm" set org.gnome.shell.extensions.another-window-session-manager \
      enable-restore-previous-session true
  fi
  log "GNOME extensions set; log out and back in to load new ones."
fi
