#!/bin/sh
# agy's smoke tests, after the contract's: the binary runs and takes the key's way, not Google's sign-in; the wrapper
# writes its settings, keeps what's there, and passes the arguments on.
set -u
fail=0
ok() { echo "PASS  $1"; }
ko() { echo "FAIL  $1"; fail=1; }

mkdir -p "$HOME" # as the pod's command does
v=$(agy --version 2>&1) && ok "agy --version: $v" || ko "agy --version: $v"
[ "$(/usr/share/angband/harnesses/antigravity --version 2>&1)" = "$v" ] && ok "its entry starts it" || ko "its entry doesn't start it"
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

# The organization's Gemini: a project, no key.
c=/usr/share/angband/google-credentials.json
jq -r .private_key "$c" | grep -q '^-----BEGIN PRIVATE KEY-----$' && [ "$(jq -r .token_uri "$c")" = https://oauth2.googleapis.com/token ] \
  && ok "the credentials file" || ko "the credentials file"
printf '#!/bin/sh\necho "$AGY_ADC_AUTH $GOOGLE_CLOUD_PROJECT $GOOGLE_CLOUD_LOCATION $GOOGLE_APPLICATION_CREDENTIALS"\n' > "$fake"
vertex() { env -u GEMINI_API_KEY HOME="$1" ANGBAND_AGY_BIN="$fake" GOOGLE_CLOUD_PROJECT=demo-proj agy -p hello; }
h=$(mktemp -d); out=$(vertex "$h")
g=.gemini/angband-google-credentials.json
[ "$out" = "true demo-proj global $h/$g" ] && [ ! -e "$h/$s" ] && ok "a project: Vertex AI, no settings written" || ko "a project: $out"
[ "$(jq -r '.project_id + " " + .token_uri' "$h/$g")" = "demo-proj https://oauth2.googleapis.com/token" ] \
  && [ "$(ls -A "$h/.gemini")" = "${g#.gemini/}" ] && ok "a project: in its credentials file" || ko "a project: $(ls -A "$h/.gemini")"
mkdir -p "$h/.gemini/antigravity-cli"; echo '{"modelProvider": "gemini", "model": "mine"}' > "$h/$s"; vertex "$h" >/dev/null
[ "$(jq -c . "$h/$s")" = '{"model":"mine"}' ] && ok "a project: the key's provider taken out, the rest kept" || ko "a project: $(cat "$h/$s")"
echo '{"modelProvider": "other"}' > "$h/$s"; vertex "$h" >/dev/null
[ "$(jq -r .modelProvider "$h/$s")" = other ] && ok "a project: another provider, kept" || ko "a project: $(cat "$h/$s")"
out=$(env HOME="$h" ANGBAND_AGY_BIN="$fake" GOOGLE_CLOUD_PROJECT=demo-proj GEMINI_API_KEY=placeholder agy -p hello)
[ "$out" = " demo-proj  " ] && ok "a project and a key: the key" || ko "a project and a key: $out"
exit $fail
