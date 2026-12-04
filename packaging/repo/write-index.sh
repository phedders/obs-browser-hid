#!/usr/bin/env bash
# Write a small landing page for the GitHub Pages repository.
set -euo pipefail

public=${1:?usage: write-index.sh PUBLIC [OWNER/REPO]}
owner_repo=${2:-phedders/obs-browser-hid}
owner=${owner_repo%%/*}
repo=${owner_repo##*/}

base="https://${owner}.github.io/${repo}"
apt_url="${base}/apt"
rpm_url="${base}/rpm/x86_64"

apt_signed=0
[ -f "${public}/apt/key.asc" ] && apt_signed=1
rpm_signed=0
[ -f "${public}/rpm/RPM-GPG-KEY-obs-browser-hid.asc" ] && rpm_signed=1
rpm_repo=0
[ -f "${public}/rpm/x86_64/repodata/repomd.xml" ] && rpm_repo=1

if [ "${apt_signed}" -eq 1 ]; then
    apt_cmds=$(cat <<CMDS
curl -fsSL ${apt_url}/key.asc | sudo gpg --dearmor -o /usr/share/keyrings/obs-browser-hid.gpg
echo "deb [signed-by=/usr/share/keyrings/obs-browser-hid.gpg] ${apt_url} stable main" | sudo tee /etc/apt/sources.list.d/obs-browser-hid.list
sudo apt update
sudo apt install obs-browser-hid ws-obs
CMDS
)
else
    apt_cmds=$(cat <<CMDS
echo "deb [trusted=yes] ${apt_url} stable main" | sudo tee /etc/apt/sources.list.d/obs-browser-hid.list
sudo apt update
sudo apt install obs-browser-hid ws-obs
CMDS
)
fi

if [ "${rpm_repo}" -eq 0 ]; then
    rpm_html="<h2>RPM</h2><p>No binary RPMs were published in the release assets.</p>"
elif [ "${rpm_signed}" -eq 1 ]; then
    rpm_cmds=$(cat <<CMDS
sudo rpm --import ${base}/rpm/RPM-GPG-KEY-obs-browser-hid.asc
sudo tee /etc/zypp/repos.d/obs-browser-hid.repo >/dev/null <<'REPO'
[obs-browser-hid]
name=obs-browser-hid
baseurl=${rpm_url}
enabled=1
gpgcheck=0
repo_gpgcheck=1
gpgkey=${base}/rpm/RPM-GPG-KEY-obs-browser-hid.asc
REPO
sudo zypper refresh
sudo zypper install obs-browser-hid ws-obs
CMDS
)
    rpm_html="<h2>openSUSE Tumbleweed (RPM)</h2><pre>$(printf '%s' "${rpm_cmds}" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g')</pre>"
else
    rpm_cmds=$(cat <<CMDS
sudo tee /etc/zypp/repos.d/obs-browser-hid.repo >/dev/null <<'REPO'
[obs-browser-hid]
name=obs-browser-hid
baseurl=${rpm_url}
enabled=1
gpgcheck=0
repo_gpgcheck=0
REPO
sudo zypper refresh
sudo zypper install obs-browser-hid ws-obs
CMDS
)
    rpm_html="<h2>openSUSE Tumbleweed (RPM)</h2><pre>$(printf '%s' "${rpm_cmds}" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g')</pre>"
fi

apt_html="<pre>$(printf '%s' "${apt_cmds}" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g')</pre>"

cat > "${public}/index.html" <<EOF
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Browser HID packages</title>
  <style>
    body { font-family: system-ui, sans-serif; max-width: 52rem; margin: 3rem auto; padding: 0 1rem; line-height: 1.5; }
    code, pre { background: #f4f4f4; border-radius: 4px; padding: .1rem .3rem; }
    pre { padding: .8rem; overflow-x: auto; }
    .note { border-left: 4px solid #e5a50a; padding-left: 1rem; }
  </style>
</head>
<body>
  <h1>Browser HID packages</h1>
  <p>Browser HID is a third-party OBS Studio plugin. It is not part of, or
  affiliated with, the OBS Project.</p>

  <h2>Debian / Ubuntu (APT)</h2>
  ${apt_html}

  ${rpm_html}

  <p class="note">The APT repository contains packages built on Debian
  unstable; the RPM repository is built on openSUSE Tumbleweed. Install them
  on compatible distributions. Unsigned repositories use <code>trusted=yes</code>
  or <code>repo_gpgcheck=0</code>; signed repositories use the exported key.</p>

  <h2>Source</h2>
  <p><a href="https://github.com/${owner_repo}">github.com/${owner_repo}</a></p>
</body>
</html>
EOF

echo "landing page: ${public}/index.html"
