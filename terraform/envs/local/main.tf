terraform{
    required_version = ">= 1.10"
    required_providers {
        kind = {
            source = "tehcyx/kind"
            version = ">= 0.4"
        }
        helm = {
            source = "hashicorp/helm"
            version = "~> 2.17"
        }
        kubernetes = {
            source = "hashicorp/kubernetes"
            version = "~> 2.35"
        }
    }
}

variable "web_api_key" {
    type = string
    sensitive = true
}

module "cluster" {
    source = "../../modules/cluster-kind"
}

provider "kubernetes" {
    host = module.cluster.endpoint
    cluster_ca_certificate = module.cluster.ca
    client_certificate = module.cluster.client_cert
    client_key = module.cluster.client_key
}

provider "helm" {
    kubernetes {
        host = module.cluster.endpoint
        cluster_ca_certificate = module.cluster.ca
        client_certificate = module.cluster.client_cert
        client_key = module.cluster.client_key
    }
}

module "platform" {
    source      = "../../modules/platform"
    charts_dir  = abspath("${path.root}/../../../charts")
    web_api_key = var.web_api_key
    depends_on  = [module.cluster]
}