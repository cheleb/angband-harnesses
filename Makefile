TAG ?= dev
# Every base has the same Debian release: contract/smoke.sh fails otherwise.
DEBIAN_RELEASE := trixie

# As Angband runs agents: a read-only root, a fresh HOME, user 10001.
RUN := docker run --rm --read-only --tmpfs /tmp:exec --tmpfs /workspace:uid=10001,gid=10001 \
	-e HOME=/workspace/home -e DEBIAN_RELEASE=$(DEBIAN_RELEASE)
# $(call smoke,IMAGE,SCRIPT): one smoke test script, with no network.
smoke = $(RUN) --network none -v "$(CURDIR)/$(2):/smoke.sh:ro" $(1):$(TAG) sh /smoke.sh
# $(call labels,IMAGE): its labels name the same harnesses, and programs, as its entries.
labels = sh contract/labels.sh $(1):$(TAG)

.PHONY: images smoke-images smoke-base smoke-orca-base smoke-claude smoke-claude-orca smoke-antigravity smoke-antigravity-orca trust

# Every image (docker-bake.hcl), for this machine's architecture. One alone: docker buildx bake --load claude
images:
	TAG=$(TAG) docker buildx bake --load

# Their smoke tests; `make -j4 smoke-images` runs them side by side. The contract's on every image, then its parts'.
smoke-images: smoke-base smoke-orca-base smoke-claude smoke-claude-orca smoke-antigravity smoke-antigravity-orca

smoke-base:
	$(call smoke,angband-agent-base,contract/smoke.sh)
	$(call labels,angband-agent-base)

smoke-orca-base:
	$(call smoke,angband-agent-orca-base,contract/smoke.sh)
	$(call labels,angband-agent-orca-base)
	$(call smoke,angband-agent-orca-base,orca/smoke.sh)

smoke-claude:
	$(call smoke,angband-agent-claude,contract/smoke.sh)
	$(call labels,angband-agent-claude)
	$(call smoke,angband-agent-claude,harnesses/claude/smoke.sh)

smoke-claude-orca:
	$(call smoke,angband-agent-claude-orca,contract/smoke.sh)
	$(call labels,angband-agent-claude-orca)
	$(call smoke,angband-agent-claude-orca,harnesses/claude/smoke.sh)
	$(call smoke,angband-agent-claude-orca,orca/smoke.sh)

smoke-antigravity:
	$(call smoke,angband-agent-antigravity,contract/smoke.sh)
	$(call labels,angband-agent-antigravity)
	$(call smoke,angband-agent-antigravity,harnesses/antigravity/smoke.sh)

smoke-antigravity-orca:
	$(call smoke,angband-agent-antigravity-orca,contract/smoke.sh)
	$(call labels,angband-agent-antigravity-orca)
	$(call smoke,angband-agent-antigravity-orca,harnesses/antigravity/smoke.sh)
	$(call smoke,angband-agent-antigravity-orca,orca/smoke.sh)

# Orca's native launchers (scala-cli, cs) take their trust store from JAVA_TOOL_OPTIONS. Needs the network; downloads
# nothing.
trust:
	$(RUN) -v "$(CURDIR)/orca/trust.sh:/trust.sh:ro" angband-agent-orca-base:$(TAG) sh /trust.sh
