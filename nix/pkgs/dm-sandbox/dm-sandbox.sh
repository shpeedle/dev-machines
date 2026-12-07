# dm-sandbox CMD [ARGS...]: run an AI agent in bubblewrap. claude, codex and
# opencode start through it on their own (nix/modules/sandbox.nix).
#
# Inside:
#   the project (the git repo, or the folder it started in)  read and write
#   the agent's own folders (login, history)                  read and write
#   the rest of home     a throwaway copy: writes work, and vanish at the end
#   secrets (~/.ssh, ~/.gnupg, cloud and gh logins, browser profiles, other
#   agents' logins)                                           hidden
#   the system                                                read-only
#   sudo, D-Bus, systemd --user, Docker/Podman sockets, the display  none
#   network, nix builds, the ssh agent (git push over ssh)    yes
#   .git/hooks and .git/config     read-only: git runs them outside later
#
# DM_SANDBOX_GH=1 lets the GitHub CLI's login in (for gh pr create, git push
# over https). DM_NO_SANDBOX=1 runs the agent without the sandbox.

# dm-sandbox --status: "<sandboxed> <not sandboxed>", counting the AI agents
# running now (for the bar's shield, nix/pkgs/dm-sandbox/bar-plugin). One in
# another mount namespace than this is in a sandbox; that can't be faked
# from outside one.
if [[ ${1-} == --status ]]; then
  self=$(readlink /proc/self/ns/mnt)
  boxed=0 open=0
  for p in /proc/[0-9]*; do
    read -r comm <"$p/comm" 2>/dev/null || continue
    case $comm in
      claude | codex | opencode | .claude* | .codex* | .opencode*) ;;
      *) continue ;;
    esac
    ns=$(readlink "$p/ns/mnt" 2>/dev/null) || continue
    if [[ $ns == "$self" ]]; then open=$((open + 1)); else boxed=$((boxed + 1)); fi
  done
  echo "$boxed $open"
  exit 0
fi

if [[ -n ${DM_NO_SANDBOX-} || -n ${DM_SANDBOXED-} ]]; then exec "$@"; fi
(($# > 0)) || { echo "usage: dm-sandbox CMD [ARGS...]" >&2; exit 2; }

h=$HOME
uid=$(id -u)
agent=$(basename "$1")

# Each agent's own files; all of them are hidden from the others
own() {
  case $1 in
    claude) echo .claude .claude.json ;;
    codex) echo .codex ;;
    opencode) echo .config/opencode .local/share/opencode .local/state/opencode .cache/opencode ;;
  esac
}
read -ra agents_files <<<"$(own claude) $(own codex) $(own opencode)"
read -ra mine <<<"$(own "$agent")"
secrets=(
  .ssh .gnupg .password-store .local/share/keyrings
  .aws .azure .config/gcloud .kube .docker .config/rclone .config/op .config/Bitwarden
  .netrc .git-credentials .config/git/credentials .npmrc .pypirc .cargo/credentials.toml .pgpass
  .mozilla .librewolf .config/google-chrome .config/chromium .config/BraveSoftware
  .thunderbird .config/Slack .config/discord .config/Signal
  "${agents_files[@]}"
)
if [[ -z ${DM_SANDBOX_GH-} ]]; then secrets+=(.config/gh .config/hub); fi

a=(
  --ro-bind / /
  --dev /dev
  --proc /proc
  --tmpfs /tmp
  # Home: a throwaway layer over the real one
  --overlay-src "$h" --tmp-overlay "$h"
  # Ways out of the sandbox: the session's D-Bus, systemd --user, Wayland,
  # Podman (all in /run/user/UID), the system bus, Docker
  --unshare-pid --unshare-ipc --unshare-uts --unshare-cgroup-try
  --die-with-parent
  --unsetenv DBUS_SESSION_BUS_ADDRESS --unsetenv WAYLAND_DISPLAY --unsetenv DISPLAY
  --setenv DM_SANDBOXED 1
)
for d in "/run/user/$uid" /run/dbus; do
  if [[ -d $d ]]; then a+=(--tmpfs "$d"); fi
done
[[ -S /run/docker.sock ]] && a+=(--ro-bind /dev/null /run/docker.sock)
[[ -z ${DM_SANDBOX_GH-} ]] && a+=(--unsetenv GH_TOKEN --unsetenv GITHUB_TOKEN)

for s in "${secrets[@]}"; do
  if [[ -d $h/$s ]]; then a+=(--tmpfs "$h/$s")
  elif [[ -e $h/$s ]]; then a+=(--ro-bind /dev/null "$h/$s")
  fi
done

# The agent's own files, made first so a login is kept
for f in "${mine[@]}"; do
  if [[ $f == *.json ]]; then [[ -e $h/$f ]] || echo '{}' >"$h/$f"
  else mkdir -p "$h/$f"
  fi
  a+=(--bind "$h/$f" "$h/$f")
done

# ssh-agent: keys can be used for git push, not read
if [[ -S ${SSH_AUTH_SOCK-} ]]; then a+=(--bind "$SSH_AUTH_SOCK" "$SSH_AUTH_SOCK"); fi

# The project: the whole git repo (and a worktree's main .git), else this
# folder. Not home itself, /, or /tmp: then nothing outside the agent's
# own files is kept.
project=$(git rev-parse --show-toplevel 2>/dev/null) || project=$PWD
gitdir=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || gitdir=
case $project in
  / | "$h" | /tmp)
    echo "dm-sandbox: started in $project, so changes to files aren't kept; start the agent in a project folder." >&2
    gitdir= ;;
  *)
    if [[ -w $project ]]; then a+=(--bind "$project" "$project")
    else echo "dm-sandbox: $project is read-only here." >&2; gitdir=
    fi ;;
esac
if [[ -n $gitdir && -w $gitdir ]]; then
  mkdir -p "$gitdir/hooks"
  a+=(--bind "$gitdir" "$gitdir" --ro-bind "$gitdir/hooks" "$gitdir/hooks")
  [[ -e $gitdir/config ]] && a+=(--ro-bind "$gitdir/config" "$gitdir/config")
fi

exec bwrap "${a[@]}" --chdir "$PWD" -- "$@"
