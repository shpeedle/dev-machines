# dm-ai: change this computer in plain words, with an AI agent (Claude Code,
# Codex or opencode, in its sandbox: dm-sandbox) editing its NixOS config.
#
#   dm-ai                          start the agent, then describe the change
#   dm-ai "install tailscale"      start it with the request
#   dm-ai diff                     changes not applied yet
#   dm-ai apply                    apply them (password, rebuild)
#   dm-ai reset                    drop them
#
# The agent never touches /etc/nixos: it edits a copy (below), with
# instructions on how this config is laid out (AGENTS.md), and checks that
# it builds. When it exits you see the diff, and only if you say yes does
# dm-apply put it in /etc/nixos and rebuild; a failed rebuild is undone.
# DM_AI_AGENT=claude|codex|opencode picks the agent when several are installed.

etc=${DM_ETC:-/etc/nixos} # DM_ETC: for tests
ws=${DM_AI_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/dev-machines/ai-config}
guide=@guide@                    # AGENTS.md
claude_settings=@claudeSettings@ # claude-settings.json
opencode_config=@opencodeConfig@ # opencode.json

[[ -r $etc/settings.json ]] || { echo "dm-ai: no $etc/settings.json (this computer is set up from a repo)" >&2; exit 1; }

g() { git -C "$ws" -c user.name=dm-ai -c user.email=dm-ai@localhost "$@"; }

# A fresh copy of /etc/nixos, committed and tagged as the base to diff against
fresh() {
  rm -rf "$ws"
  mkdir -p "$ws"
  tar -C "$etc" --exclude=./.git -cf - . | tar -C "$ws" -xf -
  g init -q -b main
  exclude
  g add -A
  g commit -qm "/etc/nixos as it was"
  g tag dm-ai-base
}

# Not part of the config: the agents' files (below) and build results
exclude() {
  printf '%s\n' result AGENTS.md CLAUDE.md .claude/ opencode.json >"$ws/.git/info/exclude"
}

# The agent's instructions and Claude Code's and opencode's permissions,
# current on every start
link_guide() {
  exclude # also for a copy made before opencode.json was added
  ln -sfn "$guide" "$ws/AGENTS.md"
  ln -sfn "$guide" "$ws/CLAUDE.md"
  mkdir -p "$ws/.claude"
  ln -sfn "$claude_settings" "$ws/.claude/settings.json"
  ln -sfn "$opencode_config" "$ws/opencode.json"
}

changed() { [[ -d $ws/.git ]] && g add -A && ! g diff --cached --quiet dm-ai-base; }

show() { g --no-pager diff --cached --stat dm-ai-base; echo; g diff --cached dm-ai-base; }

apply() {
  local patch
  patch=$(mktemp --suffix=.patch)
  g diff --cached --binary dm-ai-base >"$patch"
  chmod 644 "$patch"
  echo "Applying: rebuilding (log: /var/log/dm-apply.log)"
  if sudo /run/current-system/sw/bin/dm-apply --patch "$patch"; then
    rm -f "$patch"
    fresh
    echo "Done. The previous version is in the boot menu if anything misbehaves."
  else
    rm -f "$patch"
    echo "Not applied; the changes are still here (dm-ai to continue, dm-ai reset to drop them)." >&2
    return 1
  fi
}

case ${1-} in
  diff)
    if changed; then show; else echo "No changes."; fi
    exit 0
    ;;
  apply)
    if changed; then apply; else echo "No changes to apply."; fi
    exit
    ;;
  reset)
    fresh
    echo "Changes dropped."
    exit 0
    ;;
  -h | --help | help)
    cat <<'HELP'
dm-ai                          start the agent, then describe the change
dm-ai "install tailscale"      start it with the request
dm-ai diff                     changes not applied yet
dm-ai apply                    apply them (password, rebuild)
dm-ai reset                    drop them
DM_AI_AGENT=claude|codex|opencode picks the agent when several are installed.
HELP
    exit 0
    ;;
esac

agent=${DM_AI_AGENT:-}
if [[ -z $agent ]]; then
  for a in claude codex opencode; do
    if command -v "$a" >/dev/null; then agent=$a; break; fi
  done
fi
if [[ -z $agent ]] || ! command -v "$agent" >/dev/null; then
  echo "dm-ai: no AI agent installed. Tick Claude Code, Codex or opencode in the Dev Machines app," >&2
  echo "then run dm-ai again. The first start asks you to log in." >&2
  exit 1
fi

if changed; then
  echo "Continuing with changes not applied yet (dm-ai diff shows them, dm-ai reset drops them)."
else
  fresh
fi
link_guide

# opencode takes the request as --prompt; Claude Code and Codex as it is
if [[ $agent == opencode && $# -gt 0 ]]; then set -- --prompt "$*"; fi
(cd "$ws" && "$agent" "$@") || true

if ! changed; then
  echo "No changes to this computer's config."
  exit 0
fi
echo
show
echo
read -rp "Apply these changes to this computer now? [y/N] " yes
if [[ $yes == [yY]* ]]; then
  apply
else
  echo "Kept for later: dm-ai apply, dm-ai to continue, dm-ai reset to drop them."
fi
