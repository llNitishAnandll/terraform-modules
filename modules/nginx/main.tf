terraform {
  required_providers {
    docker = {
      source = "kreuzwerker/docker"     # modules need to know which docker provider too
    }
  }
}

resource "docker_image" "nginx" {
  name         = var.docker_image
  keep_locally = true                   # don't delete the image on destroy (other copies use it)
}

resource "docker_container" "nginx" {
  name  = var.container_name            # the module's input variable
  image = docker_image.nginx.image_id
  restart = "unless-stopped"   

  ports {
    internal = 80
    external = var.external_port        # the module's input variable
  }
}