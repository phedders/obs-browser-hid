#!/usr/bin/env bash
# Build a flat RPM repository from every binary .rpm under DOWNLOADS.
#
# Source RPMs are intentionally excluded; they are available from the GitHub
# release assets.
set -euo pipefail

downloads=${1:?usage: build-rpm-repo.sh DOWNLOADS PUBLIC}
public=${2:?usage: build-rpm-repo.sh DOWNLOADS PUBLIC}

root="${public}/rpm/x86_64"

command -v createrepo_c >/dev/null || {
    echo "createrepo_c is required" >&2
    exit 1
}

rm -rf "${public}/rpm"
mkdir -p "${root}"

find "${downloads}" -type f -name '*.rpm' ! -name '*.src.rpm' \
    -exec cp -n {} "${root}/" \;

if ! find "${root}" -maxdepth 1 -name '*.rpm' -print -quit | grep -q .; then
    echo "no binary .rpm files found under ${downloads}; leaving the RPM repository empty" >&2
    exit 0
fi

createrepo_c --update "${root}"

echo "RPM repository: ${root}"
