#!/usr/bin/env bash
(
  set -e
  # Scope the ASCII-armored signing key to this repository.
  keyring=/etc/apt/keyrings/git-secret.asc
  key=$(mktemp)
  trap 'rm -f "$key"' EXIT
  wget -qO "$key" https://gitsecret.jfrog.io/artifactory/api/gpg/key/public
  sudo install -d -m 0755 /etc/apt/keyrings
  sudo install -m 0644 "$key" "$keyring"
  echo "deb [signed-by=$keyring] https://gitsecret.jfrog.io/artifactory/git-secret-deb git-secret main" |
    sudo tee /etc/apt/sources.list.d/git-secret.list >/dev/null

  sudo apt-get update --error-on=any
  # Debian may offer a higher revision of the same upstream release.
  sudo apt-get install -y git-secret/git-secret
  git secret --version
)
