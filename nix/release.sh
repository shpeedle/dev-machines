#!/usr/bin/env bash
# Release the version in VERSION: tag main's HEAD v<VERSION> and move the
# `stable` branch (what installed machines follow) to it. Steps and the
# version scheme: docs/releasing.md.
set -euo pipefail
cd "$(dirname "$0")/.."

die() { echo "release: $*" >&2; exit 1; }

version=$(<VERSION)
tag=v$version
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "VERSION ($version) isn't MAJOR.MINOR.PATCH"
[[ $(git branch --show-current) == main ]] || die "not on main"
[[ -z $(git status --porcelain) ]] || die "uncommitted changes"
git fetch -q origin main stable 2>/dev/null || git fetch -q origin main
[[ $(git rev-parse HEAD) == $(git rev-parse origin/main) ]] || die "main isn't the same as origin/main (push or pull first)"
git rev-parse -q --verify "refs/tags/$tag" >/dev/null && die "$tag already exists: bump VERSION"
grep -q "^## $version\b" CHANGELOG.md || die "CHANGELOG.md has no '## $version' section"

# CI must have passed on this exact commit
conclusion=$(gh run list --workflow ci --commit "$(git rev-parse HEAD)" --json conclusion --jq '.[0].conclusion // ""')
[[ $conclusion == success ]] || die "CI on this commit: '${conclusion:-not run or still running}' (needs success)"

# The installer ISO is built and attached to the release by GitHub Actions
# (.github/workflows/iso.yml), not uploaded from here: much faster.
notes=$(awk -v v="## $version" '$0 == v {f = 1; next} /^## / {f = 0} f' CHANGELOG.md)

echo "Releasing $tag ($(git log -1 --format='%h %s'))"
read -rp "Tag it, move stable here and publish the release? [y/N] " yes
[[ $yes == [yY] ]] || exit 1

git tag -a "$tag" -m "dev-machines $version"
git push -q origin "$tag"
# Fast-forward only: stable never jumps backwards or sideways
git push -q origin "HEAD:refs/heads/stable"
gh release create "$tag" --verify-tag --title "dev-machines $version" --notes "$notes

**Install:** download \`dev-machines-installer-$version.iso\`, write it to a USB stick (balenaEtcher or GNOME Disks) and boot from it: [README](https://github.com/shpeedle/dev-machines#install). **Update** an installed machine: \`dm-update\`."
echo "Released $tag: https://github.com/shpeedle/dev-machines/releases/tag/$tag"
echo "Machines get it with dm-update. The ISO is attached in about 20 minutes:"
echo "  gh run list --workflow iso"
