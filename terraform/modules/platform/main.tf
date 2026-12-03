terraform {
  required_providers {
    helm       = { source = "hashicorp/helm", version = "~> 2.17" }
    kubernetes = { source = "hashicorp/kubernetes", version = "~> 2.35" }
  }
}

resource "kubernetes_namespace" "ns" {
  for_each = toset(["demo", "monitoring", "llm"])
  metadata {
    name = each.key
  }
}

resource "helm_release" "metrics_server" {
  name       = "metrics-server"
  repository = "https://kubernetes-sigs.github.io/metrics-server/"
  chart      = "metrics-server"
  namespace  = "kube-system"
  set {
    name  = "args[0]"
    value = "--kubelet-insecure-tls"
  }
}

resource "helm_release" "envoy_gateway" {
  name             = "eg"
  repository       = "oci://docker.io/envoyproxy"
  chart            = "gateway-helm"
  namespace        = "envoy-gateway-system"
  create_namespace = true
  wait             = true
}

resource "helm_release" "gateway" {
  name       = "gateway"
  chart      = "${var.charts_dir}/gateway"
  namespace  = "envoy-gateway-system"
  depends_on = [helm_release.envoy_gateway]
}

resource "helm_release" "web" {
  name      = "web"
  chart     = "${var.charts_dir}/web"
  namespace = "demo"
  set {
    name  = "image"
    value = var.web_image
  }
  set {
    name  = "replicas"
    value = var.web_replicas
  }
  set_sensitive {
    name  = "apiKey"
    value = var.web_api_key
  }

  depends_on = [kubernetes_namespace.ns, helm_release.gateway]
}

resource "helm_release" "monitoring" {
  name      = "monitoring"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart =   "kube-prometheus-stack"
  namespace = "monitoring"
  values = [file("${path.module}/values/monitoring.yaml")]
  timeout = 900
  depends_on = [kubernetes_namespace.ns]
}

resource "helm_release" "loki" {
  name       = "loki"
  repository = "https://grafana.github.io/helm-charts"
  chart      = "loki"
  namespace  = "monitoring"
  values     = [file("${path.module}/values/loki.yaml")]
  timeout    = 600
  depends_on = [kubernetes_namespace.ns]
}

resource "helm_release" "alloy" {
  name       = "alloy"
  repository = "https://grafana.github.io/helm-charts"
  chart      = "alloy"
  namespace  = "monitoring"
  values     = [file("${path.module}/values/alloy.yaml")]
  depends_on = [helm_release.loki]
}

resource "helm_release" "observability" {
  name       = "observability"
  chart      = "${var.charts_dir}/observability"
  namespace  = "monitoring"
  depends_on = [helm_release.monitoring, helm_release.envoy_gateway]
}
