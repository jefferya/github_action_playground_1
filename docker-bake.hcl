# Activate the Docker Buildx Bake to help with multiple image builds
# in a single repository

###############################################################################
# Common target properties.
###############################################################################

# To override default variables at runtime:
#   REGISTRY=docker.io PREFIX_IMAGE_NAME=jefferya/github_action_playground_1 TAG=v1.0.0 docker buildx bake --load
variable "REGISTRY" {
  type    = string
  default = "ghcr.io"
}

variable "PREFIX_IMAGE_NAME" {
  type    = string
  default = "jefferya/github_action_playground_1"
}

variable "TAG" {
  type    = string
  default = "local"
}

# Can be set by the CI/CD pipeline to add metadata to the image via GitHub actions
# Populated in CI from docker/metadata-action (steps.meta.outputs.tags)
variable "META_TAGS" {
  type    = string
  default = ""
}

target "common" {
  platforms = ["linux/amd64"]
  # Add multi-arch when ready:
  # platforms = ["linux/amd64", "linux/arm64"]
  args = {
    # Required for reproducible builds.
    # Requires BuildKit 0.11+
    # See: https://reproducible-builds.org/docs/source-date-epoch/
    # SOURCE_DATE_EPOCH = "${SOURCE_DATE_EPOCH}",
  }
}

###############################################################################
# Bake definition file that can be used with the GitHub Docker Bake action.
# Declare an empty target named docker-metadata-action and inherit from it
# to add OCI labels and annotations via GitHub Actions.
# https://github.com/docker/metadata-action?tab=readme-ov-file#bake-definition
###############################################################################

target "docker-metadata-action" {}

###############################################################################
# Groups
###############################################################################

group "default" {
  targets = ["base", "jobs"]
}

group "all" {
  targets = ["base", "jobs"]
}

###############################################################################
# Targets for OCI Images.
###############################################################################

target "base" {
  inherits   = ["common", "docker-metadata-action"]
  dockerfile = "Dockerfile"
  context    = "test_image_3_base_image/."
  tags = [
    for tag in (
      trimspace(META_TAGS) != ""
        ? compact(split("\n", META_TAGS))
        : ["${REGISTRY}/${PREFIX_IMAGE_NAME}/base:${TAG}"]
    ) : replace(tag, "__image_name__", "base")
  ]
}


target "jobs" {

  matrix = {
    # List of directories containing Dockerfiles to build.
    # Add NEW images to this list.
    # Assumes that the image name matches the directory name.
    # GitHub Action should use this list to build, push, cleanup, and scan images.
    image_name = [
      "test_image_1",
      "test_image_2"
    ]
  }
  name        = "${image_name}"
  inherits    = ["common", "docker-metadata-action"]
  dockerfile  = "Dockerfile"
  context     = "${image_name}/."
  contexts    = {
    base = "target:base"
  }
  # Use tags from the GitHub Actions docker/metadata-action if available, otherwise use the default tag.
  tags        = [
    for tag in (
      trimspace(META_TAGS) != ""
        ? compact(split("\n", META_TAGS))
        : ["${REGISTRY}/${PREFIX_IMAGE_NAME}/${image_name}:${TAG}"]
    ) : replace(tag, "__image_name__", "${image_name}")
  ]
}
