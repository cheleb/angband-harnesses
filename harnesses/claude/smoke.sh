#!/bin/sh
# claude's smoke tests, after the contract's: the binary runs, and the wrapper marks its first-run setup done, keeps the
# rest of ~/.claude.json, leaves alone a file it can't read as JSON, and passes the arguments on.
set -u
fail=0
ok() { echo "PASS  $1"; }
ko() { echo "FAIL  $1"; fail=1; }

mkdir -p "$HOME" # as the pod's command does
v=$(claude --version 2>&1) && ok "claude --version: $v" || ko "claude --version: $v"
[ "$(/usr/share/angband/harnesses/claude --version 2>&1)" = "$v" ] && ok "its entry starts it" || ko "its entry doesn't start it"
[ "${DISABLE_AUTOUPDATER:-}${USE_BUILTIN_RIPGREP:-}" = 10 ] && ok "claude's settings" || ko "claude's settings"

fake=$(mktemp); printf '#!/bin/sh\necho "real claude: $*"\n' > "$fake"; chmod 755 "$fake"
run() { # run HOME [VAR=value]: the wrapper, with a claude that prints its arguments
  h=$1; shift
  out=$(env HOME="$h" ANGBAND_CLAUDE_BIN="$fake" "$@" claude -p "hello world")
  [ "$out" = "real claude: -p hello world" ] || ko "the wrapper's arguments: $out"
}
h=$(mktemp -d); run "$h"
[ "$(jq .hasCompletedOnboarding "$h/.claude.json")" = true ] && [ "$(stat -c %a "$h/.claude.json")" = 600 ] \
  && ok "a fresh HOME: setup marked done, mode 600" || ko "a fresh HOME: $(ls -la "$h")"
h=$(mktemp -d); echo '{"numStartups": 3, "projects": {"/workspace": {"allowedTools": []}}}' > "$h/.claude.json"; run "$h"
[ "$(jq -c '[.hasCompletedOnboarding, .numStartups, (.projects | length)]' "$h/.claude.json")" = '[true,3,1]' ] \
  && ok "claude's own file, kept" || ko "claude's own file: $(cat "$h/.claude.json")"
h=$(mktemp -d); d=$(mktemp -d); run "$h" CLAUDE_CONFIG_DIR="$d"
[ "$(jq .hasCompletedOnboarding "$d/.claude.json")" = true ] && ok "CLAUDE_CONFIG_DIR" || ko "CLAUDE_CONFIG_DIR"
h=$(mktemp -d); printf 'not json' > "$h/.claude.json"; run "$h"
[ "$(cat "$h/.claude.json")" = "not json" ] && ok "not JSON: left alone" || ko "not JSON: $(cat "$h/.claude.json")"
exit $fail
