variable "container_name" {
  type        = string
  description = "The name of the Nginx container"
}

variable "external_port" {
  type        = number
  description = "The external port for the Nginx container, e.g., 8080"
}

variable "docker_image" {
  type        = string
  description = "The Docker image for the Nginx container"
  default     = "nginx:1.31.11-alpine-slim"
}