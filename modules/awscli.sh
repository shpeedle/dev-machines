#!/usr/bin/env bash
# AWS CLI v2, official installer into /usr/local, PGP-signature-verified.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

# AWS CLI Team signing key (keys/aws-cli.asc), copied from AWS's install docs:
# https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
# The fingerprint was cross-checked against keyserver.ubuntu.com. When AWS
# renews the key's expiry, refresh keys/aws-cli.asc from that page; the
# fingerprint stays the same.
AWS_KEY_FPR=FB5DB77FD5C118B80511ADA8A6310ACC4672475C

if have aws && [[ $DM_UPGRADE != 1 ]]; then
  log "AWS CLI already installed ($(aws --version))"
  exit 0
fi

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
url="https://awscli.amazonaws.com/awscli-exe-linux-$(kernel_arch).zip"
log "Downloading AWS CLI v2"
dl -o "$tmp/awscliv2.zip" "$url"
dl -o "$tmp/awscliv2.zip.sig" "$url.sig"
verify_gpg "$DM_ROOT/keys/aws-cli.asc" "$AWS_KEY_FPR" "$tmp/awscliv2.zip.sig" "$tmp/awscliv2.zip"
unzip -q "$tmp/awscliv2.zip" -d "$tmp"
sudo "$tmp/aws/install" --update --bin-dir /usr/local/bin --install-dir /usr/local/aws-cli
log "Installed $(/usr/local/bin/aws --version)"
