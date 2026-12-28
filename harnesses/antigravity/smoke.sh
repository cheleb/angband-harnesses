#!/bin/sh
# agy's smoke tests, after the contract's: the binary runs and takes the key's way, not Google's sign-in; the wrapper
# writes its settings, keeps what's there, and passes the arguments on.
set -u
fail=0
ok() { echo "PASS  $1"; }
ko() { echo "FAIL  $1"; fail=1; }

mkdir -p "$HOME" # as the pod's command does
v=$(agy --version 2>&1) && ok "agy --version: $v" || ko "agy --version: $v"
[ "${AGY_CLI_DISABLE_AUTO_UPDATE:-}" = 1 ] && ok "agy's settings" || ko "agy's settings"
# Without the provider's setting, this waits a minute for a sign-in.
out=$(env -u GEMINI_API_KEY timeout 20 agy -p hello </dev/null 2>&1); code=$?
case "$code $out" in
  "1 "*GEMINI_API_KEY*) ok "no key: refused at once, no sign-in" ;;
  *) ko "no key: exit $code, $out" ;;
esac
model=$(jq -r .model "$HOME/.gemini/antigravity-cli/settings.json")
GEMINI_API_KEY=placeholder timeout 30 agy models 2>/dev/null | cut -f2 | grep -qxF "$model" \
  && ok "agy knows the model $model" || ko "agy doesn't list the model '$model': it would use its default"

fake=$(mktemp); printf '#!/bin/sh\necho "real agy: $*"\n' > "$fake"; chmod 755 "$fake"
run() { # run HOME: the wrapper, with an agy that prints its arguments
  out=$(env HOME="$1" ANGBAND_AGY_BIN="$fake" agy -p "hello world")
  [ "$out" = "real agy: -p hello world" ] || ko "the wrapper's arguments: $out"
}
s=.gemini/antigravity-cli/settings.json
with() { h=$(mktemp -d); mkdir -p "$h/.gemini/antigravity-cli"; printf '%s' "$1" > "$h/$s"; run "$h"; }
h=$(mktemp -d); run "$h"
[ "$(jq -r .modelProvider "$h/$s")" = gemini ] && [ "$(stat -c %a "$h/$s")" = 600 ] \
  && ok "a fresh HOME: the provider set, mode 600" || ko "a fresh HOME: $(cat "$h/$s")"
[ ! -e "$h/.gemini/antigravity-cli/cache/onboarding.json" ] \
  && ok "Google's terms are left for the person to answer" || ko "the wrapper answered agy's setup"
with '{"model": "mine", "trustedWorkspaces": ["/workspace"]}'
[ "$(jq -c '[.modelProvider, .model, .trustedWorkspaces]' "$h/$s")" = '["gemini","mine",["/workspace"]]' ] \
  && ok "agy's own file, kept" || ko "agy's own file: $(cat "$h/$s")"
with '{"modelProvider": "other"}'
[ "$(jq -c . "$h/$s")" = '{"modelProvider":"other"}' ] && ok "another provider, kept" || ko "another provider: $(cat "$h/$s")"
with 'not json'
[ "$(cat "$h/$s")" = "not json" ] && ok "not JSON: left alone" || ko "not JSON: $(cat "$h/$s")"
exit $fail
