IMAGE ?= angband/orca:dev
TAG ?= dev
# Every base has the same Debian release: contract/smoke.sh fails otherwise.
DEBIAN_RELEASE := trixie

# As Angband runs agents: a read-only root, a fresh HOME, user 10001. And no network.
SMOKE := docker run --rm --network none --read-only --tmpfs /tmp:exec --tmpfs /workspace:uid=10001,gid=10001 \
	-e HOME=/workspace/home -e DEBIAN_RELEASE=$(DEBIAN_RELEASE)

.PHONY: images smoke-images smoke-base smoke-claude image smoke trust

# The images made from a base and a harness (docker-bake.hcl), for this machine's architecture. One alone:
# docker buildx bake --load claude
images:
	TAG=$(TAG) docker buildx bake --load

smoke-images: smoke-base smoke-claude

smoke-base:
	$(SMOKE) -v "$(CURDIR)/contract/smoke.sh:/smoke.sh:ro" angband-agent-base:$(TAG) sh /smoke.sh

# The contract's tests again, on the harness's image, then its own.
smoke-claude:
	$(SMOKE) -v "$(CURDIR)/contract/smoke.sh:/smoke.sh:ro" angband-agent-claude:$(TAG) sh /smoke.sh
	$(SMOKE) -v "$(CURDIR)/harnesses/claude/smoke.sh:/smoke.sh:ro" angband-agent-claude:$(TAG) sh /smoke.sh

# The Orca image, on its own Dockerfile until it moves onto the shared contract (angband-synth, plans/agent-images.md,
# step 4). CI builds amd64 and arm64 on native runners.
image:
	docker build -t $(IMAGE) image

# Its smoke tests.
smoke:
	docker run --rm --network none --read-only --tmpfs /tmp --tmpfs /workspace:uid=10001,gid=10001 \
	  -e HOME=/workspace/home -v "$(CURDIR)/image/smoke.sh:/smoke.sh:ro" $(IMAGE) sh /smoke.sh

# The native launchers (scala-cli, cs) take their trust store from JAVA_TOOL_OPTIONS. Needs the network; downloads
# nothing.
trust:
	docker run --rm --read-only --tmpfs /tmp --tmpfs /workspace:uid=10001,gid=10001 \
	  -e HOME=/workspace/home -v "$(CURDIR)/image/trust.sh:/trust.sh:ro" $(IMAGE) sh /trust.sh
