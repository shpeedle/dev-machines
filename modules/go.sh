#!/usr/bin/env bash
# Go: official tarball into /usr/local/go, checksum-verified.
# GO_VERSION pins a version (e.g. 1.25.4); default is the latest stable.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

current=$(/usr/local/go/bin/go env GOVERSION 2>/dev/null || true)
if [[ -n $current && $DM_UPGRADE != 1 && -z ${GO_VERSION:-} ]]; then
  log "Go already installed ($current)"
else
  want="${GO_VERSION:-$(dl 'https://go.dev/VERSION?m=text' | sed -n 1p)}"
  [[ $want == go* ]] || want="go$want"
  if [[ $current == "$want" ]]; then
    log "Go $want already installed"
  else
    file="$want.linux-$(deb_arch).tar.gz"
    sha=$(dl 'https://go.dev/dl/?mode=json&include=all' |
      jq -r --arg f "$file" '.[].files[] | select(.filename == $f) | .sha256')
    [[ -n $sha ]] || die "No checksum found for $file"
    tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
    log "Downloading $file"
    dl -o "$tmp/$file" "https://go.dev/dl/$file"
    echo "$sha  $tmp/$file" | sha256sum -c --quiet
    sudo rm -rf /usr/local/go
    sudo tar -C /usr/local -xzf "$tmp/$file"
    log "Installed $(/usr/local/go/bin/go version)"
  fi
fi
