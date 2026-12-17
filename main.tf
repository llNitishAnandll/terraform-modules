terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "4.7.0"
    }
  }
}

provider "docker" {}

module "dev" {
  source         = "./modules/nginx"
  container_name = "nginx-dev"
  external_port  = 8081
}

module "test" {
  source         = "./modules/nginx"
  container_name = "nginx-test"
  external_port  = 8082
}

module "staging" {
  source         = "./modules/nginx"
  container_name = "nginx-staging"
  external_port  = 8083
}
