#!/usr/bin/env bash
# Build a flat APT repository from every .deb found under DOWNLOADS.
#
# Layout:
#   PUBLIC/apt/pool/main/*.deb
#   PUBLIC/apt/dists/stable/main/binary-amd64/Packages{,.gz,.xz}
#   PUBLIC/apt/dists/stable/Release
#
# The repository is unsigned here; sign-repos.sh adds Release.gpg/InRelease.
set -euo pipefail

downloads=${1:?usage: build-apt-repo.sh DOWNLOADS PUBLIC}
public=${2:?usage: build-apt-repo.sh DOWNLOADS PUBLIC}

root="${public}/apt"
pool="${root}/pool/main"
dist="${root}/dists/stable"
component="${dist}/main/binary-amd64"

command -v dpkg-scanpackages >/dev/null || {
    echo "dpkg-scanpackages is required (dpkg-dev)" >&2
    exit 1
}
command -v apt-ftparchive >/dev/null || {
    echo "apt-ftparchive is required (apt-utils)" >&2
    exit 1
}

rm -rf "${root}"
mkdir -p "${pool}" "${component}"

find "${downloads}" -type f -name '*.deb' -exec cp -n {} "${pool}/" \;

if ! find "${pool}" -maxdepth 1 -name '*.deb' -print -quit | grep -q .; then
    echo "no .deb files found under ${downloads}" >&2
    exit 1
fi

(
    cd "${root}"
    dpkg-scanpackages --multiversion pool/main /dev/null > \
        "dists/stable/main/binary-amd64/Packages"
)

gzip -9c "${component}/Packages" > "${component}/Packages.gz"
xz -9c "${component}/Packages" > "${component}/Packages.xz"

apt-ftparchive \
    -o APT::FTPArchive::Release::Origin=obs-browser-hid \
    -o APT::FTPArchive::Release::Label=obs-browser-hid \
    -o APT::FTPArchive::Release::Suite=stable \
    -o APT::FTPArchive::Release::Codename=stable \
    -o APT::FTPArchive::Release::Architectures=amd64 \
    -o APT::FTPArchive::Release::Components=main \
    -o APT::FTPArchive::Release::Description="Browser HID packages for OBS Studio" \
    release "${dist}" > "${dist}/Release.tmp"
mv "${dist}/Release.tmp" "${dist}/Release"

echo "APT repository: ${root}"
