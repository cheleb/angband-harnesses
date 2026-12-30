#!/bin/sh
# Angband's agent image contract, version 2 (angband-synth, docs/guide/10-agent-images.md), on a Debian image: git, gh,
# curl, the tools the harnesses' wrappers need, user 10001 and the contract file. Every base runs it, as root:
#   COPY --from=contract . /tmp/contract/
#   RUN GH_VERSION=… sh /tmp/contract/install.sh
# KEEP_CA=1 leaves Debian's CA bundle in place, for a base with downloads of its own to do: it then runs
# `dpkg --purge ca-certificates` itself, last. No image may keep one: clients trust only the CA the pod mounts.
set -eu
here=$(dirname "$0")

# gh from GitHub's apt repository (Debian's is two years old). Its signing key is kept in this repository (fingerprint
# 7F38BBB59D064DBCB3D84D725612B36462313325), so the build downloads no key.
install -D -m 644 "$here/github-cli.asc" /etc/apt/keyrings/github-cli.asc
apt-get update
apt-get install -y --no-install-recommends ca-certificates curl git jq ripgrep
echo "deb [signed-by=/etc/apt/keyrings/github-cli.asc] https://cli.github.com/packages stable main" \
  > /etc/apt/sources.list.d/github-cli.list
apt-get update
apt-get install -y --no-install-recommends "gh=${GH_VERSION:?}"
rm /etc/apt/sources.list.d/github-cli.list
rm -rf /var/lib/apt/lists/*

# The home is Angband's HOME for agents, on the workspace volume: scala-cli (a native binary) and the JVM take it from
# /etc/passwd, not from $HOME.
groupadd -g 10001 agent
useradd -u 10001 -g 10001 -M -d /workspace/home -s /bin/sh agent
# harnesses/ is empty here: each harness's recipe adds its entry, its name linked to its program.
mkdir -p /usr/share/angband/harnesses
echo 2 > /usr/share/angband/contract

if [ "${KEEP_CA:-}" != 1 ]; then
  dpkg --purge ca-certificates
  test ! -e /etc/ssl/certs/ca-certificates.crt
fi
