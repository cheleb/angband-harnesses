# Antigravity CLI (agy), on any base, like claude's: `base` is a named context (docker-bake.hcl).

FROM debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979 AS build
ARG TARGETARCH
# renovate: datasource=github-releases depName=google-antigravity/antigravity-cli
ARG AGY_VERSION=1.6.4
# From the release's assets on GitHub; a version bump must update them too.
ARG AGY_SHA256_AMD64=67034c90fbd89a50bf474a1031c2aef8a4af9233ee9bab085a103636cd417ff0
ARG AGY_SHA256_ARM64=eeade1b2b4f13bb950c1eceea202ba3ed3476ddc09a356ee442c711293361564
RUN set -eu; \
    apt-get update; apt-get install -y --no-install-recommends ca-certificates curl; \
    case "$TARGETARCH" in \
      amd64) arch=x64 sum=$AGY_SHA256_AMD64 ;; \
      arm64) arch=arm64 sum=$AGY_SHA256_ARM64 ;; \
      *) echo "unsupported architecture $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    curl -fsSL --retry 3 -o /tmp/agy.tgz "https://github.com/google-antigravity/antigravity-cli/releases/download/$AGY_VERSION/agy_cli_linux_$arch.tar.gz"; \
    echo "$sum  /tmp/agy.tgz" | sha256sum -c -; \
    tar -xzf /tmp/agy.tgz -C /tmp --no-same-owner antigravity; \
    install -D -m 755 /tmp/antigravity /out/agy

FROM base
# agy on the PATH is a wrapper: without a setting it writes, agy ignores the key and waits for a Google sign-in
# (wrapper.sh).
COPY --link --chmod=755 wrapper.sh /usr/local/bin/agy
# For Orca, on its base: the orca wrapper gives it to a HOME that has no settings (orca/orca).
COPY --link --chmod=644 orca.properties /usr/share/angband/orca.properties
# The binary knows it; agy's documentation doesn't.
ENV AGY_CLI_DISABLE_AUTO_UPDATE=1
# Last: a new version changes this layer alone.
COPY --link --from=build /out/agy /usr/local/lib/angband/agy
