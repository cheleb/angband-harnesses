#!/bin/sh
# agy, as agents run it: the real binary, after telling it to use the Gemini API key.
#
# An agent's agy gets its credential from the environment (GEMINI_API_KEY, a placeholder angband-authz swaps). agy uses
# it only if its settings say `"modelProvider": "gemini"`: otherwise it waits for a Google sign-in, which no agent can do.
# A provider already chosen there is kept, and so is a file jq can't read.
#
# A HOME with no settings yet also gets a model: agy's own default, Gemini 4 Neon, answers no request at all on a free
# key. Change it with /model or --model. agy knows its models by these exact names, and replaces one it doesn't know with
# its default: smoke.sh checks this one.
#
# The first interactive start is left as it is: it shows Google's terms and asks whether Google may use the
# interactions. That's for the person to read and answer; it needs no network, and HOME remembers it.
set -u
real=${ANGBAND_AGY_BIN:-/usr/local/lib/angband/agy}
d=$HOME/.gemini/antigravity-cli
f=$d/settings.json
if ! jq -e '.modelProvider' "$f" >/dev/null 2>&1; then
  old=$(umask); umask 077
  tmp=$(mktemp "${TMPDIR:-/tmp}/agy-settings.XXXXXX") && {
    if [ ! -s "$f" ]; then
      mkdir -p "$d" && echo '{"modelProvider": "gemini", "model": "Gemini 3.6 Flash (Low)"}' >"$tmp" && cat "$tmp" >"$f"
    elif jq '.modelProvider = "gemini"' "$f" >"$tmp" 2>/dev/null; then
      cat "$tmp" >"$f"
    fi
    rm -f "$tmp"
  }
  umask "$old"
fi
exec "$real" "$@"
