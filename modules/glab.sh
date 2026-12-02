#!/usr/bin/env bash
# GitLab CLI: official .deb from GitLab's releases, sha256-verified.
# (Ubuntu's own glab package is far behind.)
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if have glab && [[ $DM_UPGRADE != 1 ]]; then
  log "GitLab CLI already installed ($(glab --version | sed -n 1p))"
  exit 0
fi

api='https://gitlab.com/api/v4/projects/gitlab-org%2Fcli/releases/permalink/latest'
tag=$(dl "$api" | jq -r .tag_name)            # e.g. v1.134.0
file="glab_${tag#v}_linux_$(deb_arch).deb"
base="https://gitlab.com/gitlab-org/cli/-/releases/$tag/downloads"

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
log "Downloading $file"
dl -o "$tmp/$file" "$base/$file"
dl -o "$tmp/checksums.txt" "$base/checksums.txt"
(cd "$tmp" && grep " $file\$" checksums.txt | sha256sum -c --quiet) || die "Checksum FAILED for $file"
log "Checksum OK: $file"
apt_install "$tmp/$file"
