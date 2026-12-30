#!/bin/sh
# The contract's smoke tests, for every image: no network, a read-only root, a fresh HOME, user 10001 (make smoke).
# What needs a gateway (each client's trust) is `angband check`'s, on a cluster.
set -u
fail=0
ok() { echo "PASS  $1"; }
ko() { echo "FAIL  $1"; fail=1; }
check() { name=$1; shift; if out=$("$@" 2>&1); then ok "$name"; else ko "$name: $(echo "$out" | tail -3 | tr '\n' ' ')"; fi; }

[ "$(id -u):$(id -g)" = 10001:10001 ] && ok "user 10001" || ko "user $(id -u):$(id -g)"
[ "$(cat /usr/share/angband/contract)" = 2 ] && ok "contract 2" || ko "contract file"
[ ! -e /etc/ssl/certs/ca-certificates.crt ] && ok "no system CA bundle" || ko "a system CA bundle"
[ "$(getent passwd 10001 | cut -d: -f6)" = /workspace/home ] && ok "home /workspace/home" || ko "home $(getent passwd 10001)"
# Each entry is a harness's program, or a link to one: Angband runs it to open the harness. A base has none.
for h in /usr/share/angband/harnesses/*; do
  [ -e "$h" ] || [ -L "$h" ] || continue
  [ -f "$h" ] && [ -x "$h" ] && ok "harness ${h##*/}: $(readlink "$h")" || ko "harness ${h##*/} is no program: $(readlink "$h")"
done
for t in sh mkdir sleep head tr grep curl jq rg; do command -v "$t" >/dev/null && ok "$t" || ko "missing $t"; done
check "git --version" git --version
check "gh --version" gh --version
. /etc/os-release
[ "$VERSION_CODENAME" = "${DEBIAN_RELEASE:?}" ] && ok "Debian $VERSION_CODENAME" || ko "Debian $VERSION_CODENAME, not $DEBIAN_RELEASE as the other bases"
exit $fail
