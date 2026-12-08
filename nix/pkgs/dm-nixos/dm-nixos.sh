# dm-nixos: change this computer's NixOS config the safe way. Made for AI
# agents (Claude Code, Codex, opencode: /etc/dev-machines/AGENTS.md tells
# them), and usable by hand.
#
#   dm-nixos edit            a copy of /etc/nixos to edit, and how it's laid out
#   dm-nixos check           build the edited copy (no root) and show what changes
#   dm-nixos diff            the changes not applied yet
#   dm-nixos apply [MSG]     apply them: password, rebuild, commit in /etc/nixos
#   dm-nixos undo            undo the last change to /etc/nixos (password, rebuild)
#   dm-nixos reset           drop the changes not applied yet
#
# The copy is the user's, so editing and building need no root. Only apply
# and undo change the computer, through dm-apply as root after the password;
# a failed rebuild puts the previous config back. Every applied change is a
# git commit in /etc/nixos and a boot-menu entry.

etc=/etc/nixos
ws=${XDG_DATA_HOME:-$HOME/.local/share}/dm-nixos
guide=@guide@   # guide.md
helper=@helper@ # dm-apply --patch as root, behind its own password prompt

[[ -r $etc/settings.json ]] ||
  { echo "dm-nixos: no $etc/settings.json (this computer is set up from a repo: change it there)" >&2; exit 1; }

# Run in a terminal (by hand) or not (by an agent): decides how the password
# is asked, below; checked here, before stdin becomes a pipe
[[ -t 0 ]] && term=1 || term=

g() { git -C "$ws" -c user.name=dm-nixos -c user.email=dm-nixos@localhost "$@"; }
etcgit() { git -c safe.directory="$etc" -C "$etc" "$@"; }

# A fresh copy of /etc/nixos, committed and tagged as the base to diff against
fresh() {
  rm -rf "$ws"
  mkdir -p "$ws"
  tar -C "$etc" --exclude=./.git --exclude=./result -cf - . | tar -C "$ws" -xf -
  chmod -R u+w "$ws"
  g init -q -b main
  echo result >"$ws/.git/info/exclude"
  g add -A
  g commit -qm "/etc/nixos as it was"
  g tag base
}

need_copy() {
  [[ -d $ws/.git ]] || { echo "dm-nixos: no copy yet; run dm-nixos edit first" >&2; exit 1; }
}

changed() { [[ -d $ws/.git ]] && g add -A && ! g diff --cached --quiet base; }

show() { g --no-pager diff --cached --stat base; echo; g --no-pager diff --cached base; }

build() {
  local host
  host=$(jq -r .hostName "$ws/settings.json")
  echo "Building (no changes to the computer yet; this can take a while)..."
  (cd "$ws" && nixos-rebuild build --flake ".#$host") ||
    { echo "dm-nixos: the build failed; fix the error above and run dm-nixos check again" >&2; return 1; }
}

# run_root PATCH MESSAGE: dm-apply --patch as root. A password dialog when an
# agent runs it (no terminal), sudo when run in a terminal.
run_root() {
  local rc=0
  echo "Asking for your password to change the computer (log: /var/log/dm-apply.log)..."
  if [[ -n $term ]]; then
    sudo "$helper" "$@" || rc=$?
  else
    pkexec "$helper" "$@" || rc=$?
  fi
  if ((rc == 126 || rc == 127)); then
    echo "dm-nixos: the password wasn't given, so nothing changed." >&2
  fi
  return "$rc"
}

# with_patch CMD...: run CMD PATCHFILE with a patch on stdin saved to a file root can read
with_patch() {
  local patch rc=0
  patch=$(mktemp --suffix=.patch)
  cat >"$patch"
  chmod 644 "$patch"
  "$@" "$patch" || rc=$?
  rm -f "$patch"
  return "$rc"
}

apply_patch() { run_root "$2" "$1"; }

case ${1-} in
  edit)
    if changed; then
      echo "Continuing with changes not applied yet (dm-nixos diff shows them, dm-nixos reset drops them)."
    else
      fresh
    fi
    echo "The copy of this computer's config to edit: $ws"
    echo
    cat "$guide"
    ;;
  check)
    need_copy
    g add -A
    build || exit 1
    echo
    echo "== Packages that change:"
    nvd diff /run/current-system "$ws/result"
    echo
    echo "== The changes to the config:"
    if changed; then show; else echo "None."; fi
    ;;
  diff)
    need_copy
    if changed; then show; else echo "No changes."; fi
    ;;
  apply)
    need_copy
    changed || { echo "No changes to apply."; exit 0; }
    build || exit 1
    g diff --cached --binary --no-renames base |
      with_patch apply_patch "${2:-Changed with dm-nixos}" || {
      echo "Not applied; the changes are still in the copy (dm-nixos reset drops them)." >&2
      exit 1
    }
    fresh
    echo "Done. dm-nixos undo goes back, and so does the previous entry in the boot menu."
    ;;
  undo)
    last=$(etcgit log -1 --format='%s (%cr)') || exit 1
    etcgit rev-parse -q --verify HEAD~1 >/dev/null ||
      { echo "dm-nixos: nothing to undo; /etc/nixos is as it was installed." >&2; exit 1; }
    echo "Undoing the last change to this computer: $last"
    etcgit --no-pager diff --stat HEAD HEAD~1
    etcgit diff --binary --no-renames HEAD HEAD~1 |
      with_patch apply_patch "Undo: $(etcgit log -1 --format=%s)" || exit 1
    # The copy started from the config just undone
    if changed; then
      echo "The copy still has changes made before the undo: dm-nixos reset to start over." >&2
    else
      fresh
    fi
    echo "Undone. The previous entry in the boot menu also still has it."
    ;;
  reset)
    fresh
    echo "Changes dropped; the copy matches /etc/nixos again."
    ;;
  *)
    cat <<'HELP'
dm-nixos edit            a copy of /etc/nixos to edit, and how it's laid out
dm-nixos check           build the edited copy (no root) and show what changes
dm-nixos diff            the changes not applied yet
dm-nixos apply [MSG]     apply them: password, rebuild, commit in /etc/nixos
dm-nixos undo            undo the last change to /etc/nixos (password, rebuild)
dm-nixos reset           drop the changes not applied yet
HELP
    [[ ${1-} == @(help|-h|--help|) ]]
    ;;
esac
