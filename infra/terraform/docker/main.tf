terraform {
  required_version = ">= 1.7"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

variable "port" {
  type    = number
  default = 8081
  validation {
    condition     = var.port >= 1024 && var.port <= 65535 && floor(var.port) == var.port
    error_message = "Choose an unprivileged TCP port."
  }
}

resource "docker_image" "clock" {
  name         = "clock-go:local"
  keep_locally = true
  build {
    context    = abspath("${path.module}/../../../services")
    dockerfile = "go/Dockerfile"
  }
  triggers = {
    source = sha256(join("", [for file in sort(tolist(setunion(
      fileset("${path.module}/../../../services", "go/*"),
      fileset("${path.module}/../../../services", "web/*")
    ))) : filesha256("${path.module}/../../../services/${file}")]))
  }
}

resource "docker_container" "clock" {
  name      = "tf-moscow-clock"
  image     = docker_image.clock.image_id
  read_only = true
  ports {
    ip       = "127.0.0.1"
    internal = 8080
    external = var.port
  }
}

output "url" {
  value = "http://127.0.0.1:${var.port}"
}
