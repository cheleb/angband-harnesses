# angband-agent-base: Debian and Angband's agent image contract, nothing else. Harnesses go on top (harnesses/).
FROM debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979
# renovate: datasource=github-releases depName=cli/cli extractVersion=^v(?<version>.+)$
ARG GH_VERSION=2.108.0
# `contract` is a named context (docker-bake.hcl): this repository's contract/.
COPY --from=contract . /tmp/contract/
RUN sh /tmp/contract/install.sh && rm -rf /tmp/contract
LABEL io.angband.contract="1"
USER 10001
WORKDIR /workspace
CMD ["sleep", "infinity"]
