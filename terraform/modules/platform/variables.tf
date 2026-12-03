variable "charts_dir" { type = string }
variable "web_image" { default = "nginx:1.27" }
variable "web_replicas" { default = 2 }
variable "web_api_key" {
    type = string
    sensitive = true
}