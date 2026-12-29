#!/bin/sh
# Orca's smoke tests, after the contract's (plans/01-orca-image.md, decision 9), with or without a harness on top. No
# network, a read-only root filesystem and a fresh HOME, as Angband runs agents (make smoke-orca-base).
set -u
fail=0
ok() { echo "PASS  $1"; }
ko() { echo "FAIL  $1"; fail=1; }
check() { name=$1; shift; if "$@" >/tmp/smoke.out 2>&1; then ok "$name"; else ko "$name: $(tail -3 /tmp/smoke.out | tr '\n' ' ')"; fi; }

n=$(keytool -list -cacerts -storepass changeit 2>/dev/null | grep -c trustedCertEntry)
[ "$n" = 0 ] && ok "an empty Java trust store" || ko "the Java trust store holds $n CAs"
for t in java scala-cli cs sbt orca; do command -v "$t" >/dev/null || ko "missing $t"; done
[ -x /usr/bin/kill ] && ok "/usr/bin/kill (Orca interrupts its agents with it)" || ko "no /usr/bin/kill"
check "cs version" cs version
check "sbt --script-version" sbt --script-version
[ "$COURSIER_REPOSITORIES" = "file:///opt/orca/coursier/https/repo1.maven.org/maven2|central" ] \
  && ok "COURSIER_REPOSITORIES: the image's repository, then Maven Central" || ko "COURSIER_REPOSITORIES=$COURSIER_REPOSITORIES"
# The native launchers' wrappers pass JAVA_TOOL_OPTIONS's -D options on, and nothing else.
props=$(JAVA_TOOL_OPTIONS='-Xmx1g -Da=1 -Db=x' sh -c '. /usr/local/lib/orca-trust-props; echo $props')
[ "$props" = "-Da=1 -Db=x" ] && ok "trust-props keeps the -D options" || ko "trust-props: '$props'"
[ "$(orca --version 2>/dev/null)" = "$ORCA_VERSION" ] && ok "orca --version: $ORCA_VERSION" || ko "orca --version: $(orca --version 2>&1 | tail -2)"
for f in /usr/share/orca/builtin-flows/*.sc /usr/share/angband-orca/flows/*.sc; do
  check "compile $(basename "$f"), no network" scala-cli compile --quiet --verbose --workspace /tmp/ws --dep "org.virtuslab::orca:$ORCA_VERSION" "$f"
done
# angband-orca's flows run by name: the orca wrapper linked them into Orca's global flows directory.
for n in quick_tested implement_tested; do
  orca view "$n" 2>/dev/null | grep -q "TestGate" && ok "orca resolves $n by name" || ko "orca view $n: $(orca view "$n" 2>&1 | tail -2 | tr '\n' ' ')"
done
# Orca's agent is the image's harness: a flow says which agents it uses before its first call, which fails here (no network).
# Without a harness's settings, that's Orca's default, claude.
agents() { # the agents a flow announces
  (r=$(mktemp -d); cd "$r" && git init -q && git -c user.name=t -c user.email=t@t commit -q --allow-empty -m t \
    && timeout 300 orca run quick "a task" 2>&1 </dev/null | grep -o 'agents: planning=.*')
}
want=claude; [ ! -r /usr/share/angband/orca.properties ] || want=$(sed -n 's/^codingAgent = //p' /usr/share/angband/orca.properties)
a=$(agents)
case "$a" in
  *"planning=$want:"*"coding=$want:"*"review=$want:"*) ok "Orca's agents: $want" ;;
  *) ko "Orca's agents, not $want: '$a'" ;;
esac
echo 'reviewAgent = codex' > "$HOME/.config/orca/settings.properties"
a=$(agents)
case "$a" in *"review=codex"*) ok "Orca's settings already in HOME, kept" ;; *) ko "Orca's settings in HOME: '$a'" ;; esac
# Orca and its flows came from the image's repository: nothing downloaded, nothing copied into coursier's cache.
n=$(find "$HOME/.cache/coursier" -name '*.jar' 2>/dev/null | wc -l)
[ "$n" -eq 0 ] && ok "no jar in HOME's coursier cache" || ko "$n jars in HOME's coursier cache"
# Nothing written outside HOME and /tmp (the root filesystem is read-only anyway when run as above).
exit $fail
