# The Orca agent image (plans/01-orca-image.md): Angband's agent image contract, version 1, plus a JDK, scala-cli,
# sbt, coursier's CLI and Orca. Orca and its built-in flows are resolved at build time, into a read-only repository
# that coursier reads before Maven Central: they never download anything. A project's own dependencies are
# downloaded at run time, through Angband's gateway and cache (Angband's plans/phase-7f-stage-2.md).

ARG ZULU=azul-zulu:21@sha256:a7ada469d641bc4ecc38783c5fba3914ed40632267609b7f1b73176a2e787e4a
# Only to install claude with npm (it needs Node 22 or later): the image gets the native binary alone.
ARG NODE=node:22-trixie-slim@sha256:f0960f8dc047f358e3fb428f36ccba21732194fa5f0cac849f401e63e62fb9e6

FROM ${NODE} AS claude-build
# renovate: datasource=npm depName=@anthropic-ai/claude-code
ARG CLAUDE_CODE_VERSION=2.1.358
RUN npm install -g --no-fund --no-audit "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}"

FROM ${ZULU}
ARG TARGETARCH
# renovate: datasource=github-releases depName=cli/cli extractVersion=^v(?<version>.+)$
ARG GH_VERSION=2.108.0
# renovate: datasource=github-releases depName=VirtusLab/scala-cli extractVersion=^v(?<version>.+)$
ARG SCALA_CLI_VERSION=1.20.0
# GitHub's digests of the release's launchers: update them with the version.
ARG SCALA_CLI_SHA256_AMD64=851f337e64168fcb884d747ec44d45ced66b4426ce2b0a1b95c920118e197d29
ARG SCALA_CLI_SHA256_ARM64=ee1dc0737db11ce554d3d409848161dc1f9234e6b340dd3ed115fa2aaa23fa6c
# renovate: datasource=github-releases depName=sbt/sbt extractVersion=^v(?<version>.+)$
ARG SBT_VERSION=2.1.4
# GitHub's digest of the release's sbt-<version>.tgz (the runner script and its launcher jar, for any architecture).
ARG SBT_SHA256=1b767fcb1627d05eb1ede04f2287b182ba053d17f1b4f768e14c8cc0e2d85405
# renovate: datasource=github-releases depName=coursier/coursier extractVersion=^v(?<version>.+)$
ARG COURSIER_VERSION=2.1.27
ARG COURSIER_SHA256_AMD64=9bf62b300a043260f39bc738ddb90dd02a1d2cc998931251614e1749d3231e07
ARG COURSIER_SHA256_ARM64=dc85935416e54047233a9ffa449636b02673c5d8bbb6468e949f2f4350f80df1
# renovate: datasource=maven depName=org.virtuslab:orca-shell_3
ARG ORCA_VERSION=0.2.3

