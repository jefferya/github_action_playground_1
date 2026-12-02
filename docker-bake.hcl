# Activate the Docker Buildx Bake to help with muliple image builds
# in a single repository

###############################################################################
# Common target properties.
###############################################################################

# To override default variables at runtime
#   REGISTRY=docker.io PREFIX=github_action_playground_1 TAG=v1.0.0 docker buildx bake --load
variable "REGISTRY" {
  type = string
  default = "ghcr.io/jefferya"
}

variable "PREFIX_IMAGE_NAME" {
  type = string
  default = "github_action_playground_1"
}

variable "TAG" {
  type = string
  default = "latest"
}

target "common" {
  platforms  = ["linux/amd64"]
  # Add multi-arch when ready:
  # platforms = ["linux/amd64", "linux/arm64"]
  args = {
    # Required for reproduciable builds.
    # Requires Buildkit 0.11+
    # See: https://reproducible-builds.org/docs/source-date-epoch/
    # SOURCE_DATE_EPOCH = "${SOURCE_DATE_EPOCH}",
  }
}

###############################################################################
# Bake definition file that can be used with the GitHub Docker Bake action.
# Declare an empty target named docker-metadata-action and inherit from it.
# to add metadata to the image via GitHub actions
# https://github.com/docker/metadata-action?tab=readme-ov-file#bake-definition
###############################################################################

target "docker-metadata-action" {}

###############################################################################
# Groups
###############################################################################

group "default" {
  targets = ["jobs"]
}

group "all" {
  targets = ["jobs"]
}


###############################################################################
# Target.
###############################################################################

target "jobs" {

  matrix = {
    # Assumes that the image name matches the directory name.
    image_name = [
      "test_image_1",
      "test_image_2"
    ]
  }
  name =  "${image_name}" 
  inherits = ["common", "docker-metadata-action"]
  dockerfile = "Dockerfile"
  context = "${image_name}/."
  contexts = {
  }
  #tags = ["${REGISTRY}/${PREFIX_IMAGE_NAME}/${image_name}:${TAG}"]
  tags = [
    for tag in coalesce(
                target.docker-metadata-action.tags,
                ["${REGISTRY}/${PREFIX_IMAGE_NAME}/zzz/${image_name}:${TAG}"]
    ) : replace(tag, "__IMAGE_NAME__", "${image_name}")
  ]
}
