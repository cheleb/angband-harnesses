#!/bin/sh
# An image's labels say what its contract files say (make smoke-images, on the host): the version, and each harness with
# its program. Angband reads the files; the labels are for people and registries.
set -eu
image=$1
files=$(docker run --rm --network none "$image" sh -c 'echo "contract=$(cat /usr/share/angband/contract)"
for h in /usr/share/angband/harnesses/*; do [ -L "$h" ] && echo "harness.${h##*/}=$(basename "$(readlink "$h")")"; done; true' | sort)
labels=$(docker image inspect "$image" | jq -r '.[0].Config.Labels | to_entries[] | select(.key | startswith("io.angband.")) | "\(.key | ltrimstr("io.angband."))=\(.value)"' | sort)
if [ "$files" = "$labels" ]; then echo "PASS  labels: $(echo $labels)"; else echo "FAIL  labels: $(echo $labels); files: $(echo $files)"; exit 1; fi
