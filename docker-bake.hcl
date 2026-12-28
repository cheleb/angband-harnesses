# The images (angband-synth, plans/agent-images.md): two bases, with the same contract/, then one harness as the last
# layers. A harness's recipe says `FROM base`; the context named `base` here says which one, so each harness has one
# recipe, with or without Orca. `docker buildx bake` builds all of them.
variable "TAG" { default = "dev" }

group "default" { targets = ["base", "orca-base", "claude", "claude-orca", "antigravity", "antigravity-orca"] }
# What CI publishes: never an image with a harness.
group "bases" { targets = ["base", "orca-base"] }

target "base" {
  context  = "base"
  contexts = { contract = "contract" }
  tags     = ["angband-agent-base:${TAG}"]
}

target "orca-base" {
  context  = "orca"
  contexts = { contract = "contract" }
  tags     = ["angband-agent-orca-base:${TAG}"]
}

target "claude" {
  context  = "harnesses/claude"
  contexts = { base = "target:base" }
  tags     = ["angband-agent-claude:${TAG}"]
}

target "claude-orca" {
  context  = "harnesses/claude"
  contexts = { base = "target:orca-base" }
  tags     = ["angband-agent-claude-orca:${TAG}"]
}

target "antigravity" {
  context  = "harnesses/antigravity"
  contexts = { base = "target:base" }
  tags     = ["angband-agent-antigravity:${TAG}"]
}

target "antigravity-orca" {
  context  = "harnesses/antigravity"
  contexts = { base = "target:orca-base" }
  tags     = ["angband-agent-antigravity-orca:${TAG}"]
}
