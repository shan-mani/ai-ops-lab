terraform {
  required_providers {
    kind = { source = "tehcyx/kind", version = ">= 0.4" }
  }
}

variable "name" { default = "lab" }

resource "kind_cluster" "this" {
  name           = var.name
  wait_for_ready = true
  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"
    node { role = "control-plane" }
    node { role = "worker" }
    node { role = "worker" }
  }
}

resource "terraform_data" "kubeconfig" {
  triggers_replace = [kind_cluster.this.id]
  provisioner "local-exec" {
    command = "kind export kubeconfig --name ${var.name}"
  }
}

output "endpoint"    { value = kind_cluster.this.endpoint }
output "ca"          { value = kind_cluster.this.cluster_ca_certificate }
output "client_cert" { value = kind_cluster.this.client_certificate }
output "client_key" {
  value     = kind_cluster.this.client_key
  sensitive = true
}