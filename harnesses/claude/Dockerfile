# Claude Code, on any base: `base` is a named context (docker-bake.hcl), angband-agent-base or another. Bumping it
# rebuilds nothing under it.

# npm installs claude's native binary for the target platform (an optional dependency per platform). The image gets
# only that binary: no Node, no npm.
FROM node:26-trixie-slim@sha256:a74d637856659a6f5bb7e8e815a0c9c0be1901711ae0d0279c1e8a53e8d0c27e AS build
# renovate: datasource=npm depName=@anthropic-ai/claude-code
ARG CLAUDE_CODE_VERSION=2.1.358
RUN npm install -g --no-fund --no-audit "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}"
# Its entry in the contract: the harness's name, linked to its program.
RUN mkdir -p /out/harnesses && ln -s /usr/local/bin/claude /out/harnesses/claude

FROM base
# claude on the PATH is a wrapper: it marks claude's first-run setup done, whose login step would call a host agents
# can't reach (wrapper.sh).
COPY --link --chmod=755 wrapper.sh /usr/local/bin/claude
COPY --link --from=build /out/harnesses/ /usr/share/angband/harnesses/
LABEL io.angband.harness.claude="claude"
# claude's settings that don't depend on the cluster: no update checks or telemetry, the system ripgrep.
ENV CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 DISABLE_AUTOUPDATER=1 USE_BUILTIN_RIPGREP=0
# Last: a new version changes this layer alone.
COPY --link --from=build /usr/local/lib/node_modules/@anthropic-ai/claude-code/bin/claude.exe /usr/local/lib/angband/claude
