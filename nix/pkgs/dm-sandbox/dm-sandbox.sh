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

# dm-sandbox --list: one line per AI agent running now, tab-separated:
#   sandboxed|open  agent  pid  start (Unix time)  folder it runs in
# dm-sandbox --status: "<sandboxed> <open>", the counts.
# For the bar's shield (nix/pkgs/dm-sandbox/bar-plugin). One in another
# mount namespace than this is in a sandbox; that can't be faked from
# outside one.
if [[ ${1-} == --list || ${1-} == --status ]]; then
  self=$(readlink /proc/self/ns/mnt)
  boot=0
  while read -r key val _; do
    if [[ $key == btime ]]; then boot=$val; break; fi
  done </proc/stat
  boxed=0 open=0
  for p in /proc/[0-9]*; do
    read -r comm <"$p/comm" 2>/dev/null || continue
    case $comm in
      claude | .claude*) agent=claude ;;
      codex | .codex*) agent=codex ;;
      opencode | .opencode*) agent=opencode ;;
      *) continue ;;
    esac
    ns=$(readlink "$p/ns/mnt" 2>/dev/null) || continue
    if [[ $ns == "$self" ]]; then state=open open=$((open + 1))
    else state=sandboxed boxed=$((boxed + 1))
    fi
    if [[ $1 == --list ]]; then
      # /proc/PID/stat field 22: start, in ticks (100 a second) after boot
      stat=$(<"$p/stat") || continue
      read -ra f <<<"${stat##*) }"
      cwd=$(readlink "$p/cwd" 2>/dev/null) || cwd=
      printf '%s\t%s\t%s\t%s\t%s\n' "$state" "$agent" "${p#/proc/}" "$((boot + f[19] / 100))" "$cwd"
    fi
  done
  if [[ $1 == --status ]]; then echo "$boxed $open"; fi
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
  # Ways out of the sandbox: the session's D-Bus, systemd --user, Wayland,
  # Podman (all in /run/user/UID), the system bus, Docker
  --unshare-pid --unshare-ipc --unshare-uts --unshare-cgroup-try
  --die-with-parent
  --unsetenv DBUS_SESSION_BUS_ADDRESS --unsetenv WAYLAND_DISPLAY --unsetenv DISPLAY
  --setenv DM_SANDBOXED 1
)

# Home: a throwaway layer over the real one. In a user namespace the kernel
# won't make an overlay (EINVAL) over a folder with another mount inside it,
# such as a FUSE mount (~/.gvfs, sshfs, rclone). With mounts under home,
# home is a tmpfs instead: each top-level folder gets its own overlay, a
# folder holding a mount is read-only, and top-level files are copied in.
submounts=()
while read -r _ _ _ _ mp _; do
  mp=${mp//\\134/\\\\}
  mp=$(printf '%b' "$mp") # mountinfo writes " " as \040
  if [[ $mp == "$h"/* ]]; then submounts+=("$mp"); fi
done </proc/self/mountinfo
has_mount() {
  local m
  for m in "${submounts[@]}"; do [[ $m == "$1" || $m == "$1"/* ]] && return 0; done
  return 1
}
if ((${#submounts[@]} == 0)); then
  a+=(--overlay-src "$h" --tmp-overlay "$h")
else
  a+=(--perms 0700 --tmpfs "$h")
  shopt -s dotglob nullglob
  for p in "$h"/*; do
    if [[ -L $p ]]; then a+=(--symlink "$(readlink "$p")" "$p")
    elif [[ -d $p ]]; then
      if has_mount "$p"; then a+=(--ro-bind "$p" "$p")
      else a+=(--overlay-src "$p" --tmp-overlay "$p")
      fi
    elif [[ -f $p && -r $p ]] && (($(stat -c %s -- "$p") <= 16 * 1024 * 1024)); then
      exec {fd}<"$p"
      a+=(--perms "$(stat -c %a -- "$p")" --file "$fd" "$p")
    elif [[ -e $p ]]; then a+=(--ro-bind "$p" "$p") # big files, sockets
    fi
    # Anything else is a mount that doesn't answer (a dead FUSE mount): left out
  done
  shopt -u dotglob nullglob
fi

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
# (by its real path: bwrap can't mount on a symlink, and a link to it works)
if [[ -S ${SSH_AUTH_SOCK-} ]]; then
  sock=$(readlink -f "$SSH_AUTH_SOCK")
  a+=(--bind "$sock" "$sock")
fi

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