# The contract layer, as Angband's images/agent, except the user's home: /workspace/home, Angband's HOME for agents
# (the workspace volume). scala-cli (a native binary) and the JVM take the home from /etc/passwd, not from $HOME.
# procps for /usr/bin/kill: Orca interrupts its agent CLIs with `kill -INT <pid>` when a turn settles, a program the
# JVM starts (a shell's builtin doesn't count). The rest: gh from GitHub's apt repository (its key kept in the repo,
# fingerprint 7F38BBB59D064DBCB3D84D725612B36462313325), user 10001, the contract file.
COPY github-cli.asc /etc/apt/keyrings/github-cli.asc
RUN set -eu; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates curl git ripgrep procps; \
    echo "deb [signed-by=/etc/apt/keyrings/github-cli.asc] https://cli.github.com/packages stable main" \
      > /etc/apt/sources.list.d/github-cli.list; \
    apt-get update; \
    apt-get install -y --no-install-recommends "gh=${GH_VERSION}"; \
    rm /etc/apt/sources.list.d/github-cli.list; \
    case "$TARGETARCH" in \
      amd64) arch=x86_64 sum=$SCALA_CLI_SHA256_AMD64 cssum=$COURSIER_SHA256_AMD64 ;; \
      arm64) arch=aarch64 sum=$SCALA_CLI_SHA256_ARM64 cssum=$COURSIER_SHA256_ARM64 ;; \
      *) echo "unsupported architecture $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    curl -fsSL -o /tmp/scala-cli.gz "https://github.com/VirtusLab/scala-cli/releases/download/v${SCALA_CLI_VERSION}/scala-cli-${arch}-pc-linux.gz"; \
    echo "$sum  /tmp/scala-cli.gz" | sha256sum -c -; \
    mkdir -p /opt/scala-cli; \
    gunzip -c /tmp/scala-cli.gz > /opt/scala-cli/scala-cli; \
    chmod 755 /opt/scala-cli/scala-cli; \
    rm /tmp/scala-cli.gz; \
    curl -fsSL -o /tmp/cs.gz "https://github.com/coursier/coursier/releases/download/v${COURSIER_VERSION}/cs-${arch}-pc-linux.gz"; \
    echo "$cssum  /tmp/cs.gz" | sha256sum -c -; \
    mkdir -p /opt/coursier; \
    gunzip -c /tmp/cs.gz > /opt/coursier/cs; \
    chmod 755 /opt/coursier/cs; \
    rm /tmp/cs.gz; \
    curl -fsSL -o /tmp/sbt.tgz "https://github.com/sbt/sbt/releases/download/v${SBT_VERSION}/sbt-${SBT_VERSION}.tgz"; \
    echo "$SBT_SHA256  /tmp/sbt.tgz" | sha256sum -c -; \
    tar -xzf /tmp/sbt.tgz -C /opt; \
    ln -s /opt/sbt/bin/sbt /usr/local/bin/sbt; \
    rm /tmp/sbt.tgz; \
    rm -rf /var/lib/apt/lists/*; \
    groupadd -g 10001 agent; \
    useradd -u 10001 -g 10001 -M -d /workspace/home -s /bin/sh agent; \
    mkdir -p /usr/share/angband; \
    echo 1 > /usr/share/angband/contract
COPY --from=claude-build /usr/local/lib/node_modules/@anthropic-ai/claude-code/bin/claude.exe /usr/local/bin/claude
COPY --chmod=755 scala-cli cs orca /usr/local/bin/
COPY --chmod=644 trust-props /usr/local/lib/orca-trust-props
# angband-orca's own flows (the built-in ones with the tests as a gate) and their shared code. The orca wrapper links
# the flows into Orca's global flows directory, in HOME, so they run by name.
COPY flows/ /usr/share/angband-orca/flows/
COPY lib/ /usr/share/angband-orca/lib/
LABEL io.angband.contract="1"
# COURSIER_REPOSITORIES: the image's repository (below), then Maven Central. coursier's cache is its default, in HOME
# (writable); a file: repository is read in place, never copied there.
ENV ORCA_VERSION=${ORCA_VERSION} \
    COURSIER_REPOSITORIES="file:///opt/orca/coursier/https/repo1.maven.org/maven2|central" \
    CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 DISABLE_AUTOUPDATER=1 USE_BUILTIN_RIPGREP=0
# Everything Orca and its built-in flows need, resolved now into a coursier cache, /opt/orca/coursier, whose
# https/repo1.maven.org/maven2 is laid out as a Maven repository: the image's repository, read-only at run time. The shell;
# every built-in flow compiled, as Orca's shell does (--dep pins the orca library); and a script with a built-in
# flow's own `//> using` lines, run once (what running a flow needs beyond compiling it). The flows, from the shell's
# jar, stay in /usr/share/orca for the smoke tests.
# scala-cli runs here without its wrapper (/opt/scala-cli/scala-cli), from Maven Central only.
RUN set -eu; \
    export HOME=/tmp/warm COURSIER_CACHE=/opt/orca/coursier COURSIER_REPOSITORIES=central; \
    mkdir -p /tmp/warm; cd /tmp/warm; \
    /opt/scala-cli/scala-cli run --server=false --jvm system --quiet --verbose --workspace /tmp/warm/ws \
      --dep "org.virtuslab::orca-shell:${ORCA_VERSION}" --main-class orca.shell.Main -- --version; \
    jar=$(find "$COURSIER_CACHE" -name "orca-shell_3-${ORCA_VERSION}.jar"); \
    mkdir -p /usr/share/orca && cd /usr/share/orca && "$JAVA_HOME/bin/jar" xf "$jar" orca/shell/flows; \
    mv orca/shell/flows builtin-flows && rm -rf orca && cd /tmp/warm; \
    for f in /usr/share/orca/builtin-flows/*.sc /usr/share/angband-orca/flows/*.sc; do \
      /opt/scala-cli/scala-cli compile --server=false --jvm system --quiet --verbose --workspace /tmp/warm/ws \
        --dep "org.virtuslab::orca:${ORCA_VERSION}" "$f"; \
    done; \
    { grep '^//> using' /usr/share/orca/builtin-flows/quick.sc; echo 'println(classOf[orca.FlowContext].getName)'; } > run.sc; \
    /opt/scala-cli/scala-cli run --server=false --jvm system --quiet --verbose --workspace /tmp/warm/ws \
      --dep "org.virtuslab::orca:${ORCA_VERSION}" run.sc; \
    rm -rf /tmp/warm; \
    chmod -R a+rX /opt/orca
# Only now, with everything downloaded: no system CA bundle (clients trust only the CA the pod mounts, through the
# environment), and an empty Java trust store, so a JVM that loses JAVA_TOOL_OPTIONS fails instead of trusting the
# public CAs (decision 3). keytool can't create an empty store: one with a throwaway key, whose entry is then deleted.
RUN set -eu; \
    dpkg --purge ca-certificates; \
    test ! -e /etc/ssl/certs/ca-certificates.crt; \
    store=$(readlink -f "$JAVA_HOME/lib/security/cacerts"); \
    keytool -genkeypair -alias x -dname CN=x -keyalg EC -storetype PKCS12 -keystore /tmp/empty -storepass changeit 2>/dev/null; \
    keytool -delete -alias x -keystore /tmp/empty -storepass changeit; \
    mv /tmp/empty "$store"; chmod 644 "$store"; \
    test "$(keytool -list -cacerts -storepass changeit | grep -c trustedCertEntry)" = 0
USER 10001
WORKDIR /workspace
CMD ["sleep", "infinity"]
