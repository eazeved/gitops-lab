variable "project_id" { type = string }
variable "region" {
  type    = string
  default = "southamerica-east1"
}
variable "cloudrun_image" {
  type    = string
  default = "us-docker.pkg.dev/cloudrun/container/hello"
}
