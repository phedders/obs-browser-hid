#!/usr/bin/env bash
# Sign the APT and RPM repository metadata when GPG_PRIVATE_KEY is set.
#
# GPG_PRIVATE_KEY must be an ASCII-armoured, passphrase-less private key.
# Without it the repositories are left unsigned.
set -euo pipefail

public=${1:?usage: sign-repos.sh PUBLIC}

if [ -z "${GPG_PRIVATE_KEY:-}" ]; then
    echo "GPG_PRIVATE_KEY is not set; leaving the repositories unsigned"
    exit 0
fi

command -v gpg >/dev/null || {
    echo "gpg is required to sign the repositories" >&2
    exit 1
}

export GNUPGHOME
GNUPGHOME=$(mktemp -d)
trap 'rm -rf "${GNUPGHOME}"' EXIT

printf '%s\n' "${GPG_PRIVATE_KEY}" | gpg --batch --import >/dev/null 2>&1

key=$(gpg --batch --list-secret-keys --with-colons 2>/dev/null |
    awk -F: '/^sec:/ { print $5; exit }')
if [ -z "${key}" ]; then
    echo "could not find an imported secret key" >&2
    exit 1
fi

apt_dist="${public}/apt/dists/stable"
if [ -f "${apt_dist}/Release" ]; then
    gpg --batch --yes --armor --detach-sign --local-user "${key}" \
        --output "${apt_dist}/Release.gpg" "${apt_dist}/Release"
    gpg --batch --yes --clearsign --local-user "${key}" \
        --output "${apt_dist}/InRelease" "${apt_dist}/Release"
    gpg --batch --yes --armor --export "${key}" > "${public}/apt/key.asc"
fi

rpm_repomd="${public}/rpm/x86_64/repodata/repomd.xml"
if [ -f "${rpm_repomd}" ]; then
    gpg --batch --yes --armor --detach-sign --local-user "${key}" \
        --output "${rpm_repomd}.asc" "${rpm_repomd}"
    mkdir -p "${public}/rpm"
    gpg --batch --yes --armor --export "${key}" > \
        "${public}/rpm/RPM-GPG-KEY-obs-browser-hid.asc"
fi

echo "repository metadata signed with key ${key}"
