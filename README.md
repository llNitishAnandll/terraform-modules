terraform-modules

Three Nginx environments (dev, test and staging) built from one reusable Terraform module, using the Docker provider.

Instead of copying the container block three times, the container is written once as a module and called three times with different inputs.

Structure
terraform-modules/
├── main.tf              # root: configures the provider and calls the module 3 times
├── outputs.tf           # root: prints the URL of each environment
└── modules/
    └── nginx/           # the reusable module
        ├── main.tf      # image + container
        ├── variables.tf # the module's inputs
        └── outputs.tf   # what the module returns
What it builds
Module call	Container	Port
module.dev	nginx-dev	8081
module.test	nginx-test	8082
module.staging	nginx-staging	8083

Each call creates one docker_image and one docker_container, so 6 resources in total. In the plan they appear as module.dev.docker_container.nginx, module.test.docker_container.nginx and so on: the same resource from the module, once per call.

The module

Inputs (modules/nginx/variables.tf):

Variable	Type	Default	Notes
container_name	string	none (required)	Must be different for each call
external_port	number	none (required)	Must be different for each call
docker_image	string	nginx:1.31.11-alpine-slim	Optional. A caller can override it, e.g. to try a newer version in test only

Variables without a default are required, so every module call has to pass them.

Resources (modules/nginx/main.tf):

hcl
resource "docker_image" "nginx" {
  name         = var.docker_image
  keep_locally = true
}

resource "docker_container" "nginx" {
  name    = var.container_name
  image   = docker_image.nginx.image_id
  restart = "unless-stopped"

  ports {
    internal = 80
    external = var.external_port
  }
}
docker_image has no build block, so it downloads the image.
The container uses docker_image.nginx.image_id, the image that block downloaded. That reference also tells Terraform to download first, then run.
keep_locally = true stops destroy from deleting the image, since other copies use it.

Output (modules/nginx/outputs.tf):

hcl
output "url" {
  value = "http://localhost:${var.external_port}"
}
The root

The provider is configured once in the root main.tf. Modules inherit it, so they only declare which provider they need (required_providers), with no provider block of their own.

hcl
module "dev" {
  source         = "./modules/nginx"
  container_name = "nginx-dev"
  external_port  = 8081
}

The root outputs read each module's output with module.<name>.<output>:

hcl
output "dev_url" {
  value = module.dev.url
}
Run it
bash
terraform init      # also installs the local module
terraform plan
terraform apply
terraform output
curl -s localhost:8081 | grep title
curl -s localhost:8082 | grep title
curl -s localhost:8083 | grep title
terraform destroy

Outputs after apply:

dev_url     = "http://localhost:8081"
staging_url = "http://localhost:8083"
test_url    = "http://localhost:8082"
One change, three environments

Changing the restart policy in the module from unless-stopped to always produced:

~ restart = "unless-stopped" -> "always"   (dev, test and staging)
Plan: 0 to add, 3 to change, 0 to destroy.

One edit in the module updated every environment that uses it. It's also ~ (update in place) rather than -/+ (replace), because Docker can change a running container's restart policy. Changing its port, by contrast, forces a replacement.

The chain from variable to container
variables.tf       docker_image = "nginx:1.31.11-alpine-slim"   what to download
       ↓
docker_image       name = var.docker_image                       downloads it
       ↓
docker_container   image = docker_image.nginx.image_id           runs it

References follow the pattern type.label.attribute. Terraform provides the dot syntax, the provider defines the types and attributes (docker_image, image_id), and the label (nginx) is my own.

What I learned
A module is a folder of Terraform code that's reused with different inputs, like a function.
source says where the module is. ./modules/nginx is a local folder, but it can also be a module from the Terraform Registry.
terraform init must be re-run after adding a module.
Variables with no default are required inputs. Variables with a default are optional.
Modules return values through outputs, read with module.<name>.<output>.
Configure the provider once in the root. Modules inherit it.
Use a module when the same group of resources would otherwise be copy-pasted. Write it plainly first, and turn it into a module when the repetition shows up.
