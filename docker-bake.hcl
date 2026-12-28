# The images (angband-synth, plans/agent-images.md): a base, then one harness as the last layers. A harness's recipe says
# `FROM base`; the context named `base` here says which one. `docker buildx bake` builds all of them.
variable "TAG" { default = "dev" }

group "default" { targets = ["base", "claude"] }

target "base" {
  dockerfile = "base.Dockerfile"
  tags       = ["angband-agent-base:${TAG}"]
}

target "claude" {
  context  = "harnesses/claude"
  contexts = { base = "target:base" }
  tags     = ["angband-agent-claude:${TAG}"]
}
